# 変更履歴

Hex パッケージには Elixir API が含まれます。LCD を動かす NIF は、同じバージョンの Git タグからカスタム AtomVM ファームウェアへ組み込みます。

## v0.3.0 - 2026-12-11

AtomLGFX の描画 API を追加・拡張したリリースです。

### API

- `AtomLGFX.init/0,1`、`render/1,2`、`display/0`、`close/0` による画面操作を追加。
- 画面サイズと回転の取得・設定を追加。
- 描画命令リストによる図形、文字、色、スプライト、RGB565 画像の操作を提供。
- スプライトの生成・削除、ターゲット切り替え、透過キー、回転・拡大縮小を描画命令から利用可能に。

### 描画とフォント

- 全8回転方向、色深度1/2/4/8/16/24-bit、座標変換・透過キーを確認する表示デモを追加。
- 日本語フォントの最小保証文字集合464文字と回帰チェックを追加。
- 高速スプライトリスト転送の RGB565 透過キーを RGB888 に変換する処理を修正。

### 検証

- ホスト ExUnit 140件成功。
- ESP32-S3 / ILI9488 で拡張表示デモ15ページと高速リストの NONE / BLACK / RED / GREEN KEY を目視確認。
- AtomVM import、native component 構成、REUSE ライセンス検査を確認。

カスタム AtomVM ファームウェアは Git タグ `v0.3.0` から構築してください。

## 未リリース

## 0.2.0

- MovingIcons を C++ / FreeRTOS で実装し、Elixir から NIF 経由で起動できるようにした。
- 50個のアイコンを継続描画する `moving_icons_native` サンプルを追加。
- ファームウェア構築の解説と GitHub Release 作成用コマンドを追加。

## 0.1.0

初回リリース。AtomVM から LovyanGFX を使うための Elixir API と ESP-IDF / NIF 部品を提供します。

- ハンドル不要の `AtomLGFX.LGFX` と、スプライト・タッチ・JPEG などを扱う `AtomLGFX` を提供。
- 直接描画とバイナリーバッチ、PSRAM スプライト、パレット、切り抜きに対応。
- LovyanGFX 1.3.0 を採用し、DMA 転送完了前のバッファ再利用・破棄を防止。
- ファームウェア構築スクリプト、Elixir サンプル、Getting Started を整備。