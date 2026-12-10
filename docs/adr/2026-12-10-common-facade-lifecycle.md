# ADR: 共通 facade と初期化状態の管理

状態: 採用（実装中、実機未検証）。

## 決定

公開 facade を `AtomLGFX` とし、命令リストの描画を主経路とする。初期化状態は 既存のネイティブ singleton とそのロック を基準とする。新規の常駐プロセスや共有 Hex パッケージを導入しない。既存の公開 API は移行期間中維持し、共通 API に影響する変更は CHANGELOG と適合テストで記録する。自動画面反映と明示的反映を区別する。

## 影響

- トップレベル `AtomLGFX` に init/0,1、render/1,2、display/0、close/0、width/0、height/0、rotation/0、set_rotation/1 を追加。init/1・render/2 は旧ハンドル付きアリティとの共存を維持する。
- 初期化の重複判定をネイティブの既存ロック内で実施する。状態は新たなプロセス辞書やハンドルに保存しない。従来の init(handle) と AtomLGFX.LGFX は旧契約のまま維持する。
- 共通 render は命令リストを事前に符号化し、既定で必要な末尾 :display を付加する。空リストは初期化済みなら no-op。旧 batch の既定 false は変更しない。
- :screen を内部 0 に変換する。共通 datum では正式 atom と centre 別名を受理する。旧短縮名・数値指定は旧 API でのみ維持する。
- Font.normalize/1 を追加する。共通 set_font のネイティブ実装（文字サイズ維持）は Phase 4 まで未実装。現時点では有効なプリセットも unsupported_operation を返す。
- 旧 AtomLGFX.LGFX とハンドル付きの共通描画操作は移行対象と明記する。共有アリティに @deprecated を付けると新 API も警告対象となるため文書で区別する。旧アリティのみの警告も既存サンプルの移行と併せて実施する。
- 未解決の ESP エラーは native_error で保持する。旧 API のエラー契約は維持。

## 残作業・制約

- Phase 1 の PR #22 が未マージのため、その head から積み上げる PR とする。Phase 1 を先にレビュー・マージし、Phase 2 の base を main に変更する。
- Phase 2 の全操作についての引数範囲・既存命令の移行・ネイティブエラー理由の網羅的な整合は未完了。共通の整数スプライト ID、転送先、リソースエラーは Phase 3、フォント切替の状態維持・画像・sprite lifecycle は Phase 4 で扱う。
- Native.close は従来通りネイティブデモを停止して終了する。Nerves の close は実行中なら resource_busy。デモ実行中の close や初期化競合の厳密な統一は別途検証する。旧ファームウェアでは新 NIF を利用できないため同一版のアプリとファームウェアを使用する。
- Elixir/Mix・必要なネイティブビルド環境・実機は利用できない。ソース差分の静的確認のみ。追加 ExUnit、format、コンパイル、ネイティブビルド、実機検証は未実施。
