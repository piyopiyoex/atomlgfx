# ADR 0001: Hex パッケージを基準としたリポジトリ構成

- 日付: 2026-12-08
- 状態: 採用

## 背景

AtomLGFX は Hex で公開する Elixir API と、ESP-IDF で AtomVM に組み込むネイティブコンポーネントからなる。従来はルートに `mix.exs` と `CMakeLists.txt` が並び、ソース、SDK 設定、依存、検査が複数の場所に分散していた。初めて利用する開発者には、どのビルドで何を作るのか分かりづらかった。

## 決定

- ルートを通常の Mix プロジェクトとし、`mix.exs`、`lib/`、`test/`、Hex の公開手順を維持する。
- ESP-IDF コンポーネントは `native/` に集約する。`CMakeLists.txt`、`sdkconfig.defaults`、`cmake/`、`include/`、`src/`、`third_party/`、`test/` を同じ境界に置く。
- AtomVM 本体は従来どおり別 checkout で構築する。`native/` はファームウェア全体ではなく、ファームウェアに組み込むコンポーネントである。
- ESP-IDF での登録名は `atomlgfx` とし、ディレクトリ名に依存させない。
- LovyanGFX は同じコミットを指す Git submodule として管理する。既存の submodule 名を維持し、配置だけを変更する。
- Elixir API、NIF 契約、Hex パッケージの公開対象、依存版、既存サンプルの挙動は変更しない。
- ファームウェアとアプリの書き込みは引き続き別工程とし、`justfile` を両方の入口にする。

## 検討した代替案

| 案 | 判断 |
| --- | --- |
| `elixir/` と `firmware/` に分離 | Mix のルート、Git 依存、公開手順を変える必要があるため採用しない |
| ネイティブと Elixir を別リポジトリにする | NIF 契約とバージョンの同期が複雑になるため採用しない |
| ルートを Mix、`native/` をコンポーネントとする | Hex の慣例と両ビルドの責務分離を両立するため採用する |

## 影響

`--component ./native` を標準の指定とする。旧ルートを指す同一 checkout のリンクだけは移行できる。別 checkout などへのリンクは自動で変更しない。初回の再構築では `--clean-platform` を指定し、古い CMake キャッシュを残さない。

今回の対象は Phase 1（配置とビルド経路の整理）である。Getting Started の教育的な再構成と最小サンプルの追加は別の段階で行う。検証範囲は [作業記録](../worklog/20261208-elixir-first-layout.md) を参照する。
