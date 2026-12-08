# Elixir-first 構成への移行（Phase 1）

日付: 2026-12-08

## 実装

- `native/` に CMake、SDK defaults、LovyanGFX submodule、ネイティブ検査を移動した。C/C++ 実装は `native/src/`、公開ヘッダーと操作契約は `native/include/` に配置した。
- `mix.exs`、`lib/`、Elixir テスト、サンプルの Mix プロジェクトをルート基準のまま維持した。
- CMake のソース・インクルード・設定テンプレート・フォント参照と、`justfile`、CI、REUSE の対象を更新した。ライセンスの個別指定を移動先に合わせ、LovyanGFX に親プロジェクトのライセンス指定を適用しない。
- 構築補助スクリプトの標準指定を `--component ./native` にし、この checkout の登録名を `atomlgfx` に固定した。旧ルート指定は互換用に受け付ける。旧ルートへの同一 checkout のリンクだけを移行し、別 checkout、実ディレクトリ、解決不能なリンク、重複リンクを上書きしない。
- 既存文書のパス、移行手順、変更履歴を更新した。API とネイティブの操作契約は変更していない。
- CI にコンポーネントリンクの回帰検査と、ESP-IDF API を代替した CMake configure 検査を追加した。

## 検証結果

| 検査 | 結果 |
| --- | --- |
| LovyanGFX ソース選択（旧 I2C・タッチ有効） | CMake configure 成功 |
| LovyanGFX ソース選択（新 I2C・タッチ無効・SCT 無効） | CMake configure 成功 |
| 実コンポーネント CMakeLists のソース・インクルード・設定ヘッダー・フォントの検査 | ESP-IDF API を代替した configure 成功（コンパイルなし） |
| コンポーネントリンク回帰検査 | シェル構文検査のみ成功。Elixir 未導入のため実行は未確認 |
| Mix テスト、生成物の同期検査、Hex パッケージ、HexDocs、REUSE lint | 実行環境に必要なツールがなく未確認 |
| AtomVM / ESP-IDF の実ビルドと ESP32 実機 | 未確認 |

元のスナップショットには Git メタデータがないため、移動用パッチの gitlink は文書に記載されていた LovyanGFX 1.3.0 の固定コミット `dd228d15a03900ce658fd62e120dc7cc489915dd` を使用した。実リポジトリの gitlink と一致することを適用前に確認する。

## パッチ適用後の確認

上の表は移動パッチの作成時点の結果です。実リポジトリでは LovyanGFX の gitlink がモード `160000`、固定コミットが `dd228d15a03900ce658fd62e120dc7cc489915dd` であることを確認しました。コンポーネントリンク回帰検査と `just check` が成功し、ExUnit は 110 件で失敗 0 件でした。HexDocs と Hex パッケージも生成できました。

## 次の作業

- 既存の AtomVM checkout では [移行手順](../firmware-build.md#既存の-atomvm-checkout-の移行) に従って再構築し、既存 `nif` サンプルを実機で確認する。
- 文書、最小サンプル、実機検証の進捗は [ロードマップ](../roadmap.md) を参照する。
