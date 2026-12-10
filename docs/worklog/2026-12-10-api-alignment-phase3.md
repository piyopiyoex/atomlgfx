# 2026-12-10 共通 API 整合化 Phase 3

親 Issue #17。Phase 2 PR #23 の head を起点とする。

## 実装

- 共通 render/1,2 は毎回 :screen から開始し、ターゲット選択を命令列内に限定する。内部の画面 ID は 0 のまま。旧 :lcd / 0 は従来の API に限り維持する。
- スプライト転送元は 1..254 の整数。画面・範囲外 ID・選択中のスプライト自身への転送を描画前に拒否する。
- 既存のバイナリー形式を変更せず、共通 render 専用の NIF 入口を追加する。ネイティブロック内でターゲット選択時・転送元参照時の存在を検査し、欠落した ID を sprite_not_found として返す。旧 batch の入口・エラー形式は維持する。
- 通常の native pushSprite / pushRotateZoom にも自己転送の拒否を追加する。既存のスプライト間合成・DMA 待機を維持する。
- Phase 2 の画面反映契約を維持し、{:display} も :display の互換表記として正規化する。
- 共通スプライト生成・削除のシグネチャは Phase 4 で確定する。現時点では既存ハンドル付き create_sprite / delete_sprite を利用する。確保数の上限は従来のビルド設定・利用可能メモリに従う。

## 描画例

スプライト 1 と 2 が生成済みであることを前提とする。

```elixir
alias AtomLGFX, as: LGFX

:ok = LGFX.render([
  {:target, 1},
  {:fill_screen, :black},
  {:draw_pixel, 0, 0, :red},
  {:set_pivot, 0, 0},
  {:target, 2},
  {:fill_screen, :blue},
  {:push_sprite, 1, 0, 0, :black},
  {:target, :screen},
  {:push_sprite, 2, 0, 0}
])
```

各 render は :screen から開始する。display: false は自動反映のみを抑止し、直接描画で不可視になることを保証しない。

## 残作業・制約

- Phase 2 PR #23 の head を起点とする積み上げ PR。Phase 1 / 2 を順次レビュー・マージし、base を調整する。
- AtomVM 上で NIF 登録、排他、実機描画、ネイティブエラーの残り、旧高速リスト転送経路、生成・削除の共通化を検証する。旧バイナリー形式は変更しないが、新 NIF を使用するため対応するファームウェアが必要。
- 共通の生成・削除 API、フォント状態、全数値範囲・エラー分類、実機ピクセル比較は後続フェーズで確定・検証する。
- 現時点ではソース差分確認のみ。format、ExUnit、NIF / ファームウェアビルド、実機テストを実行していない。既存 MovingIcons のデモ実装は変更しない。

## 検証手順

- `mix test test/compatibility`、`mix format --check-formatted`、`just check`。
- ESP32 実機で既存 create_sprite API により ID 1 / 254 を確保し、対象変更、透過付き転送、画面反映、存在しない ID と自己転送の拒否を確認する。
- 次の render の既定ターゲット、スプライト間の状態の独立性、画面外クリッピング、失敗後の通常描画、リソース解放を確認する。
