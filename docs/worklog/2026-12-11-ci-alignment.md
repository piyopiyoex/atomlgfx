# CI 基盤の整備

## 変更

- 共通ジョブ構成、読み取り権限、concurrency、タイムアウト、action revision の固定、Dependabot を導入。
- just と CI の検査を共通化。最低サポート版と新しい BEAM のホストテスト、両例示アプリの AVM 生成を追加。
- ルートの開発用 lockfile を追加（同じ ExDoc 制約を持つ既存の依存固定版を転用）。
- CI と実機の検証範囲を明記。

## 確認状況

初回 CI（[48867677509](https://github.com/piyopiyoex/atomlgfx/actions/runs/48867677509)）は 8 ジョブ中 7 ジョブ成功。Elixir 1.17 / OTP 27、1.19.5 / OTP 28、lockfile、REUSE、パッケージ、AVM 生成、CMake 構成を確認した。Elixir 1.20 / OTP 29 はコンパイル時の警告 6 件で失敗した。

- binary decoder の外部変数によるサイズ指定 4 箇所に pin operator を追加。
- open option の形状検査は既存の外側の関数節で行い、到達しない内部関数節を削除。
- 空リストを先行する関数節で処理しているため、render の重複比較を削除。

警告の抑止や API 仕様の変更は行わない。

2026-12-12 の確認では、修正後の CI（[48869691241](https://github.com/piyopiyoex/atomlgfx/actions/runs/48869691241)）が 8 / 8 ジョブ成功。非推奨 API 削除後の main を取り込み、両方の作業記録を保持した。同期後の CI は別途確認する。

ブランチ情報では従来の保護設定は無効。有効な [main ruleset](https://github.com/piyopiyoex/atomlgfx/rules/27867214) は削除と非 fast-forward の禁止のみで、必須ステータスチェックは定義されていない。ジョブ名変更に伴う設定変更は不要と判断した（従来の branch protection 詳細 API は権限不足）。

分割した CI ジョブでは各品質検査の成功を確認した。開発者環境での `just setup` / `just check` の連続実行、実 firmware 構築、実機は未確認。

## 今後

EIM / ESP-IDF の CI 導入と ESP32-S3 firmware の構築を検証する。共通 API の比較は別作業とする。
