# 検証手順

コード変更後の確認手順です。ツール・配線の準備は [Getting Started](getting-started.md)、
確認済みの構成は [対応環境](compatibility.md) を参照してください。

## ホストで確認する

リポジトリのルートで実行します。

```bash
just setup
just format
just check
```

`just check` は整形、コンパイル、テスト、操作参照、AVM 生成、既知の AtomVM 未対応関数への外部参照、HexDocs、Hex パッケージ、ライセンス、ネイティブ構成、Git 差分を検査します。前提条件は [CI と品質検査](ci.md) を参照してください。
`just check-library`、`just check-protocol`、`just check-examples`、`just check-atomvm-imports`、`just docs` で個別に確認できます。
外部参照の検査は `e2cacc99` で確認した未対応関数の再混入を防ぐものであり、AtomVM の全機能の互換性を保証するものではありません。
ホストの BEAM には LCD 用 NIF がないため、実機の描画は次の手順で確認します。
操作定義を変えた場合は、先に `elixir tools/sync_lgfx_protocol_doc.exs` で生成物を更新してください。

## ネイティブ配置をホストで確認する

ESP-IDF と実機なしで、コンポーネント登録先と CMake の参照パスを検査できます。

```sh
just setup
just check-native
```

CMake は configure のみです。ESP-IDF の登録 API を代替してパスを検査するため、ファームウェアのコンパイルや実機動作を保証するものではありません。

## 実機で確認する

ネイティブや SDK 設定を変えた場合は、[ESP-IDF 部品](esp-idf-component.md) の手順で
ファームウェアを再構築・書き込みします。対象パネル・PSRAM の設定と、アプリ領域に収まる画像サイズを確認してください。
Elixir の描画処理だけの変更では、アプリの書き込みで試せます。

```bash
just flash-app nif
just monitor
```

ポートを変える場合は `ATOMLGFX_PORT=/dev/ttyUSB0` を各コマンドの前に付けます。
必要なら接続後にリセットし、`nif_smoke ok viewport=...`、`nif_smoke close=:ok`、
正常終了と画面の描画を確認します。寸法は基板・回転により変わります。
モニターは Ctrl+T、Q で終了し、ポートを解放してから次のアプリを書き込んでください。

| モード | 確認すること |
| --- | --- |
| `nif` | 内部 NIF と公開 API の基本描画、RGB565、バッチ、不正引数、初期化と終了 |
| `all` | `AtomLGFX` の図形・文字、RGB565 画像、JPEG の直接描画と拡大縮小描画、切り抜き、パレット、スプライト、対応時のタッチ取得 |
| `dma` | PSRAM の転送元を再描画・色深度変更・破棄・再作成し、`dma_smoke ok` と正常終了を確認 |
| `moving_icons` | Elixir 版の継続描画と `moving_icons stats` の出力 |
| `moving_icons_native` | 50個のアイコンの継続描画、FPS・経過時間・ESP32 ヒープ統計の出力 |
| `resource_stress` | 96x64 スプライトの確保・解放を100回（10回ごとにバス再初期化）、160x120 スプライトの確保上限と解放後の再確保を確認 |
| `spi_handoff` | SPI バス再初期化、通常描画とネイティブアニメーションの切り替え |
| `face` | 顔の描画と `face stats` の出力 |

`dma` / `moving_icons` は PSRAM 有効構成で実行します。
各モードは `SampleApp` の実行時設定を使います。既定は CoreS3 で、piyopiyo-pcb では `SAMPLE_APP_BOARD=piyopiyo-pcb just flash-app api_demo` のように指定します。ボードを切り替えるときは、先に [Getting Started](getting-started.md) に従って対応する firmware を書き込んでください。
タッチ較正を確認する場合は `just flash-app touch_calibrate` を使い、画面の指示に従って操作します。
追加モードは [例示アプリ](../examples/elixir/README.md) を参照してください。
ログの成功に加えて、画面の欠け・ちらつきと物理タッチの応答も確認します。

`moving_icons_native` は `just flash-app moving_icons_native` で実行します。NIF を追加・変更した場合は、ファームウェアも更新してください。
実機結果は [作業記録](worklog/20261123-native-moving-icons-validation.md) を参照してください。

### 共有 SPI バスと描画タスクを確認する

更新したファームウェアで `just flash-app spi_handoff` を実行します。piyopiyo-pcb では基板設定を選び、接続ポートを指定します。

```bash
SAMPLE_APP_BOARD=piyopiyo-pcb ATOMLGFX_PORT=/dev/ttyACM1 just flash-app spi_handoff
```

piyopiyo-pcb v1.6 の資料にある GPIO4 は今回の実機では LCD に表示されず、GPIO43 で表示できました。例示アプリの piyopiyo-pcb 設定は LCD CS に GPIO43、タッチ CS に GPIO44 を使います。
XPT2046 を同じ SPI ホストに接続した構成では、画面に触れたまま再起動し、
各切り替えの再初期化前後で `spi_handoff touch={:ok, {x, y, size}}` が出ることを確認します。
青・緑の通常描画に切り替わるたびに左上の白いスプライトが表示され、アニメーションのフレームが後から重ならないことを確認します。
最後に実行中のアニメーションを `close` で止め、LCD の初期化とバス再初期化をもう一度行います。
`spi_handoff ok` が出ればモードの検査は完了です。
サンプルは終了時に `close` するため、`Return value: ok` の後に画面が空になるのは正常です。青・緑の表示は実行中に確認してください。

外部 SPI 機器を共有する構成では、[共有 SPI の利用条件](elixir-package.md#共有-spi-バスを使う) に従って、
外部機器の転送完了、LCD バスの再初期化、通常描画の順で切り替えを繰り返します。
LCD の表示とタッチ応答に加え、LCD 使用後に外部機器の送受信を再開できることも確認します。

### 描画リソースと長時間稼働を確認する

CoreS3 などで `just flash-app resource_stress` を実行します。96x64 スプライトの確保・解放を100回、10回ごとにバスを再初期化した後、160x120 スプライトの確保上限、解放後の小スプライト再確保を確認します。`resource_stress ok` と `recovery=ok` が出ることを確認します。メモリー不足での停止は正常な結果です。

続けて `just flash-app moving_icons_native` を実行し、シリアルモニターで5分以上の継続描画を記録します。FPS、frame、経過時間、空きヒープ、最大連続ブロック、最小空きヒープを確認します。実機の計測例は [実機の確認結果](validation.md) に記録しています。

## 性能と結果を記録する

`nif` と `perf` は、符号化・個別呼び出し・バッチ送信を別々に計測します。
`nif_perf speedup_x100=269` は、バッチ送信が個別呼び出しの約2.69倍の速度だったことを示します。
符号化時間は送信時間に含まれません。再利用するバッチは描画ループの外で符号化してください。
`perf` のログでは、符号化時間は `PERF label=build_fill_rect_binary_batch` と
`PERF label=build_draw_line_binary_batch` の行で確認できます。

測定値はパネル・SPI 周波数・PSRAM・描画内容で変わります。比較時は条件をそろえ、次を記録します。

- atomlgfx・AtomVM・LovyanGFX のコミットと ESP-IDF の版
- 基板・配線・回転後の寸法・SPI 周波数・PSRAM 設定
- ファームウェアサイズ、実行モード、成功・失敗ログ、測定時間
- 画面・タッチを実際に確認した範囲と未確認事項

記録の例は [実機の確認結果](validation.md)、公開時の確認は [リリース手順](../RELEASE.md) を参照してください。
