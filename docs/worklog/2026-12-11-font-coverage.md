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

## 追加目視検証と高速リストの非黒色透過（2026-12-11）

- 対象: `8ce3b50`、ESP32-S3 / ILI9488 (320×480)。`just check` は139件成功、REUSE 検査も成功。
- `common_visual_extended` は R0〜R7、D1/D2/D4/D8/D16/D24、T の全15ページで API 成功および利用者の目視 PASS を確認。回転の偶奇に応じた viewport の切り替えもログで確認した。
- `fast_list_visual` は全行の API 成功ログと正常終了を確認したが、RED KEY の赤領域が残ったため目視 FAIL。NONE / BLACK KEY の個別目視結果は未記録。
- 原因候補: 高速変形リストの `pushRotateZoom` が RGB565 値を `uint32_t` のまま渡していた。単体の経路と同じ RGB888 変換を用い、パレット index は変換しない。フレーム描画も同じリスト処理を通る。単純リストの fallback にも同じ変換を適用し、RGB565 raw buffer の `pushImage` には型付き `rgb565_t` を渡す（上流の raw key overload と区別）。バッファの swap 設定やプロトコル形式は変更しない。
- 回帰確認: 非黒色キーの wire encoding を検査するテストを追加し、実機デモに GREEN KEY を追加する。wire テストは実描画の代替ではない。
- 修正後の検証結果は以下に追記する。

### 修正後の実機再検証（2026-12-11）

- `just format`、`just check`、`just check-native`、`just check-license` が成功。ExUnit 140件、失敗0件。プロトコル定義、AtomVM import（30 BEAM ファイル）、日本語フォントの保証文字464字、HexDocs、REUSE 3.3（184ファイル）も確認した。
- JP 有効 firmware のビルド・書き込みが成功（`flash complete`、`install complete`）。
- ESP32-S3 / ILI9488（横向き 480×320）で `fast_list_visual` を再確認し、全4行が期待どおりに描画されることを利用者の目視報告で確認した。

| 項目 | 期待結果 | 目視結果 |
| --- | --- | --- |
| NONE | 赤・黒・緑を表示 | PASS |
| BLACK KEY | 黒領域が青地になる | PASS |
| RED KEY | 赤領域が青地になる | PASS |
| GREEN KEY | 緑領域が青地になる | PASS |

赤色キーで赤領域が残る不具合は、native 側の透過色変換の修正後に再現しなくなった。非黒色キーの wire encoding テストと実機目視検証の両方で確認した。

残項目: 修正後の `common_visual_extended` 全15ページの再確認、単純リスト・領域リスト・フレーム描画、パレット index、非ゼロ `y_offset`、`approx_cull` の実機検証。`just check-native` は component link と CMake 構成の確認であり、これらの描画結果を保証するものではない。
