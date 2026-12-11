# リリース手順

AtomLGFX は Nerves の release PR / branch / tag の命名に合わせます。Hex で Elixir API を公開し、AtomVM NIF / firmware は同じ Git tag のソースから構築します。ファームウェア画像は配布しません。

## 命名規則

バージョンを `X.Y.Z` とした場合、次の名前をそろえます。

| 対象 | 形式 | 例 |
| --- | --- | --- |
| release branch | `rel-vX.Y.Z` | `rel-v0.3.0` |
| PR title | `vX.Y.Z release` | `v0.3.0 release` |
| release commit | `vX.Y.Z release` | `v0.3.0 release` |
| Git tag | `vX.Y.Z` | `v0.3.0` |
| GitHub Release title | `vX.Y.Z` | `v0.3.0` |
| CHANGELOG heading | `## vX.Y.Z - YYYY-MM-DD` | `## v0.3.0 - 2026-12-11` |

## Release PR の準備

1. `main` から `rel-vX.Y.Z` を作成します。
2. PR title を `vX.Y.Z release` にします。
3. `mix.exs` の `@version` と ExDoc の `source_ref`、`CHANGELOG.md` の見出し・内容をそろえます。
4. CI とレビューを通してから `main` に squash merge します。
5. tag は release branch ではなく、マージ後の `main` に作成します。

このリポジトリでは squash merge を使用します。release PR のマージ後、`main` の commit に tag を付けてください。

## 公開前の確認

```sh
just check
mix docs --warnings-as-errors
reuse lint --plain
mix hex.build --unpack --output /tmp/atomlgfx-package
mix hex.publish --dry-run --yes
mix hex.user whoami
```

- Hex package に Elixir API、利用ガイド、ライセンスが含まれ、native source や firmware build artifacts が含まれないことを確認します。
- 展開した package を新規 Mix アプリから `path:` で参照し、取得と compile を確認します。
- CI と [対応環境](docs/compatibility.md) の実機検証結果を確認します。native code を変更した場合は [検証手順](docs/testing.md) に従って再検証します。
- `mix hex.info atomlgfx` で package 名、`mix hex.user whoami` で公開先アカウントを確認します。

## Hex への公開

release PR を main に squash merge し、CI と実機検証を確認してから Hex に公開します。

```sh
mix hex.publish
```

Hex と HexDocs の公開を確認したら、Git tag と GitHub Release を作成します。

```sh
just release-notes 0.3.0
just release-check 0.3.0
just release-github 0.3.0
```

- `release-notes`: `CHANGELOG.md` からリリースノートを表示。
- `release-check`: version、Git、Hex、GitHub の状態を確認。
- `release-github`: 確認後、注釈付き Git tag を作成・push し、GitHub Release を公開。

GitHub CLI（`gh`）での認証が必要です（`gh auth login`）。既存の tag / Release は上書きしません。

## 公開後

- Hex package と HexDocs が対象バージョンで公開されていることを確認します。
- 同じ `vX.Y.Z` tag から custom AtomVM firmware を構築し、対応する Elixir app と組み合わせます。
- 別の Mix アプリから Hex package を取得し、compile と NIF 呼び出しを確認します。
- 実機で確認した構成と未検証の構成を README と CHANGELOG に反映します。