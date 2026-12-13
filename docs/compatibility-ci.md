# ライブラリ間の互換性 CI

## 目的

[共通 API 仕様](api-compatibility.md) のうち、実機不要で直接比較できる契約の回帰を検出する。全 export の一致は要求せず、環境固有の拡張を維持する。

## 検査対象

- トップレベル facade の共通関数と arity
- 共通色29種類の RGB565 値、変換、LE バイナリー、全16ビット値の RGB888 展開と byte swap
- 12種類の文字基準位置と centre 別名
- 一部の不正入力の共通エラー
- 日本語フォントの最小保証文字集合の一致と両方の実データ

## 実行方法

AtomLGFX の GitHub Actions で Cross-library compatibility を選択する。手動実行では LovyanGFX Elixir の branch、tag、SHA を指定できる。既定値は main。毎週月曜日の 02:17 UTC に両方の main を比較する。検査用コード、共通 API 仕様、ライブラリ実装、依存定義、フォント定義、workflow の変更 PR でも実行する。比較した実際の commit をログに残す。

通常のホスト CI は別リポジトリに依存しない。この workflow は独立した補助検査で、他リポジトリの変更に伴う失敗もあり得るため、通常のマージ必須チェックにはしない。

描画命令の成功時の意味、画素、スプライトの native lifecycle、タッチ、実機動作は今回の比較対象外。各ライブラリ固有のテストと実機検証を維持する。

## 確認状況

初回の [CI](https://github.com/piyopiyoex/atomlgfx/actions/runs/48871552996) では共通 API の 5 テストが成功し、両ライブラリで必須 464 glyph を確認した。比較対象は AtomLGFX の PR マージ検証用 commit `56897807aaaeb8cd636a2bc036a4b641eff15319` と LovyanGFX Elixir の `7db303b0c53126d2fc4b826a78d79d02dd1b070f`。main への同期後の [互換性 CI](https://github.com/piyopiyoex/atomlgfx/actions/runs/49110653766) でも 5 テストと必須 464 glyph の検査に成功した。比較対象は AtomLGFX の PR マージ検証用 commit `e46285d00263baaf54fc5afdce05580b7568c1e1` と LovyanGFX Elixir の `1260938646d218e05b7256b58f1218d7c56dec54`。
