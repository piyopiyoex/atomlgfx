# 共通 API 整合化ロードマップ

状態: コア API の実装と主要環境での検証を完了。統合 PR はレビュー待ち。未検証の境界条件・別機種・性能課題は後続 Issue で管理する。

- 親 Issue: [#17](https://github.com/piyopiyoex/atomlgfx/issues/17)
- 統合 PR: [#25](https://github.com/piyopiyoex/atomlgfx/pull/25)
- 共通仕様: [api-compatibility.md](api-compatibility.md)
- 共通 API の使い方: [common-api-guide.md](common-api-guide.md)
- 実装・検証の経緯: [worklog/2026-12-10-api-alignment.md](worklog/2026-12-10-api-alignment.md)

## 何を共通化したか

- 色、RGB565/RGB888 変換、名前付き色、TextDatum。
- init / render / display / close と寸法・回転取得。
- :screen、整数スプライト ID 1..254、ターゲット選択、生成・削除・転送。
- フォント切替、LE RGB565 画像転送、共通描画サンプル。
- 両環境で同じ共通仕様・共通命令列・最小保証文字集合を維持する仕組み。

AtomVM と Nerves では初期化設定、native backend、デバイス能力が異なる。内部実装やすべての高度な機能を同一にすることは目的としない。既存 MovingIcons は各環境のデモとして維持する。

## 検証済み範囲

| 領域 | 結果 |
| --- | --- |
| AtomLGFX ホスト | ExUnit 140 件成功、失敗 0 件 |
| AtomLGFX native / policy | component link、CMake configure 3 構成、AtomVM import 30 BEAM、REUSE 184/184 成功 |
| AtomLGFX 実機 | ESP32-S3 / ILI9488。拡張デモ15ページ、fast-list の NONE / BLACK / RED / GREEN KEY を目視確認 |
| LovyanGFX Elixir ホスト | ライブラリ66件成功（実機専用4件除外）、Quickstart 26件成功 |
| LovyanGFX 実機 | Raspberry Pi 3 / 公式7インチ DSI。D1/D2/D4/D8/D16/D24/T、R0〜R7、BasicOps → MovingIcons → BasicOps を目視確認 |
| フォント | 最小保証文字集合464文字を両データで検査 |
| CI | [AtomLGFX workflow #48710886920](https://github.com/piyopiyoex/atomlgfx/actions/runs/48710886920)、[LovyanGFX CI #59](https://github.com/piyopiyoex/lovyangfx_elixir/actions/runs/48708988498) は全 job 成功 |

実機検証は記載した基板・パネル・経路に対するもの。全 framebuffer 形式、全入力境界、全文字の字形、全機種での同一画素を保証しない。

## マージ後も継続する課題

| Issue | 範囲 |
| --- | --- |
| [#26](https://github.com/piyopiyoex/atomlgfx/issues/26) | 共通引数範囲・精度、native エラー経路、旧 batch 移行、追加適合性 |
| [#27](https://github.com/piyopiyoex/atomlgfx/issues/27) | 464文字の最小保証集合外・未収録文字の描画挙動 |
| [#28](https://github.com/piyopiyoex/atomlgfx/issues/28) | ESP32 factory partition の残容量再計測 |
| [#29](https://github.com/piyopiyoex/atomlgfx/issues/29) | SPI handoff、物理タッチ座標、SPI 共用 |
| [#30](https://github.com/piyopiyoex/atomlgfx/issues/30) | メモリ、排他、長時間稼働、性能 |
| [LovyanGFX Elixir #14](https://github.com/piyopiyoex/lovyangfx_elixir/issues/14) | Pi 4、SHARP Brain、別 framebuffer 構成 |

これらは追加機種・追加経路・境界条件の継続検証であり、確認済みの ESP32-S3 / Pi 3 構成に対する共通 API 統合とは分けて追跡する。
