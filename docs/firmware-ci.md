# ファームウェアの CI 構築

## 目的

ホスト検査とは別に、実際の ESP32-S3 向け AtomVM firmware に AtomLGFX NIF をリンクする。 実機への書き込み、公開、画面表示の確認は行わない。

## 実行

GitHub Actions の Firmware build を手動実行する。native、構築補助スクリプト、submodule 設定、workflow の変更を含む PR でも実行する。

- runner: ubuntu-24.04
- EIM 0.23.3、ESP-IDF v5.5.4、Elixir 1.19.5 / OTP 28、固定 AtomVM と LovyanGFX submodule。
- EIM / fwup の配布ファイルは SHA256 を照合して導入する。
- 成功時の firmware は Actions artifact として 7 日間保管する。配布用リリースではない。
- 90 分の上限を設け、重複実行は取り消す。

ローカルでは既存の構築手順に従い、`ATOMLGFX_TARGET=esp32s3 just build-firmware` を実行する。

## 確認状況

workflow を追加した時点では CI 上の firmware 構築は未確認。実行結果、依存導入、所要時間、ディスク使用量を確認してから必須化を検討する。成功しても実機の起動、描画、タッチ、OTA は別途確認する。
