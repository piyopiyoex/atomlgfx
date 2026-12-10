# 共通 API 整合化ロードマップ

状態: Phase 1〜4 の実装とホスト検証済み。Phase 5 は継続中。親 Issue: #17。統合 PR: #25（draft）。共通仕様: [api-compatibility.md](api-compatibility.md)。

| 段階 | 対応 | 状況 |
| --- | --- | --- |
| Phase 1 | 色・datum の基準確定、修正、適合テスト | 実装・ホスト検証済み、実機未検証 |
| Phase 2 | facade、操作名、初期化・終了、戻り値、エラー・旧 API 移行 | 実装・ホスト検証済み、実機未検証。一部移行・エラー契約は残作業 |
| Phase 3 | :screen、スプライト ID、転送先、画面反映 | 実装・ホスト検証済み、実機未検証。生成・削除の共通化は Phase 4 |
| Phase 4 | フォント、sprite lifecycle、画像転送、pivot・zoom | 実装・ホスト検証済み、実機未検証。文字集合・残る適合性は後続 |
| Phase 5 | 共通サンプル、適合性、実機、移行ガイド | 共通サンプル・ホスト検証・AVM 生成・移行ガイド整備済み。ESP32 実機・残る適合性は未完了 |

## Phase 1 の変更点

- 名前付き色: light_grey / light_gray: 0xC618 → 0xD69A、orange: 0xFD20 → 0xFDA0、green_yellow: 0xAFE5 → 0xB7E0。grey / gray を追加。purple、pink、silver は上流と一致しているため維持する。
- `Color.normalize/1`、`TextDatum.normalize/1` を追加。既存の `normalize_display/1` のエラー形式は維持する。
- 文字基準位置の誤った連番マッピングを上流 enum に修正し、未定義数値を Elixir およびネイティブで拒否する。以前に生成した符号化済みバッチは再生成が必要。正しい生の enum 値は引き続き利用できる。

上流 LovyanGFX の 1.3.0 と 1.3.1 の enum.hpp は同一 blob であることを GitHub から取得して確認した。バージョンの変更は行わない。旧色の見た目を維持する場合は変更前の RGB565 数値を直接指定する。

## 検証状況（2026-12-10）

- `mix format`、`just check`、`git diff --check` 成功。ExUnit 127 件、失敗 0 件。生成プロトコル文書の一致と例示アプリのコンパイルを確認した。
- `just build-app common_drawing` 成功。共通描画モジュールは LovyanGFX Elixir と同一 Git blob（`c79291afd7019cfe06d38e5fdc384fc0359dd1f9`）。Pi 3 側では目視確認済み。
- 詳細: [共通サンプル作業記録](worklog/2026-12-10-common-drawing-sample.md)、[移行ガイド](migration-guide.md)。初期実装時の各 Phase の作業記録は履歴として維持する。

## Phase 5 の残作業

- ESP-IDF / AtomVM firmware のビルドと ESP32 実機検証。対応 AVM と組み合わせ、旧バッチ再生成・描画・リソース解放を確認する。
- 旧 API の回帰、文字倍率境界値、入力範囲・エラー分類、非推奨警告の整備。
- 日本語フォント有効・無効の両構成、最小保証文字集合、メモリ不足・排他・性能・描画品質の検証。

各フェーズの完了条件は親 Issue に従う。MovingIcons の実装整合化自体は対象外。
