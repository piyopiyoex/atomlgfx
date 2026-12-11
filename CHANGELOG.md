# 変更履歴

Hex の Elixir API と、ファームウェアへ組み込む NIF は同じ Git タグで対応させます。

## 未リリース

### 共通 API の追加回帰検証・修正（2026-12-11）

- 共通描画デモに全8回転方向、全6色深度、座標変換・キー透過の検証ページを追加する。Nerves と AtomVM で同一のデモソースを使用する。
- 高速スプライトリスト転送の RGB565 透過キーを上流 API が要求する RGB888 に変換する。パレット index の経路は維持する。ESP32-S3 の回転・拡縮リストの赤・緑の透過キーを実機で確認した。
- ホストテスト140件成功、日本語保証文字集合464文字の検査成功。高速リストの全経路・全入力条件を実機確認したわけではない。

### 共通 API 整合化 Phase 5

- 日本語フォントの最小保証文字集合464文字を定義し、Elixir のフォント検査を Justfile と CI に追加する。JP 無効構成の実機検証結果を記録する。
- 共通エラーの表示と分類済みエラーの保持を整備する。旧 API の扱いを明示し、PRZL 高速リストの符号化・復号回帰テストを追加する。
- 共通 facade の単体スプライト変形の角度・倍率範囲を統一し、範囲外の入力を描画前に拒否する。旧バッチ・高速リスト転送は変更しない。
- 共通の文字列命令で NUL・長さ・空文字列の事前検証を行い、不正な入力を invalid_command として返す。旧 datum バッチの再生成例と回帰テストを追加する。
- 両ライブラリで共用する静止画サンプルと [移行ガイド](docs/migration-guide.md) を追加する。
- `common_contract` と `common_visual` を追加し、ESP32-S3 で主要な共通 API の契約・描画を検証した。既存デモ6種の回帰検証も成功。
- AtomVM の標準ライブラリにない関数を facade・バイナリーバッチ診断処理から除去し、公開 API と診断結果の形式を維持した。
- 開発補助ファイルを `tools/` へ移動し、Justfile・CI・既知の未対応関数の BEAM 検査を整備した。従来の `scripts/` を参照する自動化はパスの更新が必要。
- ホスト131件成功、失敗0件。主要実機検証・残課題は [ロードマップ](https://github.com/piyopiyoex/atomlgfx/blob/main/docs/api-alignment-roadmap.md) を参照。

### 共通 API 整合化 Phase 4

- `{:create_sprite, id, w, h[, depth]}` / `{:delete_sprite, id}` を共通 render の命令として実装する。既定深度は 16、ID は 1..254、寸法は 1..32767。既存の native lock の内部で生成・削除を行い、重複 ID、未存在 ID、選択中の削除を報告する。
- `{:set_font, :ascii | :jp}` を追加する。Font0 / ui_font_ja_16_min を利用し、setFont のみを呼ぶ。旧 set_text_font_preset の倍率リセット動作は変更しない。日本語フォントを無効化したビルドでは unsupported_font を返す。
- `{:push_rgb565, x, y, w, h, pixels}` を追加。LE RGB565 の行優先バイナリーを型付き RGB565 に変換し、swapBytes に依存しない転送とする。旧 strided API は変更しない。
- 既存の 0xF0..0xF2 と旧 opcode の意味は維持し、内部 opcode 0xF3..0xF6 を追加する。新しいアプリには対応ファームウェアが必要。旧 API の置換対象は docs に明記し、削除しない。
- 通常のスプライト転送と回転・拡縮の透過キーに RGB565 → RGB888 の変換を追加する（上流 uint32_t は RGB888 として扱う）。パレット index の経路は維持する。最適化済みリスト転送の追加検証は別途行う。

日本語フォント有効構成で文字状態・色・非黒透過・クリッピングを目視確認した。無効構成・最小保証文字集合・メモリ使用量は未確認。最適化された画像転送・リスト転送の詳細は未検証。既存の個別 create/delete と set_text_font_preset は移行用に残す。

### 共通 API 整合化 Phase 3

- 共通 render/1,2 は毎回 :screen から開始し、ターゲット選択を命令列内に限定する。内部の画面 ID は 0 のまま。旧 :lcd / 0 は従来の API に限り維持する。
- スプライト転送元は 1..254 の整数。画面・範囲外 ID・選択中のスプライト自身への転送を描画前に拒否する。
- 既存のバイナリー形式を変更せず、共通 render 専用の NIF 入口を追加する。ネイティブロック内でターゲット選択時・転送元参照時の存在を検査し、欠落した ID を sprite_not_found として返す。旧 batch の入口・エラー形式は維持する。
- 通常の native pushSprite / pushRotateZoom にも自己転送の拒否を追加する。既存のスプライト間合成・DMA 待機を維持する。
- Phase 2 の画面反映契約を維持し、{:display} も :display の互換表記として正規化する。
- 共通スプライト生成・削除は Phase 4 で追加した。既存ハンドル付き create_sprite / delete_sprite も維持する。確保数の上限は従来のビルド設定・利用可能メモリに従う。

AtomVM 上の NIF 登録・主要実機描画・生成削除・代表的リソースエラーを確認した。残る排他・エラー分類・旧高速リスト転送の詳細は未確認。旧バイナリー形式は変更しないが、新 NIF を使用するため対応するファームウェアが必要。

### 共通 API 整合化 Phase 2

- トップレベル `AtomLGFX` に init/0,1、render/1,2、display/0、close/0、width/0、height/0、rotation/0、set_rotation/1 を追加。init/1・render/2 は旧ハンドル付きアリティとの共存を維持する。
- 初期化の重複判定をネイティブの既存ロック内で実施する。状態は新たなプロセス辞書やハンドルに保存しない。従来の init(handle) と AtomLGFX.LGFX は旧契約のまま維持する。
- 共通 render は命令リストを事前に符号化し、既定で必要な末尾 :display を付加する。空リストは初期化済みなら no-op。旧 batch の既定 false は変更しない。
- :screen を内部 0 に変換する。共通 datum では正式 atom と centre 別名を受理する。旧短縮名・数値指定は旧 API でのみ維持する。
- Font.normalize/1 を追加する。共通 set_font のネイティブ実装（文字サイズ維持）は Phase 4 で追加した。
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
