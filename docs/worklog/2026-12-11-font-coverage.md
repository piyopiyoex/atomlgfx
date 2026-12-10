# 日本語フォントの追加適合性検証（2026-12-11）

関連: PR #25、Issue #27、#28、#29。

## 検証結果

- ESP32-S3 / ILI9488 320×480、XPT2046、8 MB flash。JP 無効 firmware で `common_font_off` を実行し、`{:error, {:unsupported_font, :jp}}`、`ascii ok`、`cleanup=:ok`、`Return value: ok` を確認。ASCII の目視結果は別途未記録。
- `LGFX_PORT_ENABLE_JP_FONTS=ON` へ戻して `common_visual` を実行。A〜F の全6ページの API 成功ログと利用者の目視 PASS を確認。色8種類、datum 12種類、日本語フォント切替、回転0/1の RGB565 とクリッピング、単体スプライト変形・赤色キー透過。
- 両構成で追加 CMake 引数を渡した Justfile の firmware ビルド成功。JP 無効 firmware 1,787,392 bytes、JP 有効 firmware 1,803,760 bytes。factory partition 1,835,008 bytes に対し空きはそれぞれ 47,616 bytes (2.59%) / 31,248 bytes (1.70%)。差 16,368 bytes（約15.98 KiB）。同一環境での観測差であり、厳密なバイナリ差分分析ではない。容量余裕の課題は継続。
- 開発機で旧フォント解析ツールを実行し、AtomLGFX 464文字 / 14,097 bytes、Nerves vendor 1.3.1 の Gothic 16 4,425文字 / 159,271 bytes、共通464文字、AtomLGFX 固有0文字と確認。

## 対応

[最小保証文字集合](../font-coverage.md) を文書化し、固定基準と Elixir のホスト側検査を追加する。Python は調査時のみ使用し、リポジトリの新規ツールは Elixir に統一する。JP 無効モードのソース変更は別途同じ作業ブランチに含める。

## 未確認

全464文字の目視、全回転方向、全深度、高速リストの非黒色透過の実機検証、物理タッチ、容量余裕改善は別途実施する。

## Elixir 版の検証結果（2026-12-11）

両リポジトリの `just check-fonts`、cross check、パーサー自己テスト成功。AtomLGFX 137件、LovyanGFX Elixir 65件、Quickstart 24件成功（実機専用4件除外）。共通ファイル4件の Git blob 一致、CI 成功（`ef759ad` / `aadea86`）。新しい Elixir の bitstring size 警告は pin operator で修正済み。
