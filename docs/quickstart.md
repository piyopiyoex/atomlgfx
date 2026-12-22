# Quickstart

M5Stack CoreS3 で **Hello World!** を表示し、Stack-chan 風の顔デモを試す最短手順です。ここでは `just` のレシピを使います。ツールの導入や詳しい説明は [Getting Started](getting-started.md) を参照してください。

## 1. ソースと依存関係

Git、Elixir / OTP、ESP-IDF v5.5.4（EIM）と AtomVM の構築要件を用意します。未設定の場合は [Getting Started の準備](getting-started.md#1-用意するもの) を先に進めてください。`just` が未導入なら[インストール手順](https://just.systems/man/en/installation.html)を参照してください。

```bash
git clone --recursive https://github.com/piyopiyoex/atomlgfx.git
cd atomlgfx
mix local.hex --force
mix local.rebar --force
eim install -i v5.5.4 -t esp32s3
eim select v5.5.4
export ATOMVM_DIR="$HOME/atomvm/AtomVM-atomlgfx"
just setup
```

同じターミナルで続けます。CoreS3 を USB 接続し、ポートを確認してください。Linux は `/dev/ttyACM0`、macOS は `/dev/cu.*` を使います。

## 2. CoreS3 firmware を書き込む

```bash
cat > /tmp/atomlgfx-cores3.defaults <<'EOF'
CONFIG_ESPTOOLPY_FLASHSIZE_16MB=y
EOF

ATOMLGFX_PORT=/dev/ttyACM0 just -- install-firmware \
  --cmake-define LGFX_PORT_PANEL_DRIVER=ILI9342C \
  --sdkconfig /tmp/atomlgfx-cores3.defaults
```

## 3. Hello World を表示する

```bash
ATOMLGFX_PORT=/dev/ttyACM0 just hello
ATOMLGFX_PORT=/dev/ttyACM0 just monitor
```

シリアルモニターを開いたら CoreS3 をリセットします。画面に白い **Hello World!** が表示されれば成功です。

文字や表示位置を変えるには `examples/hello_world/lib/sample_app.ex` の `draw_string` を編集します。モニターを Ctrl+T、Q で終了してから `just hello` をもう一度実行します。

## 4. Stack-chan 風の顔を試す

このデモは CoreS3 の画面でまばたきし、タッチに反応します。サーボは制御しません。

```bash
ATOMLGFX_PORT=/dev/ttyACM0 just flash-app face
ATOMLGFX_PORT=/dev/ttyACM0 just monitor
```

書き込み前にモニターを Ctrl+T、Q で終了してください。再接続したら CoreS3 をリセットします。

## 別の基板に切り替える

piyopiyo-pcb では対応 firmware とアプリ側の設定が必要です。詳しくは [Getting Started](getting-started.md) を参照してください。firmware を切り替えた後、アプリは `SAMPLE_APP_BOARD=piyopiyo-pcb ATOMLGFX_PORT=/dev/ttyACM0 just flash-app api_demo` のように書き込めます。
