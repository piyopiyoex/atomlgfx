# atomlgfx

[![REUSE status](https://api.reuse.software/badge/github.com/piyopiyoex/atomlgfx)](https://api.reuse.software/info/github.com/piyopiyoex/atomlgfx)

ESP32 上の AtomVM から [LovyanGFX](https://github.com/lovyan03/LovyanGFX) を使って LCD に描画する Elixir ライブラリです。文字・図形・画像・スプライト・タッチ入力を扱えます。

![AtomLGFX を使った LCD デモ](https://github.com/user-attachments/assets/f2e5db7d-2a52-4fb7-b34b-e3689d4b3f2a)

## はじめる

最短手順は [Quickstart](docs/quickstart.md) を参照してください。ツールの導入や基板の切り替えは [Getting Started](docs/getting-started.md) にまとめています。

AtomVM と NIF は ESP32 のファームウェアに入り、Elixir アプリは `.avm` として別に書き込みます。Hex パッケージを追加するだけでは NIF は入りません。

```mermaid
flowchart LR
  App[Elixir アプリ + AtomLGFX API] -->|NIF 呼び出し| VM[AtomVM + AtomLGFX NIF]
  VM --> LGFX[LovyanGFX] --> LCD[LCD / タッチ]
```

Quickstart の基準機は **M5Stack CoreS3** です。`SAMPLE_APP_BOARD=piyopiyo-pcb` で piyopiyo-pcb + ILI9488 に切り替えられます。確認済みの基板と機能は [対応環境](docs/compatibility.md) を参照してください。

## インストール

アプリケーションの `mix.exs` に依存関係を追加します。

```elixir
defp deps do
  [
    {:atomlgfx, "~> 0.3.0"},
    {:exatomvm, github: "atomvm/ExAtomVM"}
  ]
end
```

Hex は Elixir API を配布します。カスタム AtomVM ファームウェアには NIF と LovyanGFX が必要です。ファームウェアは、パッケージと同じ Git タグ [`v0.3.0`](https://github.com/piyopiyoex/atomlgfx/tree/v0.3.0) から構築してください。

## 最初の描画

ファームウェアの既定設定を使う場合は、次のように初期化して描画します。

```elixir
:ok = AtomLGFX.init()

:ok = AtomLGFX.render([
  {:fill_screen, :black},
  {:set_font, :ascii},
  {:set_text_size, 2},
  {:set_text_color, :white},
  {:set_text_datum, :top_left},
  {:draw_string, "Hello AtomLGFX", 16, 16},
  {:fill_rect, 16, 64, 120, 48, :red}
])

:ok = AtomLGFX.close()
```

パネルや GPIO などの設定を指定する場合は `AtomLGFX.init/1` を使います。描画命令、色、文字、スプライトについては [API ガイド](docs/api-guide.md) を参照してください。

## 主な機能

- `init`、`render`、`display`、`close` による画面の初期化・描画・終了
- 線、矩形、円、楕円、弧、ベジェ曲線、三角形の描画
- ASCII / 日本語フォントと文字基準位置の指定
- スプライト、パレット、透過キー、回転・拡大縮小
- RGB565 画像転送と画像デコード
- タッチ入力、共有 SPI バスの再初期化
- 繰り返し描画向けのバッチ処理

## ドキュメント

- [Quickstart](docs/quickstart.md) — `just` を使って CoreS3 で Hello World! を表示
- [Getting Started](docs/getting-started.md) — ツール、配線、ファームウェア構築、書き込み
- [API ガイド](docs/api-guide.md) — 初期化から基本描画・スプライトまで
- [Elixir パッケージ](docs/elixir-package.md) — 自分のアプリへの組み込みと応用例
- [対応環境](docs/compatibility.md) — 基板、LCD、確認済み機能
- [日本語フォント](docs/font-coverage.md) — 収録文字と保証範囲
- [表示確認デモ](docs/visual-extended.md) — 回転、色深度、変形の確認
- [ファームウェアの構築](docs/firmware-build.md) — AtomVM と NIF のビルド工程
- [ESP-IDF 部品](docs/esp-idf-component.md) — パネル、GPIO、PSRAM などの設定
- [トラブルシューティング](docs/troubleshooting.md)
- [変更履歴](CHANGELOG.md)

## ライセンス

- First-party source code: Apache-2.0.
- Documentation and project-created visual material: CC-BY-4.0.
- Trivial configuration: CC0-1.0.
- Third-party components retain their original licenses and notices. See `LICENSES/`, `NOTICE`, and `REUSE.toml`.
