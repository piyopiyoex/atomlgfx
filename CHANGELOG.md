# 変更履歴

Hex の Elixir API と、ファームウェアへ組み込む NIF は同じ Git タグで対応させます。

## 未リリース

### 共通 API 整合化 Phase 3

- 共通 render/1,2 は毎回 :screen から開始し、ターゲット選択を命令列内に限定する。内部の画面 ID は 0 のまま。旧 :lcd / 0 は従来の API に限り維持する。
- スプライト転送元は 1..254 の整数。画面・範囲外 ID・選択中のスプライト自身への転送を描画前に拒否する。
- 既存のバイナリー形式を変更せず、共通 render 専用の NIF 入口を追加する。ネイティブロック内でターゲット選択時・転送元参照時の存在を検査し、欠落した ID を sprite_not_found として返す。旧 batch の入口・エラー形式は維持する。
- 通常の native pushSprite / pushRotateZoom にも自己転送の拒否を追加する。既存のスプライト間合成・DMA 待機を維持する。
- Phase 2 の画面反映契約を維持し、{:display} も :display の互換表記として正規化する。
- 共通スプライト生成・削除のシグネチャは Phase 4 で確定する。現時点では既存ハンドル付き create_sprite / delete_sprite を利用する。確保数の上限は従来のビルド設定・利用可能メモリに従う。

AtomVM 上で NIF 登録、排他、実機描画、ネイティブエラーの残り、旧高速リスト転送経路、生成・削除の共通化を検証する。旧バイナリー形式は変更しないが、新 NIF を使用するため対応するファームウェアが必要。

### 共通 API 整合化 Phase 2

- トップレベル `AtomLGFX` に init/0,1、render/1,2、display/0、close/0、width/0、height/0、rotation/0、set_rotation/1 を追加。init/1・render/2 は旧ハンドル付きアリティとの共存を維持する。
- 初期化の重複判定をネイティブの既存ロック内で実施する。状態は新たなプロセス辞書やハンドルに保存しない。従来の init(handle) と AtomLGFX.LGFX は旧契約のまま維持する。
- 共通 render は命令リストを事前に符号化し、既定で必要な末尾 :display を付加する。空リストは初期化済みなら no-op。旧 batch の既定 false は変更しない。
- :screen を内部 0 に変換する。共通 datum では正式 atom と centre 別名を受理する。旧短縮名・数値指定は旧 API でのみ維持する。
- Font.normalize/1 を追加する。共通 set_font のネイティブ実装（文字サイズ維持）は Phase 4 まで未実装。現時点では有効なプリセットも unsupported_operation を返す。
- 旧 AtomLGFX.LGFX とハンドル付きの共通描画操作は移行対象と明記する。共有アリティに @deprecated を付けると新 API も警告対象となるため文書で区別する。旧アリティのみの警告も既存サンプルの移行と併せて実施する。
- 未解決の ESP エラーは native_error で保持する。旧 API のエラー契約は維持。

### 共通 API 整合化 Phase 1

- 名前付き色: light_grey / light_gray: 0xC618 → 0xD69A、orange: 0xFD20 → 0xFDA0、green_yellow: 0xAFE5 → 0xB7E0。grey / gray を追加。purple、pink、silver は上流と一致しているため維持する。
- `Color.normalize/1`、`TextDatum.normalize/1` を追加。既存の `normalize_display/1` のエラー形式は維持する。
- 文字基準位置の誤った連番マッピングを上流 enum に修正し、未定義数値を Elixir およびネイティブで拒否する。以前に生成した符号化済みバッチは再生成が必要。正しい生の enum 値は引き続き利用できる。

- Mix プロジェクトをルートに維持し、ESP-IDF コンポーネントと LovyanGFX を `native/` に集約。コンポーネント名 `atomlgfx` と Elixir API は維持する

## 0.2.0

- MovingIcons を C++ / FreeRTOS で実装し、Elixir から NIF 経由で起動できるようにした
- 50個のアイコンを継続描画する `moving_icons_native` サンプルを追加
- ファームウェア構築の解説と GitHub Release 作成用コマンドを追加

## 0.1.0

初回リリース。AtomVM から LovyanGFX を使うための Elixir API と ESP-IDF / NIF 部品を提供します。

- ハンドル不要の `AtomLGFX.LGFX` と、スプライト・タッチ・JPEG などを扱う `AtomLGFX` を提供
- 直接描画とバイナリーバッチ、PSRAM スプライト、パレット、切り抜きに対応
- LovyanGFX 1.3.0 を採用し、DMA 転送完了前のバッファ再利用・破棄を防止
- ファームウェア構築スクリプト、Elixir サンプル、Getting Started を整備

動作確認した基板と制約は [対応環境](docs/compatibility.md) を参照してください。
Hex は Elixir API の配布先です。LCD の動作には、Git タグ `v0.1.0` から構築した NIF が必要です。
