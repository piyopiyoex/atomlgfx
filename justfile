# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

# 開発時の補助コマンド。実際の構築・書き込みは tools/ と Mix / ExAtomVM が行う。
set shell := ["sh", "-eu", "-c"]
set positional-arguments

export lgfx_target := env_var_or_default("ATOMLGFX_TARGET", "esp32s3")
export lgfx_port := env_var_or_default("ATOMLGFX_PORT", "/dev/ttyACM0")
export ATOMVM_DIR := env_var_or_default("ATOMVM_DIR", env_var("HOME") + "/atomvm/AtomVM-atomlgfx")
example := "examples/elixir"
hello := "examples/hello_world"

# 利用可能なコマンドの一覧を表示する。
@default:
    just --list

# Elixir / ESP-IDF、submodule、Mix 依存関係を準備する（構築・書き込みなし）。
@setup:
    mix local.hex --if-missing --force
    mix local.rebar --if-missing --force
    just setup-idf
    git submodule sync --recursive
    git submodule update --init --recursive
    just setup-library
    just setup-docs
    just setup-examples

# ESP-IDF の固定版を準備する（既存環境を再利用）。
@setup-idf:
    sh tools/setup_esp_idf.sh

# テスト用依存関係を取得する。
@setup-library:
    MIX_ENV=test mix deps.get --check-locked

# ドキュメント用依存関係を取得する。
@setup-docs:
    MIX_ENV=dev mix deps.get --check-locked

# 例示アプリの依存関係を取得する。
@setup-examples:
    cd {{ example }} && mix deps.get --check-locked
    cd {{ hello }} && mix deps.get --check-locked

# ライブラリと例示アプリのコードを整形する。
@format:
    mix format
    cd {{ example }} && mix format
    cd {{ hello }} && mix format mix.exs 'lib/*.ex'

# ホスト側の ExUnit テストを実行する（実機不要）。
@test:
    mix test

# ライブラリの整形・コンパイル・テストを確認する。
@check-library: check-format check-test

@check-format:
    mix format --check-formatted

@check-test:
    MIX_ENV=test mix compile --warnings-as-errors
    MIX_ENV=test mix test
    just check-atomvm-imports

# 代表バージョンで一度だけ実行する静的検査。
@check-quality: check-format check-protocol check-fonts
    sh -n tools/release_github.sh
    sh tools/test/setup_esp_idf.sh

# 生成されたプロトコル定義と文書が最新か確認する。
@check-protocol:
    elixir tools/sync_lgfx_protocol_doc.exs --check

# プロトコル定義と文書を再生成する。
@sync-protocol:
    elixir tools/sync_lgfx_protocol_doc.exs

# 例示アプリの整形・コンパイル・AVM 生成を確認する（書き込みなし）。
@check-examples:
    cd {{ example }} && mix format --check-formatted && mix clean && rm -f sample_app.avm && SAMPLE_APP_MODE=nif mix compile --warnings-as-errors && SAMPLE_APP_MODE=nif mix atomvm.packbeam && test -s sample_app.avm
    cd {{ hello }} && mix format --check-formatted mix.exs 'lib/*.ex' && mix clean && rm -f hello_world.avm && mix compile --warnings-as-errors && mix atomvm.packbeam && test -s hello_world.avm

# 既知の AtomVM 未対応関数への BEAM 外部参照を検査する。
@check-atomvm-imports:
    MIX_ENV=test mix run --no-start tools/check_atomvm_imports.exs

# 警告なしで HexDocs を生成する。
@docs:
    MIX_ENV=dev mix docs --warnings-as-errors

# 一時ディレクトリで Hex パッケージ構築を検証する。
@check-package:
    dir=$(mktemp -d); trap 'rm -rf "$dir"' EXIT; MIX_ENV=dev mix hex.build --unpack --output "$dir/package"

# 日本語フォントの最小保証文字集合を検証する（実機・追加依存不要）。
@check-fonts:
    elixir tools/check_fonts.exs

# Nerves 側のフォントと基準集合を照合する。
@check-fonts-cross nerves_root="../lovyangfx_elixir":
    elixir tools/check_fonts.exs --nerves-root "$1"

# 一括品質チェックを行う（ESP-IDF・実機不要）。
@check: check-quality check-test check-examples docs check-package check-license check-native
    git diff --check
    git diff --cached --check

# REUSE のライセンス情報を検査する（reuse が必要）。
@check-license:
    reuse lint --plain

# native の配置・CMake 構成をホストで確認する（setup と CMake が必要）。
@check-native:
    git submodule status --recursive
    git submodule status --recursive | if grep -q '^[+-U]'; then echo 'submodule の固定コミットが一致しません' >&2; exit 1; fi
    test -f native/third_party/LovyanGFX/src/LovyanGFX.hpp
    elixir tools/atomvm_esp32.exs --help
    sh native/test/component_links.sh
    cmake -S native/test/component_config -B tmp/host-check/component
    cmake -S native/test/lovyangfx_build -B tmp/host-check/legacy -DLGFX_PORT_FORCE_LEGACY_I2C=ON -DLGFX_PORT_ENABLE_TOUCH=ON
    cmake -S native/test/lovyangfx_build -B tmp/host-check/native -DLGFX_PORT_FORCE_LEGACY_I2C=OFF -DLGFX_PORT_ENABLE_TOUCH=OFF -DLGFX_PORT_DISABLE_SPI_SCT=ON

# ESP-IDF / EIM、AtomVM、対象チップ、コンポーネントの設定を表示する。
@info *args:
    elixir tools/atomvm_esp32.exs info --target "$lgfx_target" --component ./native "$@"

# カスタム AtomVM firmware を構築する（書き込みなし）。追加オプションを指定できる。
@build-firmware *args:
    elixir tools/atomvm_esp32.exs build --target "$lgfx_target" --component ./native "$@"

# カスタム firmware を構築して書き込む（既存 firmware を上書き）。
@install-firmware *args:
    elixir tools/atomvm_esp32.exs install --target "$lgfx_target" --component ./native --port "$lgfx_port" "$@"

# CoreS3 用の firmware を構築して書き込む。
@install-cores3-firmware:
    printf '%s\n' 'CONFIG_ESPTOOLPY_FLASHSIZE_16MB=y' > /tmp/atomlgfx-cores3.defaults
    elixir tools/atomvm_esp32.exs install --target esp32s3 --component ./native --port "$lgfx_port" --cmake-define LGFX_PORT_PANEL_DRIVER=ILI9342C --sdkconfig /tmp/atomlgfx-cores3.defaults

# 構築済み firmware を書き込む（再構築なし）。
@flash-firmware *args:
    elixir tools/atomvm_esp32.exs flash --target "$lgfx_target" --port "$lgfx_port" "$@"

# 配布用のカスタム AtomVM イメージを生成する。
@build-image *args:
    elixir tools/atomvm_esp32.exs mkimage --target "$lgfx_target" --component ./native --out-dir ./build/atomvm-images "$@"

# AtomVM checkout 内の native コンポーネントのリンク状態を表示する。
@component-status:
    elixir tools/atomvm_esp32.exs component-status --component ./native

# 例示アプリの依存関係を取得する。
@app-deps:
    cd {{ example }} && mix deps.get --check-locked

# 例示アプリの AVM を生成する（書き込みなし）。
@build-app mode="nif":
    cd {{ example }} && mix deps.get --check-locked && mix clean && SAMPLE_APP_MODE="$1" mix atomvm.packbeam && test -s sample_app.avm

# Hello World の AVM を生成する（書き込みなし）。
@build-hello:
    cd {{ hello }} && mix deps.get --check-locked && mix atomvm.packbeam && test -s hello_world.avm

# カスタム firmware が入った ESP32 に Hello World を書き込む。
@hello:
    cd {{ hello }} && mix deps.get --check-locked && mix atomvm.esp32.flash --port "$lgfx_port"

# 例示アプリだけを書き込む。モードはコンパイル時に選ぶため clean する。
@flash-app mode="nif":
    cd {{ example }} && mix deps.get --check-locked && mix clean && SAMPLE_APP_MODE="$1" mix atomvm.esp32.flash --port "$lgfx_port"

# ESP32 のシリアルモニターを開く（利用可能なツールを自動選択）。
@monitor:
    sh tools/monitor.sh "$lgfx_port"

# CHANGELOG.md からリリースノートを表示する（タグや Release は変更しない）。
@release-notes version:
    sh tools/release_github.sh notes "$1"

# バージョン、作業ツリー、Git タグ、GitHub、Hex の状態を確認する。
@release-check version:
    sh tools/release_github.sh check "$1"

# 確認後、注釈付き Git タグを作成・push し、GitHub Release を公開する。
# Hex への公開は別途手動で行う。
@release-github version:
    sh tools/release_github.sh publish "$1"
