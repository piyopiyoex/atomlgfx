# Elixir 例示アプリ

AtomLGFX API の動作確認用 Mix プロジェクトです。`{:atomlgfx, path: "../.."}` でローカルライブラリを使います。
**先に [Getting Started](../../docs/getting-started.md) で NIF を組み込んだ AtomVM ファームウェアを書き込んでください。**

## アプリを書き込む

このディレクトリで実行します（リポジトリのルートにいる場合は `cd examples/elixir`）。

```bash
mix deps.get
mix clean
SAMPLE_APP_MODE=nif mix atomvm.esp32.flash --port /dev/ttyACM0
```

リポジトリのルートからなら、代わりに `just flash-app nif` を使えます。
ポートを変える場合は `ATOMLGFX_PORT=/dev/ttyUSB0 just flash-app nif` とします。

`SAMPLE_APP_MODE` はコンパイル時に読み込まれます。モード変更時は必ず `mix clean` してください。
`just flash-app` は依存取得と clean も実行します。

| モード | 用途 |
| --- | --- |
| `nif` | 最初の確認。`AtomLGFX.LGFX` による基本描画、エラー経路、バッチ |
| `face` | 顔のデモ（環境変数を指定しない場合の既定値） |
| `all` | 描画・画像・スプライトなどをまとめて確認 |
| `dma` | PSRAM 転送後の再描画・破棄・再作成を、書き込み区間を閉じずに確認 |
| `moving_icons` | Elixir でオブジェクトを更新する6個のアイコンのデモ（5 FPS 上限） |
| `moving_icons_native` | C++ / FreeRTOS で50個のアイコンを時間制限なく描画するデモ |
| `spi_handoff` | SPI バス再初期化と、ネイティブアニメーション停止後の描画・タッチ取得 |
| `boot` / `protocol` | 起動・回転・寸法、操作契約の概要 |
| `smoke` | 図形・文字・画像・色・タッチなどの確認 |
| `basic_shapes` / `text` / `japanese_text` | 図形、文字、日本語の表示 |
| `sprites` / `sprite_protocol` | スプライトの描画・操作契約 |
| `touch_calibrate` | タッチ較正（画面での操作が必要） |
| `perf` | 通常呼び出しとバッチの計時 |
| `common_drawing` | Nerves と共用する静止画サンプル（共通 facade） |
| `common_contract` | 共通 facade のライフサイクル・境界値・リソース契約の実機検証 |

期待するログと検査項目は [検証手順](../../docs/testing.md) にあります。
書き込み後は `tio -b 115200 /dev/ttyACM0`（ルートからは `just monitor`）でログを確認します。
モニターを終了してから、次の書き込みを行ってください。

## 共通描画サンプル

Phase 5 の共通 API の確認用です。既存のモードと独立して実行できます。
リポジトリのルートから、対応する NIF 入り firmware を書き込んだ実機に対して実行します。

```sh
just build-app common_drawing
just flash-app common_drawing
just monitor
```

`common_drawing ok` と出力されたら、画面中央の `COMMON API`、赤・緑・青の矩形と RGB565 画像、
青背景の緑円（KEY）、90° 回転した赤背景の緑円（ROTATE）を目視します。
このモードは画面を保持するため待機します。終了はリセットまたはアプリの再書き込みで行います。

`AtomLGFX.init/0,1` の設定（既定では firmware の設定）を使用し、既存デモのハンドル用 GPIO 設定は流用しません。
200 × 144 以上の初期化済み画面を対象とし、向きは初期設定のままです。
[共通描画命令](lib/sample_app/common_drawing.ex) は LovyanGFX Elixir 側と同じ内容です。
フォントは必須の `:ascii` のみ使用します。日本語フォント・タッチ・性能の検証は別のモードで行います。

## 共通 API の契約検証

```sh
just flash-app common_contract
just monitor
```

モニター接続後に必要に応じてリセットする。`common_contract ok` と `Return value: ok` が成功条件。
失敗時は `common_contract failed step=...` に期待値と実際の戻り値を出力する。
初期化・終了・回転、入力エラー、スプライト ID 1 / 254、重複・不存在・自己転送、
ターゲットの呼び出し単位の分離、失敗後の再利用、close / init 後の解放を検証する。
既存モードと同様に専用アプリとして起動し、他の描画処理と並行実行しない。
設定は `common_drawing` と同じ firmware の既定値。物理画面の色・文字・画像の目視品質は別途検証する。

## 配線と設定

既定は ESP32-S3 + ILI9488、回転1で480x320です。
`lib/sample_app.ex` の `@sample_open_options` が `face` などの実行時 GPIO 設定を持ちます。
`nif` は `AtomLGFX.LGFX.init/0` を呼び、ファームウェアの構築時設定を使うため、この変数の変更は反映されません。
変更方法と PSRAM の有効化は [Getting Started](../../docs/getting-started.md)、
M5Stack の例は [基板別設定](../../docs/boards/m5stack.md) を参照してください。

描画内容やモードの変更はアプリの再書き込みだけで試せます。
`native/`、`native/CMakeLists.txt`、LovyanGFX、SDK 設定の変更には、ファームウェアの再構築・書き込みも必要です。
