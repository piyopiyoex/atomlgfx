# Hello World

M5Stack CoreS3 の内蔵 LCD に白い文字を表示する最小サンプルです。アプリは CoreS3 の `board_preset`、ILI9342C、GPIO、タッチ設定を指定します。piyopiyo-pcb の ILI9488 に切り替える場合は `SAMPLE_APP_BOARD=piyopiyo-pcb` を付けて再構築します。
[Getting Started](../../docs/getting-started.md) に従い、この checkout から構築したカスタム AtomVM を先に書き込みます。

`examples/hello_world/` で実行します。

```bash
mix deps.get
mix atomvm.esp32.flash --port /dev/ttyACM0
```

最後のコマンドがアプリを `.avm` にして、このガイドの AtomVM 構成のアプリ領域（`0x250000`）に書き込みます。ポートは実機に合わせて変更してください。

`ATOMLGFX_PORT=/dev/ttyACM0 just monitor` でログを開き、基板をリセットします。
`hello_world: draw complete` が出て、黒い背景に白い「Hello World!」が表示されれば成功です。
文字を変更した場合は、モニターを終了してから、アプリの書き込みだけをやり直します。

次は [既存デモ](../elixir/README.md) でスプライトや画像、タッチ入力を試せます。
