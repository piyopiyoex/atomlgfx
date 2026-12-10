# 2026-12-10 共通描画サンプル（Phase 5）

## 目的と実装

AtomLGFX と LovyanGFX Elixir で同じ描画命令列を使用できることを、独立した静止画サンプルで確認する。
共通の [`SampleApp.CommonDrawing.commands/2`](../../examples/elixir/lib/sample_app/common_drawing.ex) は画面サイズのみを引数に取り、
初期化や実際の描画処理には依存しない。200 × 144 の固定領域を中央に配置するため、
異なる画面サイズでも同じ構図を比較できる。必要な画像データはコンパイル時に生成する。

入口は `SampleApp.start(:common_drawing)`（`SAMPLE_APP_MODE=common_drawing`）。既存の表示設定、公開 facade、描画の排他制御を利用する。
既存の MovingIcons、既定起動モード、公開 API、共通仕様書は変更しない。
第三の Hex パッケージは作成せず、共通描画モジュールを両リポジトリで同期する。

## 確認項目

- `:ascii` と datum によるタイトル、3 色の矩形と LE RGB565 の 3 色画像が同じ色になること。
- 数値 ID の生成、選択中 sprite への非黒キー透過、画面への転送、pivot・90° 回転・1.5 倍拡大、削除。
- 正常時はスプライト ID 1、2 が解放されること。専用サンプル画面で未使用の ID を使う。
- 小さい画面を `{:error, {:unsupported_display_size, ...}}` で拒否すること。
- 途中失敗時は共通 render の契約どおりロールバックされない。再試行前に専用デモの表示を終了・再初期化するか、機器を再起動する。

## 検証

`test/compatibility/common_drawing_test.exs` を追加した。200 × 144、320 × 240、480 × 320、800 × 480 で命令列を検査する。
ルートで `mix format`、`cd examples/elixir && mix format`、`just check`。実機用に `just build-app common_drawing`。対応 firmware を用意してから flash する。

初期実装時点では Elixir/Mix がないため、新規テスト、format、ビルド、実機の表示結果は未確認だった。
既存の Pi 3 実機検証結果とは区別する。共通サンプルの表示品質、AtomVM 実機での動作、
日本語フォントの最小保証文字集合、移行ガイド、残るエラー契約の適合性は引き続き確認する。

## 追記: 2026-12-10 ホスト・実機検証結果

- ThinkPad / LMDE 7 で `mix format`、`just check`、`git diff --check` 成功。127 tests, 0 failures。文字倍率検証関数の実装漏れと opcode 固定値・Map パターンのテスト修正（`43781e1`）、サンプル追加（`c291c7a`）。
- `just build-app common_drawing` 成功。AVM 生成のみであり、ESP-IDF firmware・ESP32 実機は未確認。
- 両リポジトリの `common_drawing.ex` は同一 Git blob（`c79291afd7019cfe06d38e5fdc384fc0359dd1f9`）。
- [移行ガイド](../migration-guide.md) を追加した。公開 API と共通仕様書は変更しない。

## 追記: 2026-12-10 ESP32-S3 実機検証

### 環境と構築結果

- XIAO ESP32-S3 rev. v0.2、Flash 8 MiB、内蔵 PSRAM 8 MiB。ILI9488（320 × 480、rotation 0）、SPI 書込 20 MHz / 読込 10 MHz、XPT2046 接続設定。タッチ操作自体は未検証。
- ThinkPad / LMDE 7、EIM 0.23.3、ESP-IDF v5.5.4、AtomVM `0.7.0-beta.0+git.e2cacc99`、LovyanGFX submodule `6b09d5c3`。ホストの Erlang/OTP 28、Elixir 1.19.5。`libmbedtls-dev` を追加した。
- 専用 AtomVM checkout に native component をリンクし、8 MiB flash、octal PSRAM、80 MHz の追加 sdkconfig で host build、ESP32 firmware build、flash が成功した。Hello World も利用者確認済み。
- firmware は 1,803,760 bytes、factory partition は 1,835,008 bytes（残り 31,248 bytes、約 1.7%）。現状は収まるが、今後の容量増加に注意する。EIM の `compote cooking` 警告と OpenOCD udev 警告は今回の構築を妨げなかった。

### 初回の黒画面と対応

初回は AVM の書込に成功したが、画面は黒いままだった。シリアル接続が起動後だったため、その時点の例外ログは取得できなかった。
固定した AtomVM の `Keyword` 実装には `keys/1` が存在せず、facade の `render_options/1` がこれを呼んでいた。オプション検証をパターンマッチに置き換え、共通サンプルに初期化・画面サイズ・描画結果の診断ログを追加した。対応後に再書込して表示成功を確認した。初回の例外を直接観測していないため、黒画面の唯一の原因だったとは断定しない。

実機の成功ログ（抜粋）:

```text
common_drawing start
common_drawing initializing
common_drawing initialized
common_drawing viewport=320x480
common_drawing rendering
common_drawing ok
```

### 目視確認と写真

利用者が ESP32 と Pi 3 の両方で同じ構図の表示を確認した。枠、タイトル、色矩形、LE RGB565 画像、キー透過を使ったスプライト、回転・拡大スプライトが表示された。写真は反射・露出・手ぶれがあるため、厳密な色一致やピクセル単位の一致を証明するものではない。

![XIAO ESP32-S3 / ILI9488 の共通描画](../assets/common-drawing-esp32.webp)

![ESP32 と Raspberry Pi 3 の同時表示](../assets/common-drawing-cross-platform.webp)

共通サンプルの実機検証は完了。`Keyword.keys/1` の事例から、ホスト ExUnit と AVM 生成だけでは AtomVM 標準ライブラリ互換性を保証できないことを確認した。既存 NIF、MovingIcons、日本語デモ、個別エラー契約・境界値・リソース解放の回帰検証と、修正後のホストテスト結果の記録は別途行う。
