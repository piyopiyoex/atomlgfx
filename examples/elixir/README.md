# Elixir 例示アプリ

AtomLGFX の API と実機機能を確認するための Mix プロジェクトです。`{:atomlgfx, path: "../.."}` でローカルライブラリを使います。
先に [Getting Started](../../docs/getting-started.md) に従って NIF 入り AtomVM firmware を書き込んでください。

## アプリを書き込む

このディレクトリで実行します（リポジトリのルートにいる場合は `cd examples/elixir`）。

```sh
mix deps.get
mix clean
SAMPLE_APP_MODE=api_demo mix atomvm.esp32.flash --port /dev/ttyACM0
```

ルートからなら `just flash-app api_demo` を使えます。`SAMPLE_APP_MODE` はコンパイル時に読み込まれるため、モード変更時は `mix clean` が必要です。

## サンプルモード

| モード | 内容 |
| --- | --- |
| `api_demo` | 基本描画、RGB565 画像、スプライト転送の静止画デモ。 |
| `visual_check` | 色、文字基準位置、フォント、画像転送、スプライト変形の表示確認。 |
| `visual_extended` | 全8回転方向、全6色深度、座標変換と透過キーの表示確認。 |
| `nif` | NIF の基本描画、エラー経路、バッチ処理のスモークテスト。 |
| `face` | CoreS3 の画面でまばたきとタッチ反応を試す Stack-chan 風の顔（既定モード、サーボ操作なし）。 |
| `all` | 描画・画像・スプライトなどをまとめて確認。 |
| `dma` | PSRAM 転送後の再描画・破棄・再作成を確認。 |
| `moving_icons` | Elixir で6個のアイコンを更新するデモ（5 FPS 上限）。 |
| `moving_icons_native` | C++ / FreeRTOS で50個のアイコンを描画し、FPS と ESP32 ヒープ統計を出力するデモ。 |
| `resource_stress` | 96x64 スプライトの確保・解放を100回（10回ごとにバス再初期化）繰り返し、160x120 スプライトの確保上限と解放後の再確保を確認。 |
| `spi_handoff` | SPI バス再初期化と、ネイティブアニメーション停止後の描画・タッチ取得。 |
| `basic_shapes` / `text` / `japanese_text` | 図形、文字、日本語の表示。 |
| `sprites` / `sprite_protocol` | スプライトの描画・操作。 |
| `touch_calibrate` | タッチ較正（画面での操作が必要）。 |
| `perf` | 通常呼び出しとバッチの計時。 |

## API デモ

```sh
just flash-app api_demo
just monitor
```

`api_demo ok` と出力され、画面中央に `API DEMO`、色矩形、RGB565 画像、透過キーを使ったスプライト、回転・拡大スプライトが表示されることを確認します。静止画を確認できるよう、画面は待機状態になります。

## 表示確認

基本的な表示確認:

```sh
just flash-app visual_check
just monitor
```

回転・色深度・変形の確認:

```sh
just flash-app visual_extended
just monitor
```

各ページの `ok viewport=...` ログと、実際の画面表示を確認してください。詳しい期待結果は [表示確認デモ](../../docs/visual-extended.md) を参照してください。

## 配線と設定

既定は M5Stack CoreS3 + ILI9342C です。`SAMPLE_APP_BOARD=piyopiyo-pcb` を付けて再構築すると、ILI9488 と XPT2046 の設定に切り替わります。ボード設定はコンパイル時に選ぶため、切り替え時は `mix clean` が必要です。`nif` と `api_demo` も選択した実行時設定を使います。

別のパネルや配線を使う場合は [Getting Started](../../docs/getting-started.md) と [基板別設定](../../docs/boards/m5stack.md) を参照してください。

描画内容やモードの変更はアプリの再書き込みだけで試せます。`native/`、`native/CMakeLists.txt`、LovyanGFX、SDK 設定の変更には firmware の再構築・書き込みも必要です。

書き込み後は `tio -b 115200 /dev/ttyACM0`（ルートからは `just monitor`）でログを確認します。モニターを終了してから次の書き込みを行ってください。
