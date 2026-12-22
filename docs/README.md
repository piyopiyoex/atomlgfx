# 文書案内

初めて使う場合は、次の順に進めてください。

1. [Quickstart](quickstart.md): `just` を使い、CoreS3 で Hello World! を表示する。
2. [Getting Started](getting-started.md): ツールと配線を準備し、基板を切り替える。
3. [API ガイド](api-guide.md): 初期化、描画命令、色、文字、スプライトを学ぶ。
4. [Elixir パッケージ](elixir-package.md): 自分のアプリへ組み込み、タッチや画像などを使う。
5. [対応環境](compatibility.md): 使用する基板と確認済みの機能を調べる。

## 利用ガイド

- [API ガイド](api-guide.md): `init`、`render`、`display`、`close` と描画命令。
- [日本語フォント](font-coverage.md): 収録文字と保証範囲。
- [表示確認デモ](visual-extended.md): 回転、色深度、座標変換、透過キー。
- [Elixir パッケージ](elixir-package.md): スプライト、タッチ、画像、共有 SPI バス。

## ハードウェアと構築

| 目的 | 文書 |
| --- | --- |
| カスタムファームウェアの構築処理を知る | [ファームウェアの構築](firmware-build.md) |
| パネル・GPIO・PSRAM の設定を変える | [ESP-IDF 部品](esp-idf-component.md) |
| ESP32-S3 のファームウェア容量を確認する | [ファームウェアサイズ](firmware-size.md) |
| Core2 / CoreS3 を使う | [M5Stack 基板](boards/m5stack.md) |
| 構築や画面表示の問題を調べる | [トラブルシューティング](troubleshooting.md) |

## 開発・保守

- [構成](architecture.md): NIF と装置層の責務、ハンドルとメモリーの扱い。
- [操作契約](protocol.md) / [操作参照](protocol-reference.md): ネイティブ境界の形式と検証規則。
- [検証手順](testing.md) / [実機の確認結果](validation.md): 変更後の検査と確認済みの範囲。
- [ADR](adr/README.md): API とリポジトリ構成の設計判断。
- [作業記録](worklog/README.md): 実装・検証の経緯と未確認事項。
- [ロードマップ](roadmap.md): 開発環境と文書構成の改善計画。
- [リリース手順](../RELEASE.md): Hex と対応する Git タグの公開。
- [CI と品質検査](ci.md): 開発コマンドと自動検証の範囲。
