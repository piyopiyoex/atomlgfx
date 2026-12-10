# 2026-12-10 共通 API 整合化 Phase 4

親 Issue #17。Phase 3 PR #24 の head を起点とする。

## 実装

- `{:create_sprite, id, w, h[, depth]}` / `{:delete_sprite, id}` を共通 render の命令として実装する。既定深度は 16、ID は 1..254、寸法は 1..32767。既存の native lock の内部で生成・削除を行い、重複 ID、未存在 ID、選択中の削除を報告する。
- `{:set_font, :ascii | :jp}` を追加する。Font0 / ui_font_ja_16_min を利用し、setFont のみを呼ぶ。旧 set_text_font_preset の倍率リセット動作は変更しない。日本語フォントを無効化したビルドでは unsupported_font を返す。
- `{:push_rgb565, x, y, w, h, pixels}` を追加。LE RGB565 の行優先バイナリーを型付き RGB565 に変換し、swapBytes に依存しない転送とする。旧 strided API は変更しない。
- 既存の 0xF0..0xF2 と旧 opcode の意味は維持し、内部 opcode 0xF3..0xF6 を追加する。新しいアプリには対応ファームウェアが必要。旧 API の置換対象は docs に明記し、削除しない。
- 通常のスプライト転送と回転・拡縮の透過キーに RGB565 → RGB888 の変換を追加する（上流 uint32_t は RGB888 として扱う）。パレット index の経路は維持する。最適化済みリスト転送の追加検証は別途行う。

## 共通描画例

初期化済みの画面を使用する。

```elixir
alias AtomLGFX, as: LGFX

pixels = AtomLGFX.Color.pixels_le([0xF800, 0x07E0])
:ok = LGFX.render([
  {:create_sprite, 1, 2, 1},
  {:target, 1},
  {:push_rgb565, 0, 0, 2, 1, pixels},
  {:target, :screen},
  {:push_sprite, 1, 10, 10},
  {:delete_sprite, 1},
  {:set_text_size, 2, 3},
  {:set_font, :ascii},
  {:set_text_color, :white},
  {:draw_string, "Hello", 0, 20}
])
```

## 残作業・制約

- Phase 3 PR #24 の head を起点とする積み上げ PR。Phase 1〜3 を順次レビュー・マージし base を調整する。
- 日本語フォントの有効・無効ビルド、フォント文字集合、実機での文字状態・色・非黒透過・クリッピング・メモリ使用量を検証する。最適化された画像転送・リスト転送の詳細は未検証。既存の個別 create/delete と set_text_font_preset は移行用に残す。
- 共通仕様の実装・適合性は最終確定していない。残る引数範囲、全エラー分類、旧 API の非推奨警告・サンプル移行、最小日本語文字集合は Phase 5 の残作業。
- 作業環境に Elixir/Mix がないことを確認した。format、ExUnit、ネイティブビルド、実機検証は未実施。MovingIcons のデモ実装は変更しない。

## 検証

- `mix test test/compatibility`、`mix format --check-formatted`、`just check`。
- 日本語フォントの有効・無効両構成をビルドし、:jp の成功・unsupported_font、倍率保持、旧 preset のリセットを確認する。
- 両実機でフォント切替前後の X/Y 倍率と色・datum・カーソル、ターゲットごとの状態独立性、生成・転送・削除、メモリ不足と後始末を確認する。
