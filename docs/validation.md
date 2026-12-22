# 検証結果

2026-11-22 に実施した [LovyanGFX 1.3.0 対応（PR #8）](https://github.com/mnishiguchi/atomlgfx/pull/8) と
[描画 API の検証（PR #9）](https://github.com/mnishiguchi/atomlgfx/pull/9) の検証記録をまとめています。
2026-11-23 の開発ブランチでの追加検証は別節に記録します。
再現手順は [検証手順](testing.md) を参照してください。

## 2026-12-08: Elixir-first 構成と Hello World

LMDE 7、Elixir 1.19.5 / OTP 28、ESP-IDF v5.5.4 で、AtomVM `e2cacc998f455ad66b1aa9e6391f7b32928cc38d` と LovyanGFX `dd228d15a03900ce658fd62e120dc7cc489915dd` を使用しました。piyopiyo-pcb v1.6（XIAO ESP32S3、8 MB flash / 8 MB octal PSRAM）と ILI9488 の配線は [Getting Started](getting-started.md) の構成です。

カスタムファームウェアと Hello World の AVM を別々に書き込み、両方でフラッシュのハッシュ検証に成功しました。起動ログでファームウェアの ELF SHA256 接頭辞 `8e9b7d95e`、`SPI SRAM memory test OK`、アプリ領域 `0x250000`、ILI9488 の初期化、`hello_world: draw complete` と `Return value: ok` を確認しました。接続先の LCD に「Hello World!」が表示されたことも目視で確認しました。

別の新規 clone で LovyanGFX と Hello World の依存関係を取得し、AVM を生成しました。専用 AtomVM checkout に旧配置のコンポーネントリンクを再現し、`native/` への移行と `--clean-platform` での再構築を確認しました。移行検証では生成済みの起動用 AVM を再利用しました。

ファームウェアを書き換えず、同じアプリ領域に既存デモの AVM を順に書き込みました。いずれも起動ログの ELF SHA256 接頭辞は同じで、次の正常終了を確認しました。

| モード | シリアルログで確認した内容 |
| --- | --- |
| `nif` | API とエラー経路のスモークテスト、480x320、正常終了 |
| `all` | 文字・図形、画像・JPEG、スプライト、描画バッチ、タッチ取得 |
| `dma` | 38,400 bytes の転送元を40回再利用し、直接描画とバッチで確認 |
| `spi_handoff` | ネイティブアニメーションの停止、SPI 再初期化、描画再開、LCD の再初期化 |

デモはログで確認しました。タッチは未接触時の結果を確認しており、タッチ座標の精度と各デモの表示内容は今回の目視確認の対象外です。

## 構成

- LovyanGFX 1.3.0、AtomVM `e2cacc998f455ad66b1aa9e6391f7b32928cc38d`、ESP-IDF v5.5
- ホスト: Elixir 1.19.5 / OTP 28
- piyopiyo-pcb v1.6（XIAO ESP32S3）: 8 MB flash、8 MB octal PSRAM、CPU 160 MHz、PSRAM 80 MHz
- ILI9488: 回転1で480x320、通常60 MHz SPI、`nif` は20 MHz SPI
- 配線は [Getting Started](getting-started.md)、M5Stack の設定は [基板別ガイド](boards/m5stack.md) と同じ

## piyopiyo-pcb v1.6（XIAO ESP32S3）+ ILI9488

ファームウェアを全再構築して書き込み、PSRAM の検出とメモリーテストの成功を確認しました。

| 確認 | 結果 |
| --- | --- |
| `nif` | 基本描画、RGB565、バッチ、不正引数、480x320、正常終了 |
| `smoke` / `all` / `sprites` | 図形・文字、クリップ、JPEG、画像、色・パレット、タッチ取得、スプライト、正常終了 |
| `dma` | 二重の書き込み区間を維持し、38,400 bytes の転送元を40回再利用。直接呼び出し・バッチで再描画、色深度変更、破棄、再作成が成功 |
| `moving_icons` | 45秒間、6オブジェクトで5 FPS の統計を継続出力 |
| 描画 API | 更新した `nif` サンプルで `nif_api_smoke ok`、`nif_error_path ok`、`nif_smoke ok viewport=480x320`、`close=:ok`、正常終了 |
| `face` | Simple API の確認後に書き戻し、480x320 で初期化とフレーム更新ログを確認 |

採取中に panic、heap corruption、watchdog による再起動はありませんでした。
これらはシリアルログによる確認です。画面の外観や物理タッチの精度は確認していません。

## 2026-11-23: ネイティブ MovingIcons（開発ブランチ）

piyopiyo-pcb v1.6（XIAO ESP32-S3）+ ILI9488（回転1、480x320、SPI 60 MHz）で `moving_icons_native` を実行しました。
50個のアイコンを対象に、30秒の自動終了を撤廃した後も描画統計が継続して出力され、
31.3秒時点で259フレーム、平均約8 FPS を確認しました。`just check` は109テスト成功です。
観測範囲でクラッシュや再起動はありませんでした。

これは開発ブランチのシリアルログによる確認であり、リリース版 `v0.1.0` の検証ではありません。
画面の目視、長時間安定性、停止・再初期化は未確認です。
設定上の注意点は [作業記録](worklog/20261123-native-moving-icons-validation.md) に残しました。

## M5Stack Core2 / CoreS3

両基板とも PSRAM を無効にし、320x240、20 MHz SPI で確認しました。

| 確認 | Core2 | CoreS3 |
| --- | --- | --- |
| プリセット | `m5stack_core2` | `m5stack_cores3` |
| 初期化・文字・図形・48x32 RGB565 スプライト | 成功 | 成功 |
| タッチ取得 | 80回正常応答、入力は `:none` | `{77, 111, 1}` などの座標を観測 |
| 顔デモの55秒記録 | 最後の統計 frame=420 | 最後の統計 frame=480 |

両画面の文字・矩形・小スプライトは利用者が目視確認しました。
顔デモは両基板とも320x240・4-bit sprite を使用し、ログ採取中に描画エラーや再起動はありませんでした。
顔デモの動きは目視確認していません。サーボ制御は含みません。

## ファームウェアサイズ

使用したアプリ領域は `0x1c0000`（1,835,008 bytes）です。

| 構成 | 画像サイズ | アプリ領域の空き |
| --- | ---: | ---: |
| ESP32-S3 + PSRAM | 1,803,520 bytes | 31,488 bytes |
| ESP32 / Core2（4 MB flash 設定） | 1,795,760 bytes | 39,248 bytes |
| CoreS3（16 MB flash 設定） | 1,792,176 bytes | 42,832 bytes |

XIAO の ELF SHA256 は `b29794fe6dbae18b44763eac8274acb447bd4ea1d1d8837bad3a8159460adb19` で、起動ログと一致しました。
領域の空きが少ないため、機能やフォントを追加する際はサイズを再確認してください。

## 未確認の範囲

- タッチの較正・精度、Core2 の物理タップによる座標取得、各基板の全周辺機能
- M5Stack の PSRAM 有効構成、PSRAM のピーク使用量、長時間動作
- LCD の画素読み戻しによる一致試験、表示用短冊の専用実機試験、SCT 無効版との実機比較

## 2026-12-02 共有 SPI バスの再初期化と描画タスクの切り替え

Elixir 1.19.5 / OTP 28 で `just check` を実行し、110件のテスト、生成済み操作参照の照合、例示アプリのコンパイルに成功しました。
`mix docs --warnings-as-errors` と `SAMPLE_APP_MODE=spi_handoff mix atomvm.packbeam` も成功しました。

ESP-IDF 5.5.4、AtomVM `e2cacc998f455ad66b1aa9e6391f7b32928cc38d`、
LovyanGFX `dd228d15a03900ce658fd62e120dc7cc489915dd` で、タッチ有効、8 MB flash、
octal PSRAM 80 MHz の ESP32-S3 ファームウェアをビルドしました。`atomvm-esp32.bin` は 1,798,800 bytes で、
アプリ領域の空きは 36,208 bytes でした。

ESP32-S3 + piyopiyo-pcb に例示アプリを書き込み、USB シリアルで確認しました。
この記録では例示アプリの既定の配線設定を使い、LCD の CS は GPIO43、タッチの CS は GPIO44 でした。
回転1で取得した寸法は 480x320、LCD の書き込み周波数は `nif` が 20 MHz、他のモードが 60 MHz です。
XPT2046 の設定は 1 MHz、割り込み端子なしです。起動時の PSRAM メモリーテストも成功しました。

| モード | シリアルログで確認した内容 |
| --- | --- |
| `spi_handoff` | 書き込み中と描画タスク実行中の拒否、停止と再起動、再初期化前後のタッチ取得、通常描画とスプライト描画、実行中の `close`、再オープンに6回連続で成功 |
| `all` | 図形・文字、切り抜き、RGB565・JPEG 画像、配色表、スプライト、バッチ、通常・生のタッチ取得が成功 |
| `dma` | 二重の書き込み区間で 38,400 bytes の転送元を40回再利用し、直接転送・バッチ転送、再描画、色深度変更、破棄と再作成が成功 |
| `nif` | `AtomLGFX.LGFX` の描画、バッチ、不正引数、480x320 の寸法取得と終了が成功 |

各モードの `Return value: ok` を確認しました。`spi_handoff` のタッチ取得はすべて `{:ok, :none}` でした。

piyopiyo-pcb v1.6 の配線に合わせ、LCD の CS を GPIO4、書き込み周波数を 40 MHz に指定して4モードを再実行しました。
全モードが `Return value: ok` で終了しました。タップを待つ一時アプリでは再初期化前に画面座標 `(218, 158)`、
再初期化後に `(242, 150)` を取得しました。生座標はそれぞれ `(2120, 1988)`、`(2208, 2217)` でした。
利用者の目視では、GPIO4 の設定で LCD は白いままでした。通常描画で CS を切り替えて比較したところ、
この基板では GPIO43 で表示できることが分かりました。

LCD の CS を GPIO43、書き込み周波数を 10 MHz に設定した追試では、`spi_handoff` が `Return value: ok` で終了しました。
アニメーション停止と再初期化後の青・緑の表示は、利用者の目視でも良好でした。
表示を確認した構成で、再初期化前に画面座標 `(214, 161)`、再初期化後に `(193, 164)` を取得しました。
XPT2046 以外の SPI 機器との切り替えは未確認です。
再現方法は [共有 SPI バスと描画タスクの検証手順](testing.md#共有-spi-バスと描画タスクを確認する) を参照してください。

## 2026-12-22: CoreS3 Quickstart

ESP-IDF v5.5.4、AtomVM `e2cacc998f455ad66b1aa9e6391f7b32928cc38d`、LovyanGFX 1.3.1 で CoreS3（ESP32-S3 rev. 0.2、16 MB flash、PSRAM 無効）向け firmware を構築・書き込みしました。ILI9342C、`m5stack_cores3`、320x240、LCD SPI 20 MHz の設定で、`atomvm-esp32.bin` は 1,792,176 bytes、アプリ領域の空きは 42,832 bytes でした。

`examples/hello_world` の AVM を `0x250000` に書き込み、flash のハッシュ検証に成功しました。起動ログで `m5stack_cores3`、ILI9342C、FT6336U（I2C port 1）の初期化、`hello_world: draw complete`、`Return value: ok` を確認しました。利用者が LCD 上の「Hello World!」を目視確認しました。

ThinkPad の Linux 環境で `just setup`、`just install-cores3-firmware`、`just hello`、`just monitor` を続けて実行しました。初回の EIM / ESP-IDF セットアップを含めて `just setup` が完了し、firmware と AVM の書き込みに成功しました。シリアルログで `m5stack_cores3`、ILI9342C、FT6336U の初期化、`hello_world: draw complete`、`Return value: ok` を確認しました。

`SAMPLE_APP_BOARD=cores3` と `SAMPLE_APP_BOARD=piyopiyo-pcb` の両方で、Hello World と `examples/elixir` のコンパイルおよび AVM 生成に成功しました。この記録で実機確認したのは CoreS3 です。piyopiyo-pcb の実機動作は既存記録を参照してください。

`SAMPLE_APP_BOARD=cores3 SAMPLE_APP_MODE=face` のアプリも CoreS3 に書き込みました。468,988 bytes の AVM を `0x250000` に書き込み、flash のハッシュ検証に成功しました。シリアルログで frame 180–360 の継続描画と `Angry` / `Sad` の表情切り替えを確認し、利用者が LCD 上の顔の動作を目視確認しました。ログ採取中は `touched=false` で、タッチ操作への反応は未確認です。この例は LCD とタッチを使い、サーボは制御しません。

### 2026-12-22: piyopiyo-pcb での共有 SPI とタッチの確認

piyopiyo-pcb の ESP32-S3 + ILI9488 + XPT2046 で `spi_handoff` を実行しました。デバイスは `/dev/ttyACM1`、CoreS3 は `/dev/ttyACM0` でした。ILI9488、LCD CS GPIO43、XPT2046 CS GPIO44、同じ SPI バスの設定で、共有 SPI バスの再初期化前後にタッチを読み取りました。

画面座標は再初期化をまたいで `{213, 145, 13}`、`{214, 144, 13}`、`{214, 144, 14}`、`{214, 144, 14}` と安定して取得できました。ログで `spi_handoff draw=blue`、`draw=green`、`spi_handoff ok`、`AtomLGFX closed`、`Return value: ok` を確認しました。利用者も実行中の青・緑の表示を確認しました。終了後に画面が空になるのは、サンプル終了時の `close` によるバックライト消灯です。これにより Issue #29 の共有 SPI・タッチ・再初期化・表示確認を満たしました。

再現コマンドは [共有 SPI バスと描画タスクの検証手順](testing.md#共有-spi-バスと描画タスクを確認する) を参照してください。piyopiyo-pcb 用ファームウェアは ILI9488 ドライバーと 8 MB flash 設定で構築します。

### CoreS3 でのスプライト確保と継続描画

2026-12-22、CoreS3（ILI9342C、320x240、PSRAM 無効）で `resource_stress` を実行しました。96x64 スプライトの確保・解放を100回行い、10回ごとにバスを再初期化しました。160x120・16-bit スプライトは3個（画素データ計115,200 bytes）を確保し、4個目は `:no_memory` で停止しました。3個を解放した後、32x32 スプライトの確保・解放にも成功しました。

ESP-IDF の `system_info` から取得した通常ヒープ統計です。画素データ量はスプライトのバッファのみで、管理情報とアラインメントは含みません。

| 時点 | 空きヒープ (bytes) | 最大連続ブロック (bytes) | 最小空きヒープ (bytes) |
| --- | ---: | ---: | ---: |
| 開始時 | 178,208 | 131,072 | 143,888 |
| 100回の確保・解放と10回のバス再初期化後 | 176,740 | 131,072 | 143,888 |
| スプライト3個を確保した後 | 58,748 | 31,744 | 57,652 |
| 解放・小スプライト再確保の後 | 176,532 | 122,880 | 57,560 |

ログは `resource_stress ok churn=100 probe=3 sprites pixel_bytes=115200`、`outcome={:allocation_stopped, 3, :no_memory} recovery=ok`、`Return value: ok` でした。解放後の空きヒープは開始時との差が1,676 bytesで、観測範囲で panic や再起動はありませんでした。

同じ CoreS3 で50アイコンの `moving_icons_native` を5分以上実行しました。シリアルログの最後の統計は frame 3929 / 319115 ms、平均12 FPS でした。実行中の空きヒープは53,416 bytes、最大連続ブロックは31,744 bytes、最小空きヒープは52,176 bytesで、全ログで一定でした。先行実行でアニメーションの画面表示は利用者が目視確認しています。観測範囲でエラーや再起動はありませんでした。
