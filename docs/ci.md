# CI と品質検査

Linux、Git、Elixir / OTP、EIM CLI、just、CMake、C/C++ コンパイラー、Python と REUSE 6.2.0 を準備します。

```sh
just setup
just check
```

書き込みや公開は行いません。依存を更新するときは lockfile を意図的に更新してレビューします。
`just setup` は Mix の Hex / Rebar、ESP-IDF v5.5.4、submodule と Mix 依存関係を準備します。

| ジョブ | 検査内容 |
| --- | --- |
| license | REUSE |
| quality | 整形、リリース補助スクリプト、プロトコル定義、フォント |
| test | コンパイル、ExUnit、既知の AtomVM 未対応 import |
| package | HexDocs と Hex パッケージの構築 |
| examples | Hello World と NIF smoke の AVM 生成 |
| native | submodule の固定コミットと CMake configure |

PR、main への push、手動実行で検査します。重複実行は取り消し、action は固定コミット、権限は読み取り専用とします。Dependabot の PR で action の更新を確認します。キャッシュは実行時間を計測してから検討します。

| Elixir / OTP | 用途 |
| --- | --- |
| 1.17 / 27 | 宣言している最小 Elixir 版 |
| 1.19.5 / 28 | 既存の検証環境、静的検査・例示アプリ・パッケージ |
| 1.20 / 29 | 新しいホスト BEAM での回帰検査 |

CI と同じ個別検査は `just check-quality`、`just check-test`、`just check-examples`、`just check-license`、`just check-package`、`just docs`、`just check-native` で実行できます。

## ターゲットのビルドと実機検証

ホスト BEAM テスト、AVM 生成、CMake configure は ESP32 NIF の実際のコンパイルや AtomVM 上の実行を保証しません。ネイティブや SDK を変更した場合はマージ前に対象 firmware の構築を確認します。

```sh
ATOMLGFX_TARGET=esp32s3 just build-firmware
```

EIM / ESP-IDF v5.5.x が必要です。[構築手順](firmware-build.md) と [実機検証](testing.md) を参照してください。[ファームウェアの CI 構築](firmware-ci.md) では独立した workflow でターゲットビルドを検査します。通常 CI の必須チェックには追加しません。リリース前は物理デバイスで確認します。

他ライブラリとのフォント比較には任意の `just check-fonts-cross` を使用します。[ライブラリ間の互換性 CI](compatibility-ci.md) では共通 API とフォントを独立して検査します。通常の CI は別リポジトリの main に依存しません。
