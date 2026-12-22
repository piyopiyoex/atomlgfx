# Quickstart

M5Stack CoreS3 で **Hello World!** を表示し、Stack-chan 風の顔デモを試す最短手順です。ここでは `just` のレシピを使います。ツールの導入や詳しい説明は [Getting Started](getting-started.md) を参照してください。

## 1. ソースと依存関係

Git、Elixir / OTP、ESP-IDF v5.5.4（EIM）、AtomVM の構築要件と `just` を用意します。未設定の場合は [Getting Started](getting-started.md) に沿って導入してください。`just` の[インストール手順](https://just.systems/man/en/installation.html)も参照できます。

```bash
git clone --recursive https://github.com/piyopiyoex/atomlgfx.git
cd atomlgfx
mix local.hex --force
mix local.rebar --force
eim install -i v5.5.4 -t esp32s3
eim select v5.5.4
export ATOMVM_DIR="$HOME/atomvm/AtomVM-atomlgfx"
just setup
export ATOMLGFX_PORT=/dev/ttyACM0
```

接続先が macOS の場合は `ATOMLGFX_PORT` を `/dev/cu.*` の実際のポートに置き換えます。

## 2. CoreS3 firmware を書き込む

```bash
just install-cores3-firmware
```

## 3. Hello World を表示する

```bash
just hello
just monitor
```

シリアルモニターを開いたら CoreS3 をリセットします。画面に白い **Hello World!** が表示されれば成功です。

文字や表示位置を変えるには `examples/hello_world/lib/sample_app.ex` の `draw_string` を編集します。モニターを Ctrl+T、Q で終了してから `just hello` をもう一度実行します。

## 4. Stack-chan 風の顔を試す

このデモは CoreS3 の画面でまばたきし、タッチに反応します。サーボは制御しません。

```bash
just flash-app face
just monitor
```

書き込み前にモニターを Ctrl+T、Q で終了してください。再接続したら CoreS3 をリセットします。

## 別の基板に切り替える

piyopiyo-pcb では対応 firmware とアプリ側の設定が必要です。詳しくは [Getting Started](getting-started.md) を参照してください。firmware を切り替えた後、アプリは `SAMPLE_APP_BOARD=piyopiyo-pcb just flash-app api_demo` のように書き込めます。
