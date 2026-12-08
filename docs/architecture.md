# 構成

内部を変更する開発者向けの文書です。使い始める場合は [Getting Started](getting-started.md)、
API の選択と使用例は [Elixir パッケージ](elixir-package.md) を参照してください。

ESP32 は物理的なマイクロコントローラーです。ESP-IDF はそのファームウェアを構築する開発基盤で、FreeRTOS は実行基盤を提供します。AtomVM はその上で BEAM バイトコードを実行し、AtomLGFX NIF は Elixir の呼び出しを LCD ドライバーの LovyanGFX へ橋渡しします。

## ビルドと書き込み

```mermaid
flowchart LR
  A[AtomVM + native + LovyanGFX] -->|ESP-IDF / CMake| F[ファームウェア]
  B[アプリ + Elixir API] -->|Mix / ExAtomVM| V[アプリ AVM]
  F --> ESP[ESP32]
  V --> ESP
  ESP --> LCD[LCD]
```

`native/` は AtomVM 本体を含まない ESP-IDF コンポーネントです。`lib/` は Elixir API、`examples/` は独立したアプリ、`test/` はホスト側テストを収めます。ファームウェアとアプリは別に構築し、別々に書き込みます。起動用 AVM と利用者のアプリ AVM も別の成果物です。詳しくは [ファームウェアの構築](firmware-build.md) を参照してください。

## 実行経路

```mermaid
flowchart TD
  LGFX[AtomLGFX.LGFX] --> Native[AtomLGFX.Native]
  API[AtomLGFX] --> Native
  Native --> NIF[AtomVM NIF]
  NIF --> Direct[直接操作]
  NIF --> Batch[バイナリーバッチ → render_batch]
  Direct --> Device[lgfx_device_*]
  Batch --> Device
  Device --> LovyanGFX --> LCD[LCD / touch]
```

直接呼び出しとバッチは同じ装置層を使います。現在の実行経路は NIF のみです。
ネイティブ MovingIcons デモは、NIF から起動した FreeRTOS タスクで継続描画します。

## 各層の責務

| 層 | 担当 | 担当しないこと |
| --- | --- | --- |
| `lib/` | 公開 API、入力の正規化、色表現、バッチ符号化 | LovyanGFX の呼び出し |
| `native/src/nif.c` と NIF 実装 | AtomVM 項の変換、引数・対象・状態の再検証、戻り値生成 | 描画ロジック |
| `native/src/render_batch.cpp` | バッチの解析と装置操作への振り分け | 別系統の描画実装 |
| `native/src/device/` | 初期化、対象解決、図形・文字・画像・スプライト・タッチ | AtomVM 項の解析 |

`AtomLGFX.LGFX` の頻出操作は専用 NIF、`AtomLGFX` は主に操作番号・対象・フラグ・引数を渡す共通 NIF を使います。
操作番号と検証情報の定義元は `native/include/atom_lgfx/ops.def` です。

## 所有権と生存期間

- ネイティブの LCD 装置は単一実体です。
- `AtomLGFX.LGFX.init/0` は構築時設定、`AtomLGFX.LGFX.init/1` は実行時設定を使います。
- `AtomLGFX.open/1` は設定ハンドルを作ります。機器の初期化は `init/1` が行います。
- ハンドルの設定と実行時キャッシュはプロセス辞書にあり、作成したプロセスから使います。
  不明または別プロセスのハンドルでの `init/1` は `{:error, :invalid_handle}` を返します。
- `AtomLGFX.LGFX.close/0` と `AtomLGFX.close/1` は、共有の LCD 装置を終了し、スプライトを解放します。
  初期化済みの装置でパネルやバスの設定を変えるには、終了してから新しい設定で初期化します。
- LCD ロックは通常描画、タッチ取得、ネイティブフレーム描画、SPI バス再初期化で共用します。
  LCD を終了してもミューテックスは維持し、待機中のタスクが解放済みのミューテックスを参照するのを防ぎます。
- 文字列、JPEG、RGB565、バッチのバイナリーは NIF 呼び出し中だけ借用します。
  ネイティブ側は呼び出し終了後にそのポインターを保持しません。
- スプライト転送は、外側の書き込み区間が続いていても転送先の `waitDMA()` を待って戻ります。
  バッチ内でも次の命令で転送元を変更・解放できる同期動作を維持します。
  PSRAM の表示用短冊も、転送完了後に再利用します。

## SPI バスと描画タスクの切り替え

`reinit_bus` は既存の LCD に対し、LCD ロックの内側で `waitDMA()` が戻ってから、
LovyanGFX の `initBus()` と同じ `IBus::init()` を呼びます。パネルの設定や使用中のスプライトを保持したまま、
既存の SPI ホスト設定を適用し直します。呼び出し側が共有機器との排他を確保します。

ネイティブ MovingIcons はフレームごとに LCD ロックを取得します。各短冊の DMA 転送を待ち、
書き込み区間を終了してからロックを解放します。通常描画の書き込み区間が開いていればフレームを見送ります。
停止要求を受けたタスクは、最後のフレームで LCD を使い終え、短冊とアイコンのスプライトを解放してから完了を通知します。
`close` も LCD ロックを取る前にこの通知を待ち、待機中の再起動を防ぎます。

利用条件と切り替え例は [Elixir パッケージ](elixir-package.md#共有-spi-バスを使う) を参照してください。

## 設定の流れ

```text
CMake の LGFX_PORT_* 設定
  → native/cmake/lgfx_port_config.h.in
  → <component-build>/generated/atom_lgfx/lgfx_port_config.h
  → 初期化の既定値
```

実行時に変更できる値は `AtomLGFX.LGFX.init/1` または `AtomLGFX.open/1` → `init/1` で上書きします。
ESP-IDF の PSRAM・フラッシュ設定や組み込む機能はファームウェア構築時に決まります。

## 関連文書

- [ESP-IDF 部品](esp-idf-component.md): 構築と設定
- [操作契約](protocol.md) / [生成された操作参照](protocol-reference.md): 内部形式と検証規則
- [ネイティブ実装](../native/README.md) / [装置層](../native/src/device/README.md): ファイルごとの担当
