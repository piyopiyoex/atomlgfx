# トラブルシューティング

ファームウェアの構築、AtomVM の起動、アプリの起動、NIF の処理、LCD の表示の順で確認します。書き込みツールの成功は、フラッシュへの転送が完了したことを示します。LCD の表示は、シリアルログと実際の画面を確認します。

| 症状 | 確認すること |
| --- | --- |
| `:nif_not_loaded` | [ファームウェアの構築手順](getting-started.md#4-カスタム-atomvm-を構築書き込む)を `--component ./native` 付きで実行したか。標準 AtomVM ではなくカスタム版が必要 |
| LovyanGFX のソースがない | ルートで `git submodule update --init --recursive` |
| EIM / ESP-IDF エラー | `eim list` と `eim select v5.5.4`。構築エラーは最初のエラー行を確認 |
| CMake がホストライブラリを見つけない | [開発ライブラリと AtomVM の構築要件](getting-started.md#1-用意するもの)を確認 |
| 書き込めない | ポート、OS のアクセス権、`esptool.py` が PATH にあるか、モニターを終了したか |
| ログがない | ポートと115200 baudを確認し、モニター接続後にリセット |
| 画面が黒い | 成功ログの有無、LCD 電源・バックライト・パネル種別・GPIO を確認 |
| モード変更が反映されない | `mix clean` 後、同じコマンドに `SAMPLE_APP_MODE` を付けて再書き込み |
| スプライト確保に失敗する | 基板の PSRAM と起動ログを確認。[PSRAM の SDK 設定](getting-started.md#psram-を使う場合)で有効化 |
| `monitor` が TTY エラー | スクリプト経由の EIM monitor は失敗する場合がある。`tio` または `just monitor` を使う |

旧配置からの移行でコンポーネントの登録に失敗した場合は、[移行手順](firmware-build.md#既存の-atomvm-checkout-の移行) に従ってリンク先を調べます。リンク切れや重複登録のエラーは、表示されたパスを確認してから対応します。

Hex の認証期限切れの警告が出ても、公開パッケージの取得に成功する場合があります。`mix deps.get` の終了結果を確認してください。
