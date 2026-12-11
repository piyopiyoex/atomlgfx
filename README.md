# atomlgfx

ESP32 上の AtomVM から [LovyanGFX](https://github.com/lovyan03/LovyanGFX) を使う Elixir ライブラリです。
文字・図形・画像の描画、スプライト、パレット、タッチ入力、描画バッチに対応します。

![AtomLGFX を使った LCD デモ](https://github.com/user-attachments/assets/f2e5db7d-2a52-4fb7-b34b-e3689d4b3f2a)

## はじめる

**[Getting Started: ファームウェアの構築から画面表示まで](docs/getting-started.md)**

必要なのは、次の2つです。Elixir の依存を追加するだけでは NIF は入りません。

```mermaid
flowchart LR
  App[Elixir アプリ + AtomLGFX API] -->|NIF 呼び出し| VM[AtomVM + AtomLGFX NIF]
  VM --> LGFX[LovyanGFX] --> LCD[LCD / タッチ]
```

AtomVM と NIF は ESP32 上のファームウェアに入り、アプリは別の AVM として書き込みます。

| 書き込むもの                   | このリポジトリのコード                                | 役割             |
| ------------------------------ | ----------------------------------------------------- | ---------------- |
| カスタム AtomVM ファームウェア | `native/`（CMake・NIF・LovyanGFX） | LCD を動かす NIF |
| Elixir アプリ（`.avm`）        | `lib/`、自分のアプリまたは `examples/elixir/`         | 描画する内容     |

動作確認済みの入口は **ESP32-S3 + ILI9488、横向き480x320** です。
配線、必要なツール、初回の書き込みは Getting Started にまとめています。

## リポジトリ構成

ルートは Hex で公開する通常の Mix プロジェクトです。ESP-IDF コンポーネントは `native/` に集約し、AtomVM 本体は別の checkout で構築します。

| ディレクトリ | 役割 |
| --- | --- |
| `lib/`、`test/` | Elixir API とホストで実行する ExUnit テスト |
| `native/` | ESP-IDF コンポーネント（CMake、C/C++、SDK 設定、LovyanGFX、ネイティブ検査） |
| `examples/elixir/` | AtomVM 上で実行するサンプルアプリ |
| `tools/` | 構築・操作契約の生成・リリースの補助 |
| `docs/` | 利用・開発手順 |

## インストール

アプリケーションの `mix.exs` に次の依存関係を追加します。

```elixir
{:atomlgfx, "~> 0.2.0"}
```

Hex は Elixir API を配布します。カスタムファームウェアは、対応する
[Git タグ `v0.2.0`](https://github.com/piyopiyoex/atomlgfx/tree/v0.2.0) から構築してください。

## API を選ぶ

現在公開中の Hex `0.2.0` と、未リリースの共通 API を区別してください。

| API | 用途・状態 |
| --- | --- |
| `AtomLGFX.LGFX` | 公開中の `0.2.0` で使える従来の直接描画 API。既存アプリとの互換性のため維持します。 |
| `AtomLGFX` のハンドル付き API | スプライト、タッチ、JPEG、パレット、事前符号化 batch などの既存・環境固有機能。 |
| トップレベル `AtomLGFX.init/render/close` | LovyanGFX Elixir と描画コードを共有する新しい共通 facade。現在は PR #25 の未リリース変更です。 |

公開版 `0.2.0` の動作を試す場合は、従来の API と対応する `v0.2.0` firmware を使用してください。共通 API を試す場合は、このブランチの Elixir コードと同じリビジョンから構築した firmware が必要です。

共通 API の最初の描画例:

~~~elixir
alias AtomLGFX, as: LGFX

:ok = LGFX.init(opts) # opts は基板・パネルに合わせる
:ok = LGFX.render([
  {:fill_screen, :black},
  {:set_font, :ascii},
  {:set_text_color, :white},
  {:draw_string, "Hello AtomLGFX", 16, 16}
])
:ok = LGFX.close()
~~~

新 API の概念と描画命令は [共通 API ガイド](docs/common-api-guide.md)、既存 API からの変更点は [移行ガイド](docs/migration-guide.md) を参照してください。

## 文書

- [Getting Started](docs/getting-started.md): ツール、配線、構築、書き込み、成功ログ
- [Elixir パッケージ](docs/elixir-package.md): 自分のアプリへの組み込みと既存 API の使い分け
- [共通 API ガイド](docs/common-api-guide.md): 未リリースの共通 facade を使った最初の描画
- [構成](https://github.com/piyopiyoex/atomlgfx/blob/v0.2.0/docs/architecture.md): 実行時の各層とビルドの関係
- [ファームウェアの構築](docs/firmware-build.md): AtomVM とネイティブコンポーネントの構築工程
- [ESP-IDF 部品](docs/esp-idf-component.md): ファームウェアの設定と再構築
- [互換性表](docs/compatibility.md): 動作環境と実機で確認済みの構成
- [文書案内](https://github.com/piyopiyoex/atomlgfx/blob/v0.2.0/docs/README.md): 基板別設定、内部仕様、検証記録
- [変更履歴](CHANGELOG.md)
- [リリース手順](https://github.com/piyopiyoex/atomlgfx/blob/v0.2.0/RELEASE.md): 公開担当者向けの手順

## 共通 API（未リリース）

トップレベル facade の `AtomLGFX.init/1`、`render/2`、`close/0` を使う新しい共通 API は、統合 PR #25 に含まれる未リリース変更です。基本の考え方と描画例は [共通 API ガイド](docs/common-api-guide.md)、全命令と契約は [共通 API 仕様](docs/api-compatibility.md)、既存コードからの変更点は [移行ガイド](docs/migration-guide.md) を参照してください。

新 API を試すときは、Elixir アプリと同じリビジョンから構築した AtomVM firmware を使用してください。公開中の Hex `0.2.0` は従来 API 用です。
