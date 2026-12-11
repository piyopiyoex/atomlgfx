# API 整合化の完了状況

状態: **完了**（2026-12-11）

AtomLGFX と LovyanGFX Elixir の公開 API を整理し、主要な描画動作を両環境で実装・検証しました。

## 完了した内容

- `init`, `render`, `display`, `close` を中心とする描画 API とライフサイクル。
- 色、RGB565/RGB888、文字基準位置、フォントの基本契約。
- `:screen`、スプライト ID、ターゲット選択、転送、透過キー、回転・拡大縮小。
- 共通描画命令、拡張表示確認デモ、適合テスト。
- 日本語フォントの最小保証文字集合464文字と収録チェック。
- NIF / firmware のビルド、CI、実機での主要経路の確認。

## 検証した環境

| 環境 | 確認内容 |
| --- | --- |
| AtomLGFX: ESP32-S3 / ILI9488 | 回転8方向、色深度6種類、座標変換、透過キー、高速リスト描画 |
| LovyanGFX Elixir: Raspberry Pi 3 / 公式7インチ DSI | 回転8方向、色深度6種類、座標変換、低色深度 framebuffer 転送、BasicOps / MovingIcons の切り替え |
| ホスト / CI | ライブラリ・Quickstart のテスト、native ビルド、フォント収録チェック、REUSE |

検証は上記の構成と記録した経路に対するものです。すべての機種、framebuffer 形式、入力境界、性能特性を保証するものではありません。

## 継続課題

共通 API 整合化そのものは完了しました。別機種・境界値・運用特性に関する追加検証は、独立した Issue で管理します。

- [描画命令の境界値と native エラー経路](https://github.com/piyopiyoex/atomlgfx/issues/26)
- [日本語フォントの保証集合外の描画](https://github.com/piyopiyoex/atomlgfx/issues/27)
- [ESP32 firmware 容量](https://github.com/piyopiyoex/atomlgfx/issues/28)
- [SPI handoff と物理タッチ](https://github.com/piyopiyoex/atomlgfx/issues/29)
- [メモリ・排他・長時間稼働](https://github.com/piyopiyoex/atomlgfx/issues/30)
- [Raspberry Pi 4・SHARP Brain など別の Nerves 構成](https://github.com/piyopiyoex/lovyangfx_elixir/issues/14)

これらは今回の統合完了を妨げる未完了項目ではなく、追加の品質向上・対応範囲拡大として追跡します。

## 参考

- [共通 API 仕様](api-compatibility.md)
- [AtomLGFX API ガイド](common-api-guide.md)
- [LovyanGFX Elixir API ガイド](https://github.com/piyopiyoex/lovyangfx_elixir/blob/main/docs/api-guide.md)
- [AtomLGFX 統合 PR #25](https://github.com/piyopiyoex/atomlgfx/pull/25)
- [LovyanGFX Elixir 統合 PR #13](https://github.com/piyopiyoex/lovyangfx_elixir/pull/13)
