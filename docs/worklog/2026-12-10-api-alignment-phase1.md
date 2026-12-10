# 2026-12-10 共通 API 整合化 Phase 1

親 Issue #17。current main から作業ブランチを作成。公式 LovyanGFX 1.3.0 および 1.3.1 の enum.hpp を照合した（同一 blob）。合意済みの色・文字基準位置の修正と共通テストを先行実装。

- 名前付き色: light_grey / light_gray: 0xC618 → 0xD69A、orange: 0xFD20 → 0xFDA0、green_yellow: 0xAFE5 → 0xB7E0。grey / gray を追加。purple、pink、silver は上流と一致しているため維持する。
- `Color.normalize/1`、`TextDatum.normalize/1` を追加。既存の `normalize_display/1` のエラー形式は維持する。
- 文字基準位置の誤った連番マッピングを上流 enum に修正し、未定義数値を Elixir およびネイティブで拒否する。以前に生成した符号化済みバッチは再生成が必要。正しい生の enum 値は引き続き利用できる。

## 検証

- 上流ヘッダーの照合、現行ソース・関連テストの静的確認: 実施。
- 共通 ExUnit テスト: 追加したが実行していない。
- Elixir/Mix は作業環境に存在しない。format、コンパイル、NIF ビルド、実機検証は未実施。
- 実機で名前付き色、datum 12種、描画結果を比較する。AtomLGFX は旧バッチを再生成し、未定義の値が拒否されることを確認する。
- MovingIcons は変更していない。
