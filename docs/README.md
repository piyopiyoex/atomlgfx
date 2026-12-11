# 文書案内

初めて使う場合は、次の順に進めてください。

1. [Getting Started](getting-started.md): ツールと配線を準備し、ファームウェアとサンプルを書き込む
2. [Hello World](../examples/hello_world/README.md): 最小サンプルで LCD に文字を表示する
3. [Elixir パッケージ](elixir-package.md): 自分のアプリから文字や図形を描く
4. [対応環境](compatibility.md): 使用する基板と確認済みの機能を調べる

## 共通 API

- [共通 API ガイド](common-api-guide.md): facade、render、色、スプライト、フォント、画像転送を順に学ぶ
- [共通 API 仕様](api-compatibility.md): 全命令・入力範囲・エラー契約の参照
- [移行ガイド](migration-guide.md): 既存 AtomLGFX API からの変更点
- [整合化ロードマップ](api-alignment-roadmap.md): 検証済み範囲と後続課題

## 必要に応じて読む

| 目的 | 文書 |
| --- | --- |
| サンプルを切り替える | [例示アプリ](../examples/elixir/README.md) |
| カスタムファームウェアの構築処理を知る | [ファームウェアの構築](firmware-build.md) |
| パネル・GPIO・PSRAM の設定を変える | [ESP-IDF 部品](esp-idf-component.md) |
| Core2 / CoreS3 を使う | [M5Stack 基板](boards/m5stack.md) |
| 構築や画面表示の問題を調べる | [トラブルシューティング](troubleshooting.md) |

## 開発・保守

- [構成](architecture.md): NIF と装置層の責務、ハンドルとメモリーの扱い
- [操作契約](protocol.md) / [操作参照](protocol-reference.md): ネイティブ境界の形式と検証規則
- [検証手順](testing.md) / [実機の確認結果](validation.md): 変更後の検査と確認済みの範囲
- [ADR](adr/README.md): 共通 API とリポジトリ構成の設計判断
- [ADR 0001: リポジトリ構成](adr/0001-elixir-first-repository-structure.md): 配置と責務の設計判断
- [作業記録](worklog/README.md): 実装・検証の経緯と未確認事項
- [ロードマップ](roadmap.md): 開発環境と文書構成の改善計画
- [リリース手順](../RELEASE.md): Hex と対応する Git タグの公開
