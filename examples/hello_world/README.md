# Hello World

ファームウェアの既定配線で LCD に白い文字を表示する最小サンプルです。
[Getting Started](../../docs/getting-started.md) に従い、この checkout から構築したカスタム AtomVM を先に書き込みます。

`examples/hello_world/` で実行します。

```bash
mix deps.get
mix atomvm.packbeam
ls -l hello_world.avm
mix atomvm.esp32.flash --port /dev/ttyACM0
```

`packbeam` はアプリを構築するだけです。最後のコマンドは再度構築して、このガイドの AtomVM 構成のアプリ領域（`0x250000`）に書き込みます。
ポートは実機に合わせて変更してください。

`tio -b 115200 /dev/ttyACM0` でログを開き、基板をリセットします。
`hello_world: draw complete` が出て、黒い背景に白い「Hello World!」が表示されれば成功です。
文字を変更した場合は、モニターを終了してアプリの書き込みだけをやり直します。

次は [既存デモ](../elixir/README.md) でスプライトや画像、タッチ入力を試せます。
