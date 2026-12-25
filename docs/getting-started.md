# Getting Started

CoreS3 の最短手順は [`just` を使う Quickstart](quickstart.md) を参照してください。このページではツールの準備と piyopiyo-pcb への切り替えも説明します。

この手順では、M5Stack CoreS3 に **Hello World!** を表示します。ファームウェアには AtomVM と AtomLGFX のネイティブ LCD ドライバーが入り、Elixir アプリは `.avm` ファイルとして別に書き込みます。描画を変えるときは、アプリだけを書き直せます。

`mix deps.get` だけではネイティブドライバーは入りません。先にファームウェアを書き込み、その後にアプリを書き込みます。

## 1. 用意するもの

- M5Stack CoreS3 と USB データケーブル（LCD とタッチパネルは本体に内蔵）
- Linux または macOS の開発 PC
- Git、C/C++ コンパイラー、CMake、Make、gperf、zlib と Mbed TLS の開発ライブラリ
- Erlang/OTP と Elixir（`.tool-versions` は OTP 28 / Elixir 1.19.5）
- ESP-IDF Installation Manager（EIM）の `eim`、アプリ書き込み用の `esptool`、シリアルモニター（`tio`、`picocom`、`screen`、`minicom` のいずれか）
- [just](https://just.systems/man/en/installation.html)（リポジトリの submodule と Mix 依存関係の準備に使用）

ホスト側の AtomVM を構築するため、ESP-IDF 以外の開発ライブラリも必要です。[AtomVM の構築要件](https://github.com/atomvm/AtomVM/blob/release-0.7/doc/src/build-instructions.md#generic-unix-build-requirements) を参照してください。Linux x86_64 では EIM の CLI 版を使えます。

## 2. ソースとツールを準備する

```bash
git clone --recursive https://github.com/piyopiyoex/atomlgfx.git
cd atomlgfx
just setup
```

`tools/esp-idf-version` に推奨する ESP-IDF の固定版を記載しています。`just setup-idf` は既存環境で `idf.py` と ESP32-S3 用コンパイラーを確認し、利用できない場合のみ導入を試みます。最後に EIM の選択版を切り替えます。

`just setup` は Mix の Hex / Rebar、ESP-IDF v5.5.4、LovyanGFX の submodule、ライブラリ・ドキュメント・例示アプリの依存関係を準備します。AtomVM の checkout 先は、既定で `~/atomvm/AtomVM-atomlgfx` です。構築や書き込みは行いません。

既存の checkout では、対象の branch / tag に切り替えてから `just setup` を実行します。

`just` のレシピは AtomVM の checkout 先を自動で設定します。直接 `tools/atomvm_esp32.exs` を実行するときは、同じディレクトリを環境変数に設定します。

```bash
export ATOMVM_DIR="$HOME/atomvm/AtomVM-atomlgfx"
./tools/atomvm_esp32.exs info --target esp32s3 --component ./native
```

`info` で ESP-IDF v5.5.x が選ばれていることを確認します。AtomVM が `missing` でも、`install` が固定版を取得するので進められます。

## 3. CoreS3 を USB で接続する

Linux では `ls /dev/serial/by-id/` または `ls /dev/ttyACM*`、macOS では `ls /dev/cu.*` でポートを確認します。以下の `/dev/ttyACM0` は実際のポートに置き換えてください。

## 4. カスタム AtomVM を構築・書き込む

CoreS3 向けに ESP32-S3、ILI9342C、16 MB flash を選びます。リポジトリのルートで実行します。

```bash
cat > /tmp/atomlgfx-cores3.defaults <<'EOF'
CONFIG_ESPTOOLPY_FLASHSIZE_16MB=y
EOF

./tools/atomvm_esp32.exs install --target esp32s3 --component ./native \
  --cmake-define LGFX_PORT_PANEL_DRIVER=ILI9342C \
  --sdkconfig /tmp/atomlgfx-cores3.defaults --port /dev/ttyACM0
```

`install` は構築と書き込みを続けて行います。`--component ./native` が AtomLGFX NIF の組み込み指定です。書き込み後に `install complete` が出たら、次の手順へ進みます。

## 5. Hello World アプリを書き込む

```bash
cd examples/hello_world
mix deps.get
mix atomvm.esp32.flash --port /dev/ttyACM0
ATOMLGFX_PORT=/dev/ttyACM0 just monitor
```

`mix atomvm.esp32.flash` が Elixir アプリを `.avm` にし、CoreS3 のアプリ領域 `0x250000` に書き込みます。シリアルモニターに接続したら CoreS3 をリセットしてください。`hello_world: draw complete`、`Return value: ok` と、画面の白い **Hello World!** が確認できれば成功です。

**試してみる:** `examples/hello_world/lib/sample_app.ex` の `{:draw_string, "Hello World!", 16, 16}` を編集してみましょう。文字を変えるとメッセージが、最後の 2 つの数字を変えると表示位置が変わります。書き直す前に シリアルモニターを終了し、`mix atomvm.esp32.flash --port /dev/ttyACM0` を実行します。シリアルモニターに再接続して CoreS3 をリセットすると結果を確認できます。アプリの変更だけならファームウェアはそのままで大丈夫です。

## piyopiyo-pcb に切り替える

検証済みの piyopiyo-pcb 構成は ILI9488、8 MB flash、8 MB octal PSRAM です。CoreS3 とはパネルドライバーが異なるため、対応するファームウェアを書き込みます。リポジトリのルートで実行します。Hello World の手順から続ける場合は、先に `cd ../..` でルートへ戻ります。

```bash
cat > /tmp/atomlgfx-piyopiyo.defaults <<'EOF'
CONFIG_ESPTOOLPY_FLASHSIZE_8MB=y
CONFIG_SPIRAM=y
CONFIG_SPIRAM_MODE_OCT=y
CONFIG_SPIRAM_SPEED_80M=y
EOF

./tools/atomvm_esp32.exs install --target esp32s3 --component ./native \
  --cmake-define LGFX_PORT_PANEL_DRIVER=ILI9488 \
  --sdkconfig /tmp/atomlgfx-piyopiyo.defaults --port /dev/ttyACM0
```

piyopiyo-pcb v1.6 の資料では LCD CS に GPIO4 を使いますが、実機では GPIO4 だと表示されず、GPIO43 で表示できました。サンプルのプロファイルは LCD CS に GPIO43、タッチ CS に GPIO44 を使います。詳しい記録は[実機の確認結果](https://github.com/piyopiyoex/atomlgfx/blob/main/docs/validation.md)を参照してください。

アプリ側も同じ基板を選びます。`SAMPLE_APP_BOARD` はコンパイル時に読むため、切り替え時は `mix clean` してから書き込みます。

```bash
cd examples/hello_world
SAMPLE_APP_BOARD=piyopiyo-pcb mix clean
SAMPLE_APP_BOARD=piyopiyo-pcb mix atomvm.esp32.flash --port /dev/ttyACM0
```

`examples/elixir` のデモも同じ変数で切り替えられます。例: `SAMPLE_APP_BOARD=piyopiyo-pcb just flash-app api_demo`。既定のプロファイルは CoreS3 です。

## 次に試す

### Stack-chan 風の顔

`examples/elixir` には、CoreS3 の画面でまばたきし、タッチに反応する `face` モードがあります。Stack-chan のような表情を楽しめる例です。画面とタッチを使い、サーボは動かしません。

リポジトリのルートで実行します。書き込み前にシリアルモニターを終了してください。

```bash
cd examples/elixir
mix deps.get
mix clean
SAMPLE_APP_MODE=face mix atomvm.esp32.flash --port /dev/ttyACM0
ATOMLGFX_PORT=/dev/ttyACM0 just monitor
```

CoreS3 をリセットすると顔が動き始めます。ほかのモードは [Elixir 例示アプリ](../examples/elixir/README.md) を参照してください。`api_demo` では図形、画像、スプライトを、`touch_calibrate` ではタッチ入力を試せます。

## PSRAM を使う場合

CoreS3 の Quickstart は PSRAM を使いません。`dma` や `moving_icons` のように PSRAM を使う例では、基板に合った SDK 設定が必要です。piyopiyo-pcb 用の設定は上の切り替え手順を使います。PSRAM のない基板や quad PSRAM 基板には octal PSRAM の設定を使わないでください。

## 困ったとき

[トラブルシューティング](troubleshooting.md) でビルド、書き込み、起動、画面表示を確認してください。対応機能と実機で確認した範囲は[実機の確認結果](https://github.com/piyopiyoex/atomlgfx/blob/main/docs/validation.md)を参照してください。
