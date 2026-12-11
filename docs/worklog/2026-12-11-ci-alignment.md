# CI 基盤の整備

## 変更

- 共通ジョブ構成、読み取り権限、concurrency、タイムアウト、action revision の固定、Dependabot を導入。
- just と CI の検査を共通化。最低サポート版と新しい BEAM のホストテスト、両例示アプリの AVM 生成を追加。
- ルートの開発用 lockfile を追加（同じ ExDoc 制約を持つ既存の依存固定版を転用）。
- CI と実機の検証範囲を明記。

## 確認状況

実装時点では CI 結果、lockfile の解決結果、実 firmware 構築、実機は未確認。必須チェック設定も別途確認する。

## 今後

EIM / ESP-IDF の CI 導入と ESP32-S3 firmware の構築を検証する。共通 API の比較は別作業とする。
