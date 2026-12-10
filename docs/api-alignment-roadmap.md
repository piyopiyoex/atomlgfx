# 共通 API 整合化ロードマップ

状態: 基本方針合意済み・実装中。親 Issue: #17。共通仕様: [api-compatibility.md](api-compatibility.md)。

| 段階 | 対応 | 状況 |
| --- | --- | --- |
| Phase 1 | 色・datum の基準確定、修正、適合テスト | 初期実装済み、未実行・実機未検証 |
| Phase 2 | facade、操作名、初期化・終了、戻り値、エラー・旧 API 移行 | 初期実装済み、未実行・実機未検証。一部移行・エラー契約は残作業 |
| Phase 3 | :screen、スプライト ID、転送先、画面反映 | 初期実装済み、未実行・実機未検証。生成・削除の共通化は Phase 4 |
| Phase 4 | フォント、sprite lifecycle、画像転送、pivot・zoom | 初期実装済み・未実行・実機未検証。文字集合・残る適合性は後続 |
| Phase 5 | 共通サンプル、適合性、実機、移行ガイド | 共通描画サンプル・ホスト適合テストを追加（実行未確認）。移行ガイド・残る適合性・実機検証は未完了 |

## Phase 1 の変更点

- 名前付き色: light_grey / light_gray: 0xC618 → 0xD69A、orange: 0xFD20 → 0xFDA0、green_yellow: 0xAFE5 → 0xB7E0。grey / gray を追加。purple、pink、silver は上流と一致しているため維持する。
- `Color.normalize/1`、`TextDatum.normalize/1` を追加。既存の `normalize_display/1` のエラー形式は維持する。
- 文字基準位置の誤った連番マッピングを上流 enum に修正し、未定義数値を Elixir およびネイティブで拒否する。以前に生成した符号化済みバッチは再生成が必要。正しい生の enum 値は引き続き利用できる。

上流 LovyanGFX の 1.3.0 と 1.3.1 の enum.hpp は同一 blob であることを GitHub から取得して確認した。バージョンの変更は行わない。旧色の見た目を維持する場合は変更前の RGB565 数値を直接指定する。

## 残作業

Phase 2 の初期実装は [作業記録](worklog/2026-12-10-api-alignment-phase2.md) を参照する。Phase 3 は [作業記録](worklog/2026-12-10-api-alignment-phase3.md) を参照する。Phase 4 は [作業記録](worklog/2026-12-10-api-alignment-phase4.md) を参照する。次は Phase 5 の共通サンプル・適合性・移行ガイドと検証を進める。旧 AtomLGFX のハンドル付き arity との衝突、Native / Null backend の初期化状態、close、同期・排他制御、既存利用者の移行に注意する。各フェーズの完了条件は親 Issue に従う。MovingIcons は対象外。

ホストの Elixir/Mix が利用できないため、実行テストは未実施。実機で文字基準位置12種と名前付き色を表示し、色と配置、旧バッチ再生成、ドライバー固有の挙動を確認する。
