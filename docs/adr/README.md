# Architecture Decision Records

ADR は、実装手順ではなく、将来の変更時にも参照する設計判断を記録します。判断を変更するときは既存 ADR を書き換えず、新しい ADR を追加して置き換え先を明記します。

## API の設計判断

| 文書 | 決めたこと |
| --- | --- |
| [色・文字基準位置](2026-12-10-common-api-baseline.md) | LovyanGFX の値を基準に色と TextDatum をそろえる |
| [トップレベル facade と lifecycle](2026-12-10-common-facade-lifecycle.md) | トップレベル facade、明示的 init / render / close、既存 native state の利用 |
| [スプライトの識別と転送先](2026-12-10-sprite-target-selection.md) | :screen、整数 ID 1..254、render 内に閉じた target 選択 |
| [フォント・スプライト・RGB565 画像](2026-12-10-common-drawing-features.md) | sprite lifecycle、font state、little-endian RGB565 |

## AtomLGFX 固有

| 文書 | 決めたこと |
| --- | --- |
| [Elixir-first repository structure](0001-elixir-first-repository-structure.md) | Elixir package と ESP-IDF native component の配置・責務 |

## 開発・保守

- [CI と品質検査の統一](2026-12-11-ci-alignment.md)
