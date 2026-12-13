# ファームウェアの CI 構築

## 目的

ホスト検査とは別に、実際の ESP32-S3 向け AtomVM firmware に AtomLGFX NIF をリンクする。実機への書き込み、公開、画面表示の確認は行わない。

## 実行

GitHub Actions の Firmware build を手動実行する。native、構築補助スクリプト、justfile、submodule 設定、workflow の変更を含む PR でも実行する。

- runner: ubuntu-24.04
- EIM 0.23.3、ESP-IDF v5.5.4、Elixir 1.19.5 / OTP 28、rebar3 3.25.1、固定 AtomVM と LovyanGFX submodule。
- EIM の配布ファイルは SHA256 を照合して導入する。rebar3 は setup-beam で導入し、PATH 上の実行ファイルを確認する。
- 成功時の firmware は Actions artifact として 7 日間保管する。配布用リリースではない。
- 90 分の上限を設け、重複実行は取り消す。

ローカルでは既存の構築手順に従い、`ATOMLGFX_TARGET=esp32s3 just build-firmware` を実行する。

## 確認状況

初回の [CI](https://github.com/piyopiyoex/atomlgfx/actions/runs/48871643840) では EIM / ESP-IDF の導入と選択に成功したが、AtomVM の PackBEAM 構築時に `rebar3 is required but was not found` で失敗した。Mix 内部用の Rebar とは別に、CMake が PATH 上で見つけられる rebar3 が必要なため、固定版を導入する設定を追加した。setup-just も通常 CI と同じ v4 に統一した。

修正後の [CI](https://github.com/piyopiyoex/atomlgfx/actions/runs/49110659967)（commit `f77924e91be40c13fab40d75829afc03acbf2cbb`）では rebar3 3.25.1 を PATH 上で確認し、ESP32-S3 firmware 構築と artifact の保存に成功した。[通常 CI](https://github.com/piyopiyoex/atomlgfx/actions/runs/49110659996) も成功した。

| 項目 | 結果 |
| --- | --- |
| AtomVM | `e2cacc998f455ad66b1aa9e6391f7b32928cc38d` |
| 構築時間（EIM / ESP-IDF 導入を除く） | 4 分 35.570 秒 |
| runner のディスク使用量 | 65 GiB から 66 GiB、空き約 80 GiB（df -h の丸め値） |
| firmware binary | 0x1b5800 bytes |
| 最小 app partition | 0x1c0000 bytes |
| app partition 空き | 0xa800 bytes（約 2.3%） |
| artifact | 1,049,415 bytes（ID 16675027052、7 日間保管） |

上流 AtomVM のビルド警告は出力されたが、構築は成功した。app partition の余裕が少ないため、今後の依存更新時にサイズの増加を確認する。今回の変更では partition 構成を変更しない。通常 CI とは独立した補助検査として運用する。成果物は検証用の一部ファイルであり、そのまま書き込める完全なイメージではない。成功しても実機の起動、描画、タッチ、OTA は別途確認する。
