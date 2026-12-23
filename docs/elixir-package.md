# Elixir パッケージを使う

Hex パッケージ `atomlgfx` は Elixir API を配布します。LCD を動かす NIF と LovyanGFX はカスタム AtomVM firmware に組み込む必要があります。PC の通常の BEAM でコンパイルしても、LCD 用 NIF は入りません。

## 自分のアプリを作る

```sh
mix new my_lcd
cd my_lcd
```

`mix.exs` に AtomVM の開始モジュールと書き込み先、依存関係を追加します。[Hex](https://hex.pm/packages/atomlgfx) で使用するバージョンを確認し、`X.Y.Z` を実際のバージョンに置き換えてください。

```elixir
def project do
  [
    app: :my_lcd,
    version: "0.1.0",
    elixir: "~> 1.17",
    deps: deps(),
    atomvm: [start: MyLcd, flash_offset: 0x250000]
  ]
end

def application, do: [extra_applications: []]

defp deps do
  [
    {:atomlgfx, "~> X.Y.Z"},
    {:exatomvm, github: "atomvm/ExAtomVM"}
  ]
end
```

`mix deps.get` で解決された AtomLGFX のバージョンを `mix.lock` で確認し、対応する [Git タグ](https://github.com/piyopiyoex/atomlgfx/tags) から firmware を構築します。開発中に Git 依存を使用する場合は、両方を同じフルコミット SHA に固定します。

`0x250000` はこのガイドの AtomVM パーティション構成でのアプリ領域です。使用する firmware のパーティション設定に合わせてください。

## 最初のアプリ

`lib/my_lcd.ex` を次のようにします。ファームウェアの既定パネル設定を使用する例です。

```elixir
defmodule MyLcd do
  def start do
    :ok = AtomLGFX.init()
    :ok = AtomLGFX.set_rotation(1)

    :ok = AtomLGFX.render([
      {:fill_screen, :black},
      {:set_font, :ascii},
      {:set_text_size, 2},
      {:set_text_color, :white},
      {:draw_string, "Hello AtomLGFX", 16, 16}
    ])

    :ok = AtomLGFX.close()
  end
end
```

```sh
mix deps.get
mix atomvm.packbeam
ls -l my_lcd.avm
mix atomvm.esp32.flash --port /dev/ttyACM0
```

`AtomLGFX.init/1` に設定を渡すと、パネル種別や寸法などを実行時に指定できます。構築時に決まる GPIO や firmware 機能を変える場合は、firmware の再構築も必要です。

## 描画をまとめる

`AtomLGFX.render/1,2` は命令リストを順番に実行します。`display: false` を指定すると最後の自動反映を抑止し、`AtomLGFX.display/0` で反映できます。

```elixir
:ok = AtomLGFX.render([{:fill_screen, :black}], display: false)
:ok = AtomLGFX.render([{:fill_rect, 10, 10, 100, 40, :red}], display: false)
:ok = AtomLGFX.display()
```

## スプライト・タッチなどを使う

スプライトやタッチなど、デバイス設定を明示して扱う場合は `open/1` でハンドルを作成します。

```elixir
{:ok, handle} = AtomLGFX.open(panel_driver: :ili9488, width: 320, height: 480)
:ok = AtomLGFX.init(handle)
:ok = AtomLGFX.create_sprite(handle, 120, 72, 16, 1)

:ok = AtomLGFX.render_sprite(handle, 1, [
  {:clear, :navy},
  {:draw_string, "sprite", 8, 8}
])

:ok = AtomLGFX.render_lcd(handle, [
  {:fill_screen, :black},
  {:push_sprite, 1, 24, 32},
  :display
])

:ok = AtomLGFX.close(handle)
```

ハンドルは `open/1` で指定した設定と実行時キャッシュを識別します。作成したプロセスから使用してください。ネイティブの LCD は単一実体です。

`AtomLGFX.get_touch/1` でタッチ位置を取得できます。JPEG、パレット、画像転送などの関数は `AtomLGFX` モジュールの HexDocs を参照してください。

## 共有 SPI バスを使う

共有機器を使った後に LCD 側の SPI 設定を適用し直す場合は `AtomLGFX.reinit_bus(handle)` を呼びます。外部機器の DMA やキュー済み転送を完了し、CS を解除し、割り込みやバックグラウンドタスクによる次の転送を止めてから実行してください。

ネイティブアニメーションを使用している場合は、停止完了を待ってからバスを再初期化します。共有 SPI ホスト、CS、ロックの設定は各ドライバーでそろえてください。

## 次に読む

- [API ガイド](api-guide.md): 描画命令、色、文字、スプライト。
- [ESP-IDF 部品](esp-idf-component.md): firmware の構築時設定と再構築。
- [Getting Started](getting-started.md): 実機への書き込み手順。
- [対応環境](compatibility.md): 確認済みの基板と機能。