# Quickstart

M5Stack CoreS3 で **Hello World!** を表示し、Stack-chan 風の顔デモを試す最短手順です。ここでは `just` のレシピを使います。ツールの導入や詳しい説明は [Getting Started](getting-started.md) を参照してください。

## 1. ソースとセットアップ

Git、Elixir / OTP、EIM CLI、AtomVM のホスト構築要件、`just` を用意します。未設定の場合は [Getting Started](getting-started.md) に沿って導入してください。`just` の[インストール手順](https://just.systems/man/en/installation.html)も参照できます。ESP-IDF v5.5.4 と Mix の準備、依存関係の取得は `just setup` が行います。

```bash
git clone --recursive https://github.com/piyopiyoex/atomlgfx.git
cd atomlgfx
just setup
```

`just` のレシピは既定で `/dev/ttyACM0` を使います。macOS など別のポートを使う場合は、以降のコマンドを実行する前に設定します。

```bash
export ATOMLGFX_PORT=/dev/cu.usbmodemXXXX
```

## 2. CoreS3 用 AtomVM firmware を構築・書き込みする

```bash
just install-cores3-firmware
```

このコマンドが AtomVM と AtomLGFX ドライバーを含む CoreS3 用 firmware を構築し、接続した基板へ書き込みます。

## 3. Hello World を表示する

```bash
just hello
just monitor
```

`just monitor` は `tio`、`picocom`、`screen`、`minicom` の順に利用可能なツールを選びます（いずれか一つをインストールしてください）。終了操作は起動時に表示されます。

シリアルモニターを開いたら CoreS3 をリセットします。画面に白い **Hello World!** が表示されれば成功です。

文字や表示位置を変えるには `examples/hello_world/lib/sample_app.ex` の `draw_string` を編集します。モニターを終了してから `just hello` をもう一度実行します。

## 4. Stack-chan 風の顔を試す

このデモは CoreS3 の画面でまばたきし、タッチに反応します。サーボは制御しません。

```bash
just flash-app face
just monitor
```

書き込み前にモニターを終了してください。再接続したら CoreS3 をリセットします。

## 別の基板に切り替える

piyopiyo-pcb では対応 firmware とアプリ側の設定が必要です。詳しくは [Getting Started](getting-started.md) を参照してください。firmware を切り替えた後、アプリは `SAMPLE_APP_BOARD=piyopiyo-pcb just flash-app api_demo` のように書き込めます。
