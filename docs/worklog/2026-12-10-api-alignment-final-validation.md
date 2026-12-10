# 2026-12-10 共通 API の最終適合性検証と開発環境整備

親 Issue #17、統合 PR #25（draft）。[共通サンプル・既存デモの検証記録](2026-12-10-common-drawing-sample.md) に続く記録。

## 対象と環境

- ESP32-S3 / ILI9488、Flash 8 MiB、PSRAM 8 MiB（80 MHz）。AtomVM `e2cacc998f455ad66b1aa9e6391f7b32928cc38d`、ESP-IDF v5.5.4。firmware の構築時設定で SPI 書込 20 MHz、読込 10 MHz。CPU 160 MHz。既存デモの一部は実行時設定で書込 60 MHz。
- ThinkPad / LMDE 7、ホスト Elixir 1.19.5、OTP 28。既存 firmware を維持し、追加テストでは AVM のみを書き換えた。
- 対象コミット: `566a9e9`（契約テスト）、`4c82ff9`（目視テスト）、`23883ff`（診断互換性）、`0dcf81c`（開発ツール）。

## 共通 facade の契約検証

`just flash-app common_contract`、`just monitor` で実施。初期化前のエラー、冪等な close、二重初期化、再初期化、寸法・回転 0/1、空 render、入力エラー、色・datum の正規化、文字倍率の上下限・小数を確認した。スプライト ID 1 / 254 の生成、重複、未存在、選択中の削除、自己転送、ターゲット分離、再利用、close 後の解放を検証した。

```text
common_contract lifecycle ok viewport=320x480
common_contract inputs ok
common_contract diagnostics ok
common_contract sprites ok
common_contract ok
common_contract cleanup=:ok
Return value: ok
```

上記は診断 API 追加後の再検証ログ。初回のホストテストは129件成功、失敗0件。最終は131件成功、失敗0件。

## 共通 facade の目視検証

`just flash-app common_visual`、`just monitor` で6画面を描画し、利用者が A〜F の全画面を目視確認した。

| 画面 | 内容 | 結果 |
| --- | --- | --- |
| A colors | 赤・緑・青・白・橙・紫・桃・明灰 | 描画成功・目視正常 |
| B datum | top/middle/bottom/baseline × left/center/right | 描画成功・目視正常 |
| C fonts | ASCII → 日本語 → ASCII、文字状態の維持 | 描画成功・目視正常 |
| D rgb565_r0 | 320 × 480、直接・sprite 経由・左右クリッピング | 描画成功・目視正常 |
| E rgb565_r1 | 480 × 320、回転後の画像転送・クリッピング | 描画成功・目視正常 |
| F sprites | pivot・90°回転・2倍拡大・透過キー | 描画成功・目視正常 |

`common_visual render_complete (visual check required)` を確認。最終画面は保持するため、正常終了や close の検証とは区別する。目視は厳密な色測定、全字形、全回転方向を保証しない。

## AtomVM 標準ライブラリ互換性

ホスト BEAM の `:beam_lib.chunks/2` で外部参照を抽出し、`:beam_disasm.file/1` で呼び出し元を調べた。固定 AtomVM の Elixir/Erlang ライブラリ、BIF/NIF 登録と照合した。

- 先行修正: facade の実行時 `Keyword.keys/1` をパターンマッチへ変更。
- Diagnostics に残っていた `Keyword.values/1`、`Map.update/4`、`Map.update!/3`（19箇所）を既存の opcode 検索と `Map.get/3`・`Map.fetch!/2`・`Map.put/3` を用いた処理に置換した。公開 API、集計形式、通常描画の高速経路は変更しない。
- Codec 等のモジュール属性でのみ使う関数と、Guards のマクロ展開用 `Macro.Env` 等は維持した。
- `common_contract` で `BinaryBatch.summary/1`、`diagnose/1`、`compare/2`、`check_budget/2` の代表的な正常・異常系を実機確認。修正後の対象3関数の BEAM 外部参照は空リストだった。

## 開発ツール

`tools/` に旧 scripts ディレクトリの3ファイルを移動し、CI・REUSE・文書・生成物・リンク検査のパスを更新した。`just format`、分割検査、`just docs`、`just check-atomvm-imports` などを追加。既存レシピは維持した。

`just --list`、`just format`、`just check`、`just check-license`、`just check-native`、ステージ済み差分の検査が成功。ExUnit 131件・失敗0件、既知の未対応関数4種の検査は30 BEAM files で成功、HexDocs は警告なし、REUSE 3.3 は174/174ファイル適合。ネイティブコンポーネントリンク検査とCMake configure 3構成が成功した。旧パスの `git grep` は該当なし。CI への検査追加は実施したが、リモートCIの結果は本記録の対象外。追加引数付き `just info`、新レシピによる firmware の再構築・書き込みは未確認。

## 判定・残課題

主要な共通描画と契約は ESP32-S3 および Raspberry Pi 3 で確認済み。仕様の完全実装・全環境での互換性やマージ承認を意味しない。

- ESP32: 日本語フォント無効構成、最小保証文字集合、全深度・回転方向・入力範囲・エラー分類、旧符号化バッチの移行実例、高速リスト転送の追加ケース、メモリ不足・並行性・長時間稼働、SPI handoff の物理タッチ座標と目視。
- factory partition の使用量は1,803,760 / 1,835,008 bytes、残り31,248 bytes（約1.7%）。本検証の AVM 更新では増えていない。将来の native 変更では再計測する。
- AtomVM imports 検査は固定版で確認した4関数の再混入防止であり、全BIF/NIF・間接呼び出し・BEAM命令の完全監査ではない。
- Nerves: 最終版の既存デモ目視・タッチ、4件の実機専用テスト、他の framebuffer・実機などは関連PR #13 で管理する。

既存 MovingIcons の実装整合化やリリースは今回の範囲外。残課題の扱いとマージ判断は親 Issue・レビューで決定する。
