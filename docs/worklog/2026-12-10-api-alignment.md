# 共通 API 整合化の実装記録

日付: 2026-12-10〜2026-12-11  
親 Issue: [#17](https://github.com/piyopiyoex/atomlgfx/issues/17)  
統合 PR: [#25](https://github.com/piyopiyoex/atomlgfx/pull/25)

## 目的

AtomVM / ESP32 向け AtomLGFX と Nerves / Linux 向け LovyanGFX Elixir で、基本的な描画命令と公開 API の考え方をそろえる。描画コードを共有しながら、firmware、framebuffer、タッチ、最適化描画などの環境固有機能は各ライブラリに残す。

## 主な設計判断

1. **色と文字位置:** LovyanGFX 1.3.0 / 1.3.1 の enum を基準に RGB565 色定数と12種類の TextDatum をそろえる。旧色を維持したい場合は旧 RGB565 値を明示する。
2. **公開 facade:** AtomLGFX と LovyanGFX をそれぞれトップレベル facade とし、init / render / display / close、寸法・回転取得を共通化する。
3. **状態管理:** 新しい常駐プロセスを追加せず、既存 native singleton と lock を利用する。初期化は明示し、close はリソースを解放する。
4. **描画のまとまり:** render は命令リストを順番に実行する。既定で最後に画面へ反映し、display: false で自動反映を抑止できる。途中失敗時に実行済み命令は rollback しない。
5. **ターゲットとスプライト:** 主画面は :screen、共通 ID は整数1..254。ターゲット選択は render 内に閉じ、存在しない ID・重複・自己転送・選択中の削除を拒否する。
6. **フォントと画像:** :ascii / :jp、文字状態を維持する set_font、little-endian RGB565 の push_rgb565 を共通化する。文字集合・出力形式・メモリ上限は環境固有。
7. **互換性:** 旧 facade、ハンドル付き API、batch、名前付きスプライト、画像・タッチ等の独自機能は移行期間中維持する。新しい NIF opcode を使う場合はアプリと firmware を対応する同じリビジョンにそろえる。

詳細な決定理由は [ADR](../adr/README.md)、公開契約は [共通 API 仕様](../api-compatibility.md)、既存コードからの変更は [移行ガイド](../migration-guide.md) を参照する。

## 実装のまとまり

| 領域 | 実装内容 |
| --- | --- |
| 色・datum | 名前付き色、RGB565/RGB888 変換、TextDatum 正規化、旧誤マッピングの修正 |
| facade・lifecycle | トップレベル API、明示的 init/close、render/display、共通エラー形式 |
| sprite target | :screen、整数 ID、ターゲット選択、転送、リソース検査 |
| drawing features | sprite lifecycle、font switch、LE RGB565 image、pivot / rotate / zoom |
| samples / tooling | 共通描画、拡張ビジュアルデモ、移行ガイド、適合テスト、AtomVM import check |

## 検証結果

### AtomLGFX / ESP32-S3

- ホスト ExUnit: 140件成功、失敗0件。
- Native component link と CMake configure 3構成成功。AtomVM import check は30 BEAM files、REUSE 3.3 は184/184 files。
- 日本語フォント最小保証文字集合464文字のデータ収録を検査。
- ESP32-S3 / ILI9488 で共通拡張デモ15ページ（R0〜R7、D1/D2/D4/D8/D16/D24、T）を目視確認。
- fast-list の NONE / BLACK KEY / RED KEY / GREEN KEY を実機で確認。RGB565 透過キーを RGB888 に変換する native 修正を含む。
- GitHub Actions [Repo-wide policy checks #48710886920](https://github.com/piyopiyoex/atomlgfx/actions/runs/48710886920) の3 jobが成功。

### Nerves / Raspberry Pi 3

- ライブラリ66件成功（実機専用4件除外）、Quickstart 26件成功。日本語保証文字464文字、HexDocs HTML / Markdown / EPUB を検査。
- ARMv7 NIF と firmware の build / OTA 成功。
- direct BGRA32 framebuffer の1/2/4/8-bit 直接転送・RGB565 合成・画素値・padding のホスト回帰テスト成功。
- D1/D2/D4/D8/D16/D24/T、R0〜R7 の実機表示と BasicOps → MovingIcons → BasicOps の回帰を確認。
- firmware は Valid (A)。boot ID は検証前後で一致し、最終確認時 uptime は約1時間15分、memory usage は58 MB（7%）。
- GitHub Actions [CI #59](https://github.com/piyopiyoex/lovyangfx_elixir/actions/runs/48708988498) の3 jobが成功。

## 既知の制約と後続作業

- 全入力境界・全 native error path・旧 batch の移行実例などの追加適合性は [AtomLGFX #26](https://github.com/piyopiyoex/atomlgfx/issues/26)。
- 日本語フォントの最小保証集合外・未収録文字の描画挙動は [#27](https://github.com/piyopiyoex/atomlgfx/issues/27)。
- factory partition 容量は最終 native 変更後に再計測する（[#28](https://github.com/piyopiyoex/atomlgfx/issues/28)）。
- SPI handoff・物理タッチ座標は [#29](https://github.com/piyopiyoex/atomlgfx/issues/29)。
- メモリ、排他、長時間稼働、性能は [#30](https://github.com/piyopiyoex/atomlgfx/issues/30)。
- Pi 4、SHARP Brain、別 framebuffer 構成は [LovyanGFX Elixir #14](https://github.com/piyopiyoex/lovyangfx_elixir/issues/14)。

これらは追加機種・追加経路・境界条件の継続検証であり、確認済みの ESP32-S3 / Pi 3 構成に対する共通 API 統合とは分けて追跡する。

## 関連記録

- [共通描画サンプルと AtomVM 実機回帰](2026-12-10-common-drawing-sample.md)
- [最終適合性検証と開発環境整備](2026-12-10-api-alignment-final-validation.md)
- [日本語フォントの追加適合性検証](2026-12-11-font-coverage.md)
