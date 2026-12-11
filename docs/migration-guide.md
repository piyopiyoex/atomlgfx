# 共通 API への移行ガイド（AtomLGFX）

対象: 共通 API 整合化の未リリース変更（[PR #25](https://github.com/piyopiyoex/atomlgfx/pull/25)）。既存の v0.2.0 に新 API がすべて含まれるという意味ではありません。共通仕様は [api-compatibility.md](https://github.com/piyopiyoex/atomlgfx/blob/main/docs/api-compatibility.md)、検証状況は [ロードマップ](https://github.com/piyopiyoex/atomlgfx/blob/main/docs/api-alignment-roadmap.md) を参照してください。

共通 API を初めて使う場合は、先に [共通 API ガイド](common-api-guide.md) を読んでください。この文書は既存コードを新しい facade へ移行するときの差分を説明します。

## AtomLGFX 固有の移行

最初に対応する AtomVM + NIF ファームウェアと Elixir アプリ（AVM）を同じ版から構築してください。既存の内部 opcode 0xF0〜0xF2 は維持し、0xF3〜0xF6 と共通 NIF 入口を追加しています。古い firmware に新しい AVM だけを書き込まないでください。

| 従来の API | 新規の共通描画 |
| --- | --- |
| `AtomLGFX.LGFX.init(opts)` | `AtomLGFX.init(opts)` |
| `AtomLGFX.open(opts)` → `init(handle)` | ハンドル不要の `init(opts)` |
| `AtomLGFX.LGFX.batch(commands, opts)`、`render_lcd(handle, commands, opts)` | `AtomLGFX.render(commands, display: false)`（旧既定値を維持） |
| `render_sprite(handle, id, commands)` | `render([{:target, id} \| commands], display: false)` |
| `create_sprite(handle, w, h, id)` | `{:create_sprite, id, w, h}` |
| `create_sprite(handle, w, h, depth, id)` | `{:create_sprite, id, w, h, depth}` |
| `delete_sprite(handle, id)` | `{:delete_sprite, id}` |
| `set_text_font_preset` | `{:set_font, :ascii}` / `{:set_font, :jp}` |
| `width(handle, 0)` / `height(handle, 0)` | `width()` / `height()`（成功時は整数） |
| `close(handle)` / `AtomLGFX.LGFX.close()` | `AtomLGFX.close()` |

旧 batch の自動反映既定値は false です。描画タイミングを変えない場合は `display: false` を明示します。旧 `validate:`、`target:` オプションを共通 render にそのまま渡さないでください。画面対象は従来の `:lcd` / 0 ではなく `:screen` を使います。

旧ハンドル付き API・`AtomLGFX.LGFX` は移行用として残します。共有 arity に一律の非推奨警告を付けていません。タッチ、JPEG、パレット、stride 付き `push_image_rgb565`、事前符号化 batch など固有機能を無理に共通化する必要はありません。旧 `AtomLGFX.LGFX.encode_batch/2` / `submit_batch/1` の高速経路と共通 facade の契約は別です。

### 既存のバッチとフォント

旧 datum の誤マッピングで作成したバイナリーは元の命令列から再生成します。古い数値が有効な上流 enum 値と重なる場合、自動判別できません。旧 `set_text_font_preset` は文字倍率を 1 に戻しますが、新 `set_font` は維持します。以前の見た目に依存する場合は倍率 1 を明示します。

#### 旧バイナリーバッチの再生成例

旧版では名前付き `:middle_center` が 4 に符号化されていました。上流の正しい値は 5 であり、4 は `:middle_left` です。旧版で意図的に数値 4 を指定した場合と、誤った名前付き変換に由来する場合をバイナリーだけでは区別できません。保存済みのバッチの数値を一律に書き換えず、元の名前付き命令から再生成します。

```elixir
alias AtomLGFX.BinaryBatch

# 旧版が生成した datum 命令を再現（旧バッチの検査例）。
old = BinaryBatch.batch([BinaryBatch.set_text_datum(4)])
{:ok, [%{op: :set_text_datum, datum: 4}]} = BinaryBatch.decode(old)

# 元の命令列を使い、対応する新版で再生成する。
commands = [{:set_text_datum, :middle_center}]
{:ok, regenerated} = AtomLGFX.LGFX.encode_batch(commands, display: false)
{:ok, [%{op: :set_text_datum, datum: 5}]} = BinaryBatch.decode(regenerated)
```

この例では書き込み・描画を行いません。事前符号化済みバッチを引き続き利用する場合は、保存済みの素材を再生成した後、対応する firmware と AVM の組み合わせで既存の submit_batch 経路を利用します。元の命令列がない場合は、意図した datum を確認して命令列を復元してください。新規コードでは共通 facade の `render/2` に名前付き命令を渡します。

日本語フォントは `LGFX_PORT_ENABLE_JP_FONTS` に依存し、未搭載時は `{:error, {:unsupported_font, :jp}}` が共通契約です。搭載時も Nerves の Gothic フォントと同じ文字集合ではありません。


### 旧 API の扱い

- 新規の共通描画は `AtomLGFX.init/1`、`render/2`、`close/0` を推奨する。旧 `AtomLGFX.LGFX`、ハンドル付き描画、`render_lcd` / `render_sprite` は移行用としてドキュメント上で非推奨とする。既存のオプション・単一ターゲット制限・共有 arity を保つため一律のコンパイル警告は追加しない。
- `AtomLGFX.LGFX.encode_batch/2` / `submit_batch/1`、`BinaryBatch` と `push_rotate_zoom_list_to/4` は事前符号化・高速描画用の固有 API として維持する。`render/2` への機械的な置換を要求しない。
- 高速リストは PRZL version 1、角度は 0..35999 centidegrees、倍率は 1..65535 の 1/1024 固定小数点値。透過色は RGB565 整数または `{:rgb565, value}`、パレット使用時は `{:index, value}`。名前付き色は `Color.normalize/1` で変換して渡す。透過なしと黒の透過キーは異なる。

## 共通 API の使い方

新規の基本描画はトップレベルの facade を利用します。機器固有の初期化設定とライブラリの alias を分離すれば、描画命令列を共用できます。画面は一つの描画責任者が管理し、デモや別プロセスとの同時描画を避けてください。

```elixir
# AtomVM: alias AtomLGFX, as: LGFX
# Nerves: alias LovyanGFX, as: LGFX
# opts は使用する機器に合わせて用意する。
:ok = LGFX.init(opts)
:ok = LGFX.render([
  {:fill_screen, :black},
  {:set_font, :ascii},
  {:set_text_size, 2},
  {:set_text_color, :white},
  {:set_text_datum, :middle_center},
  {:draw_string, "Hello LovyanGFX", div(LGFX.width(), 2), div(LGFX.height(), 2)}
])
```

表示が不要になったときに `LGFX.close()` で画面・スプライトを解放します。すぐに close した場合の物理画面の状態は機器依存です。

| 操作 | 共通 API |
| --- | --- |
| 初期化・終了 | `init/0,1`、`close/0` |
| 描画・反映 | `render/1,2`、`display/0` |
| 情報取得 | `width/0`、`height/0`、`rotation/0`（成功時は整数） |
| 画面の回転 | `set_rotation/1`（0..7） |

有効な初期化の繰り返しは `{:error, :already_initialized}`、未初期化の描画・寸法取得は `{:error, :not_initialized}`、終了済みの close は `:ok` が共通契約です。再設定する場合は描画を停止し、close の成功後に init します。残るエラー分類・実機差分はロードマップで管理します。

### 画面反映

共通 `render(commands)` は空でない命令列の最後に自動反映します。最後が `:display` なら重複反映しません。反映だけを後にまとめる場合は次のようにします。

```elixir
:ok = LGFX.render([{:fill_screen, :black}], display: false)
:ok = LGFX.render([{:fill_rect, 10, 10, 40, 20, :red}], display: false)
:ok = LGFX.display()
```

`display: false` でも命令列内の `:display` は実行します。直接描画方式では反映を抑止しても画素は物理画面に現れることがあります。トランザクションやアトミックな更新ではありません。途中エラー時は後続命令・自動反映を停止しますが、実行済みの命令は取り消しません。

## 色・文字基準位置

色は snake_case の atom または明示形式を使用します。裸の整数は RGB565 です。例えば `:red`、`0xF800`、`{:rgb, 255, 0, 0}`、`{:rgb888, 0xFF0000}` は赤です。24-bit の整数をそのまま渡さず、RGB888 と明示してください。`Color.normalize/1` の成功は `{:ok, rgb565}`、共通の色エラーは `{:error, {:invalid_color, input}}` です。

名前付き色は上流 LovyanGFX の値に合わせました。旧 UI の色を保ちたいときは以下の旧 RGB565 値を明示してください。

| 色 | 旧値 | 新値 |
| --- | --- | --- |
| `:light_grey` / `:light_gray` | `0xC618` | `0xD69A` |
| `:orange` | `0xFD20` | `0xFDA0` |
| `:green_yellow` | `0xAFE5` | `0xB7E0` |

文字基準位置は `:top_left`、`:middle_center`、`:bottom_right`、`:baseline_left` のような正式名を使います。`centre` の別名は `center` に正規化します。共通 API では旧短縮名や数値に頼らないでください。

| 位置 | left | center | right |
| --- | --- | --- | --- |
| top | 0 | 1 | 2 |
| middle | 4 | 5 | 6 |
| bottom | 8 | 9 | 10 |
| baseline | 16 | 17 | 18 |

表の数値は上流 enum の参考値であり、共通 API の入力形式ではありません。`TextDatum.normalize/1` は正式 atom を返し、不正値は `{:error, {:invalid_text_datum, input}}` です。

## スプライトの生成・合成・解放

主画面は `:screen`、共通スプライト ID は整数 1..254 です。生成・削除は render 命令として実行できます。既定深度は RGB565 (16 bit)、幅・高さは 1..32767。深度 1、2、4、8、16、24 を明示できますが、実際の確保可能サイズ・枚数はメモリと機器に依存します。通常は 16 を推奨します。

```elixir
# ID 1、2 が未使用の専用描画環境で実行する。
:ok = LGFX.render([
  {:create_sprite, 1, 32, 24},
  {:target, 1},
  {:fill_screen, :red},
  {:fill_circle, 16, 12, 8, :green},
  {:set_pivot, 16, 12},
  {:create_sprite, 2, 48, 32, 16},
  {:target, 2},
  {:fill_screen, :blue},
  {:push_sprite, 1, 8, 4, :red},
  {:target, :screen},
  {:push_sprite, 2, 10, 20},
  {:push_rotate_zoom, 1, 100, 60, 90, 1.5, 1.5},
  {:delete_sprite, 1},
  {:delete_sprite, 2}
])
```

転送先は選択中のターゲットです。赤を透過キーとした例では、青背景に緑の円だけが残ります。色キー透過はアルファブレンドとは異なります。`push_rotate_zoom` は等倍率・X/Y 別倍率・X/Y 別倍率と色キーの形式を共通化しています。

生成・削除ではターゲットは切り替わりません。毎回の render は主画面から始まり、ターゲット選択はその呼び出し内に閉じます。再度スプライトに描くなら `{:target, id}` を指定してください。自己転送、選択中の削除、重複生成、未存在 ID の参照はエラーです。途中失敗で残ったリソースは別の render で解放するか、表示の所有者が close して再初期化してください。

## フォントと倍率

`{:set_font, :ascii}` と `{:set_font, :jp}` を共通で使用します。フォント切替は文字倍率・色・datum・カーソルを維持する設計です。具体的な字形・メトリクス・対応文字集合は同一ではありません。`{:set_text_size, scale}` または `{:set_text_size, sx, sy}` は 1/1024..65535/1024 の範囲で、1/1024 単位に丸めます。範囲外・高精度の倍率に依存していたコードは見直してください。

## RGB565 画像転送

新しい共通命令は `{:push_rgb565, x, y, width, height, pixels}` です。選択中ターゲットへ、行優先・パディングなし・little-endian の RGB565 を転送します。座標は signed 16 bit、幅・高さは 1..32767、バイナリー長は `width * height * 2` bytes です。

```elixir
# Color は使用するライブラリに合わせて alias する。
# alias AtomLGFX.Color
# alias LovyanGFX.Color
pixels = Color.pixels_le([0xF800, 0x07E0])
# <<0x00, 0xF8, 0xE0, 0x07>>
:ok = LGFX.render([{:push_rgb565, 10, 10, 2, 1, pixels}])
```

画像入力と表示先のバイト順設定は独立しています。旧素材が big-endian の場合は各画素を正しい LE 形式に変換し、stride 付き素材は各行の余分なバイトを除去してください。画像全体のバイト列を逆順にしてはいけません。大きな画像は機器のバッチ・メモリ制約を確認し、必要なら行単位等に分割します。

## エラー処理

成功済みの描画はロールバックされません。状態変更は `:ok`、失敗は `{:error, reason}`、情報取得は成功時に値を返します。旧 API の理由や数値だけにパターンマッチしていた処理は見直します。例えば `{:sprite_not_found, id}`、`{:sprite_already_exists, id}`、`{:sprite_in_use, id}`、`{:invalid_sprite_transfer, id}`、`{:invalid_command, command}` などを扱い、未知の理由も記録します。未分類の native エラーは `{:native_error, reason}` で保持される場合があります。全エラー分類が確定したわけではありません。

## 移行時の確認

- 機器固有の設定と描画責任者を確認し、明示的に初期化する。
- 色、文字位置、フォント倍率、バイト順、sprite の転送先・ID・解放を見直す。
- 旧エラーへのパターンマッチ、自動反映と明示反映の使い分けを確認する。
- ホスト検査と実機での目視確認を分ける。共通サンプルは ASCII のみであり、日本語の最小保証文字集合や全デバイスの互換性を証明しない。

## サンプルで確認する

```sh
just check
just build-app common_drawing
```

対応する firmware を用意した専用 ESP32 に `just flash-app common_drawing` で書き込み、`just monitor` と物理画面で確認します。手順は [例示アプリ](https://github.com/piyopiyoex/atomlgfx/tree/main/examples/elixir) を参照してください。

2026-12-10 時点でホスト 131 tests, 0 failures。ESP-IDF v5.5.4 / AtomVM `e2cacc99` の firmware 構築、ESP32-S3 の共通描画、`common_contract`、`common_visual` の主要検証は成功しています。開発補助ファイルは `tools/` に移動しました。旧 `scripts/` を参照する手順・自動化を更新してください。全回転・フォント無効構成などの未検証項目はロードマップで管理します。
