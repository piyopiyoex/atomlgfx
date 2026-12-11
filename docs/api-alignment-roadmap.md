# 共通 API 整合化ロードマップ

状態: Phase 1〜4 の実装と主要な共通 API の両実機検証、Phase 5 の主要検証・移行ガイド整備済み。主要な実装と検証を終え、残課題を後続 Issue に分離した。親 Issue: #17。統合 PR: #25。共通仕様: [api-compatibility.md](api-compatibility.md)。

## 追加検証状況（2026-12-11）

以下は前日の検証記録に対する追記である。

- `bac60d3` 時点でホスト140件成功。日本語の最小保証文字集合464文字をフォントデータで検証済み。
- ESP32-S3 / ILI9488 で共通拡張デモ15ページ（R0〜R7、D1/D2/D4/D8/D16/D24、T）の API 実行と目視確認に成功した。
- 高速リスト転送で発見した透過キーの変換不具合を修正し、回転・拡縮リストの4行を実機で再確認した。その他の最適化経路や修正後の共通拡張デモ全体の再確認は未記録。
- 共通仕様、最小保証文字集合、共通描画および共通拡張デモのソースは Nerves 側 `5f26526` と同一の Git blob である。
- 既存の後続 Issue は維持し、フォント保証文字集合・全深度の代表的実機確認については今回の検証結果を優先する。詳細は [拡張デモ](visual-extended.md) と [修正コミット](https://github.com/piyopiyoex/atomlgfx/commit/bac60d3) を参照する。

| 段階 | 対応 | 状況 |
| --- | --- | --- |
| Phase 1 | 色・datum の基準確定、修正、適合テスト | ホスト検証、代表8色・datum 12種の実機目視済み |
| Phase 2 | facade、操作名、初期化・終了、戻り値、エラー・旧 API 移行 | ホスト検証、実機の初期化・終了・再初期化・代表的エラー確認済み |
| Phase 3 | :screen、スプライト ID、転送先、画面反映 | ホスト検証、合成・透過・ID 1/254・解放・代表的エラー確認済み |
| Phase 4 | フォント、sprite lifecycle、画像転送、pivot・zoom | 実機のフォント切替・RGB565・クリッピング・回転0/1・変形確認済み。残る文字集合等は未確認 |
| Phase 5 | 共通サンプル、適合性、実機、移行ガイド | 両実機の共通サンプル、既存デモ6種、契約・目視テスト、互換性対策、移行ガイド整備済み。残課題は下記 |

## Phase 1 の変更点

- 名前付き色: light_grey / light_gray: 0xC618 → 0xD69A、orange: 0xFD20 → 0xFDA0、green_yellow: 0xAFE5 → 0xB7E0。grey / gray を追加。purple、pink、silver は上流と一致しているため維持する。
- `Color.normalize/1`、`TextDatum.normalize/1` を追加。既存の `normalize_display/1` のエラー形式は維持する。
- 文字基準位置の誤った連番マッピングを上流 enum に修正し、未定義数値を Elixir およびネイティブで拒否する。以前に生成した符号化済みバッチは再生成が必要。正しい生の enum 値は引き続き利用できる。

上流 LovyanGFX の 1.3.0 と 1.3.1 の enum.hpp は同一 blob であることを GitHub から取得して確認した。バージョンの変更は行わない。旧色の見た目を維持する場合は変更前の RGB565 数値を直接指定する。

## 検証状況（2026-12-10）

- 最終 `just check`: ExUnit 131件、失敗0件。生成プロトコル一致、例示アプリのコンパイル、HexDocs、既知の未対応 imports 4種の検査（30 BEAM files）が成功。REUSE 174/174ファイル適合、コンポーネントリンク・CMake configure 3構成成功。
- ESP-IDF v5.5.4 / AtomVM `e2cacc99` の firmware 構築・書き込み、Hello World、共通描画の目視確認に成功。共通描画モジュールは LovyanGFX Elixir と同一 Git blob（`c79291afd7019cfe06d38e5fdc384fc0359dd1f9`）。
- 既存デモ6種の短時間実行回帰に成功。SPI handoff の目視・物理タッチ座標は未確認。
- `common_contract` のライフサイクル、入力・境界値、スプライト管理・解放、診断 API と `common_visual` の A〜F 目視検証が成功。
- AtomVM 未対応の `Keyword.keys/1`、`Keyword.values/1`、`Map.update/4`、`Map.update!/3` の実行時参照を解消し、既知の関数の再混入防止を CI と Justfile に追加。
- 詳細: [共通サンプル・既存デモ](worklog/2026-12-10-common-drawing-sample.md)、[最終適合性検証](worklog/2026-12-10-api-alignment-final-validation.md)、[移行ガイド](migration-guide.md)。初期実装時の各 Phase の作業記録は履歴として維持する。

## Phase 5 の残作業・レビュー事項

- 共通仕様と残る入力範囲・エラー分類・非推奨警告、旧バッチ再生成の移行実例、未検証の旧 API・高速リスト転送の確認。
- 日本語フォント無効構成・最小保証文字集合、全深度・回転方向、メモリ不足・排他・長時間稼働・性能、SPI handoff の目視・物理タッチ座標。
- factory partition の残り31,248 bytes（約1.7%）を今後の native 変更時に再計測する。追加引数付き Justfile の firmware 操作は別途確認する。コード検証時点のリモート CI（`9cc5062`）は成功した。
- Nerves 側の残る実機回帰と、両PRの最終レビュー。各フェーズの完了条件と未検証項目の扱いは親 Issue に従う。MovingIcons の実装整合化は対象外。

### 後続 Issue

- [#26](https://github.com/piyopiyoex/atomlgfx/issues/26): 共通引数範囲・精度・エラー契約、旧バッチ移行と追加適合性
- [#27](https://github.com/piyopiyoex/atomlgfx/issues/27): 日本語フォントの最小保証文字集合と無効構成
- [#28](https://github.com/piyopiyoex/atomlgfx/issues/28): firmware 容量余裕
- [#29](https://github.com/piyopiyoex/atomlgfx/issues/29): SPI handoff・物理タッチ
- [#30](https://github.com/piyopiyoex/atomlgfx/issues/30): メモリ・排他・長時間稼働・性能
- [LovyanGFX Elixir #14](https://github.com/piyopiyoex/lovyangfx_elixir/issues/14): Pi 4・SHARP Brain 等の追加実機検証

Nerves 側の最終デモ目視・IEx 切替は成功し、数値引数の事前検証を `6b5f248` で修正した。修正後の firmware 実機再検証は未実施。共通仕様の未確定部分と未検証項目は上記で追跡し、マージ判断はレビューで行う。
