# 非推奨 API 削除後の実機回帰検証

- 日付: 2026-12-11
- 対象: [PR #34](https://github.com/piyopiyoex/atomlgfx/pull/34)、実機確認時のソース [`4979723`](https://github.com/piyopiyoex/atomlgfx/commit/49797231121ca71283aca400dad6d6f112ad7550)
- 目的: 旧 `AtomLGFX.LGFX` の削除後も、公開描画 API、内部 NIF、ハンドル付き操作および既存のバッチ処理が動作することを確認する。

## 検証環境

ESP32-S3 / ILI9488（piyopiyo-pcb 系の既定配線）、XPT2046、PSRAM スプライト有効。開発環境は AtomVM `e2cacc998f455ad66b1aa9e6391f7b32928cc38d`、ESP-IDF 5.5.4。実機には既存のカスタム AtomVM ファームウェアを使用し、各 AVM を書き換えた。実機ファームウェアの完全なビルド識別子は未記録。

[変更後の CI](https://github.com/piyopiyoex/atomlgfx/actions/runs/48780998742) は成功した。

## 実機結果

| コマンド | 確認結果（シリアルログ） |
| --- | --- |
| `just hello` | `hello_world: draw complete`、`Return value: ok` |
| `just flash-app nif` | `nif_api_smoke ok`、`nif_error_path ok`、`nif_smoke ok viewport=480x320`、`nif_smoke close=:ok`、正常終了 |
| `just flash-app spi_handoff` | protocol / write session、青・緑の描画、バス再初期化、ネイティブアニメーション停止、close / reopen、`spi_handoff ok`、正常終了 |
| `just flash-app api_demo` | `api_demo initialized`、`api_demo viewport=320x480`、`api_demo ok`（静止画保持のため終了待ち） |

`nif` と `api_demo` は 20 MHz、`spi_handoff` は 60 MHz の SPI 書き込み設定で実行した。API デモは初期回転のままなので 320×480、NIF スモークと SPI handoff は回転1で 480×320 となる。

矩形120命令の計測では符号化 1,098,275 µs、個別 NIF 呼び出し 416,925 µs、バッチ送信 153,898 µs。符号化を除いたバッチ送信は約2.70倍。性能保証ではなく動作確認時の参考値とする。

## 未確認事項

- ILI9488 の物理画面についてはシリアルログで描画成功を確認したが、目視結果の明示的な記録はない。
- SPI handoff のタッチ応答はすべて `{:ok, :none}`。物理タップによる座標取得は未確認。
- 今回の変更からのファームウェア再構築・書き込みは未実施。ネイティブ操作契約は変更していない。

## M5Stack CoreS3 の切り分け

CoreS3 では既存の face デモの動作と USB シリアル接続を確認した。CoreS3 用設定を加えた一時的な Hello World の AVM を書き込むと、AtomVM `e2cacc99` がアプリを読み込んだ後に `Return value: error` で終了した。NIF 初期化のログや Hello World の成功メッセージは得られず、原因は未特定。

既定配線の ILI9488 に戻して上記4モードが成功したため、旧 API 削除による一般的な回帰は再現していない。CoreS3 固有の設定・起動経路の調査は別途行う。今回の CoreS3 対応を検証済みとはしない。

一時的なサンプル変更は残っておらず、実機確認後の `git status --short` と `git diff --check` は出力なしだった。
