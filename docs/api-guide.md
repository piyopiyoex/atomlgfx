# API ガイド

AtomLGFX は、描画命令を Elixir のリストで渡して LCD に表示します。基本の流れは、初期化、描画、終了の3段階です。

1. `AtomLGFX.init/0,1` で画面を初期化する。
2. `AtomLGFX.render/1,2` に描画命令を渡す。
3. 必要に応じて `AtomLGFX.display/0` で画面へ反映する。
4. `AtomLGFX.close/0` で画面とスプライトを解放する。

## 最初の描画

ファームウェアの既定パネル設定を使う場合:

```elixir
:ok = AtomLGFX.init()

:ok = AtomLGFX.render([
  {:fill_screen, :black},
  {:set_font, :ascii},
  {:set_text_size, 2},
  {:set_text_color, :white},
  {:set_text_datum, :top_left},
  {:draw_string, "Hello AtomLGFX", 16, 16},
  {:fill_rect, 16, 64, 120, 48, :red},
  {:draw_circle, 200, 88, 24, :green}
])

:ok = AtomLGFX.close()
```

パネルや GPIO などを実行時に指定する場合は `AtomLGFX.init/1` にオプションを渡します。利用できる設定は [Elixir パッケージ](elixir-package.md) と [ESP-IDF 部品](esp-idf-component.md) を参照してください。

## 旧 API からの移行

未リリースの開発版では、旧 `AtomLGFX.LGFX` モジュールを削除しました。初期化・回転・終了は `AtomLGFX.init/0,1`、`AtomLGFX.set_rotation/1`、`AtomLGFX.close/0` を使用し、個別の描画呼び出しは `AtomLGFX.render/1,2` の命令リストに置き換えてください。画面反映は既定で行われます。

ハンドル付きの低水準 API とバイナリーバッチは引き続き利用できます。内部 NIF を通常のアプリケーションから直接呼び出す必要はありません。詳細は [Elixir パッケージ](elixir-package.md) を参照してください。

## 描画命令をまとめる

`render/1` は命令をリストの順番に実行し、既定では最後に画面へ反映します。

```elixir
:ok = AtomLGFX.render([
  {:fill_screen, :black},
  {:draw_line, 10, 10, 200, 100, :white},
  {:draw_round_rect, 20, 120, 180, 80, 12, :orange},
  {:fill_triangle, 240, 120, 300, 200, 180, 200, :blue}
])
```

複数回の `render` をまとめてから反映する場合は、`display: false` を指定し、最後に `display/0` を呼びます。

```elixir
:ok = AtomLGFX.render([{:fill_screen, :black}], display: false)
:ok = AtomLGFX.render([{:fill_rect, 20, 20, 100, 60, :red}], display: false)
:ok = AtomLGFX.display()
```

`display: false` はトランザクションや画面更新の不可視化を保証しません。直接描画する経路では、命令の結果がすぐ見える場合があります。途中でエラーになっても、すでに実行した描画は巻き戻りません。

## 色を指定する

裸の整数は RGB565 として解釈されます。RGB888 の値は形式を明示してください。

```elixir
:ok = AtomLGFX.render([
  {:fill_screen, :black},
  {:fill_rect, 10, 10, 40, 30, :red},
  {:fill_rect, 60, 10, 40, 30, 0x07E0},
  {:fill_rect, 110, 10, 40, 30, {:rgb888, 0x0000FF}},
  {:fill_rect, 160, 10, 40, 30, {:rgb, 255, 255, 0}}
])
```

## 文字を描く

`set_font` でフォント、`set_text_size` で文字倍率、`set_text_color` で文字色、`set_text_datum` で基準位置を指定します。

```elixir
:ok = AtomLGFX.render([
  {:fill_screen, :black},
  {:set_font, :ascii},
  {:set_text_size, 2},
  {:set_text_color, :white},
  {:set_text_datum, :top_left},
  {:draw_string, "Hello", 16, 16},
  {:set_font, :jp},
  {:draw_string, "温度・湿度", 16, 64}
])
```

文字基準位置は top / middle / bottom / baseline と left / center / right の組み合わせを指定します。日本語フォントの収録文字は [日本語フォント](font-coverage.md) を参照してください。

## スプライトを使う

スプライトはメモリ上に作る小さな描画領域です。生成したスプライトを描画先に選び、図形を描いてから画面へ転送できます。

```elixir
:ok = AtomLGFX.render([
  {:create_sprite, 1, 64, 48},
  {:target, 1},
  {:fill_screen, :blue},
  {:fill_circle, 32, 24, 16, :yellow},
  {:target, :screen},
  {:push_sprite, 1, 20, 20},
  {:delete_sprite, 1}
])
```

スプライト ID は整数 `1..254` です。各 `render` は `:screen` から開始し、`target` の選択はその `render` の中で有効です。透過キーは指定した色を描かない方式で、アルファブレンドではありません。

## RGB565 画像を転送する

`push_rgb565` は little-endian RGB565 の画素データを転送します。画素は左から右、上から下の順に並べ、行間の padding は含めません。

```elixir
pixels = AtomLGFX.Color.pixels_le([0xF800, 0x07E0, 0x001F])
:ok = AtomLGFX.render([{:push_rgb565, 10, 10, 3, 1, pixels}])
```

## 画面の状態を取得・変更する

```elixir
AtomLGFX.width()
AtomLGFX.height()
AtomLGFX.rotation()
:ok = AtomLGFX.set_rotation(1)
```

回転番号は `0..7` です。

## エラーを扱う

成功した状態変更は `:ok`、情報取得は値、失敗は `{:error, reason}` を返します。エラー理由は文字列ではなく atom / tuple で判定してください。

よく使うエラー:

- `:not_initialized` — 初期化前に描画や情報取得を呼び出した。
- `:already_initialized` — すでに初期化されている。
- `:out_of_memory` — スプライトなどのメモリ確保に失敗した。
- `{:invalid_command, command}` — 描画命令または引数が不正。
- `{:sprite_not_found, id}` — 指定したスプライトが存在しない。
- `{:sprite_already_exists, id}` — 同じ ID のスプライトがすでに存在する。
- `{:unsupported_font, :jp}` — 日本語フォントを含まないファームウェアで日本語フォントを要求した。

その他の機能は [Elixir パッケージ](elixir-package.md) と各モジュールの HexDocs を参照してください。