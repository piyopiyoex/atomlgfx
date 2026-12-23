#!/bin/sh
# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
# SPDX-License-Identifier: Apache-2.0
set -eu

version=$(cat "$(dirname "$0")/esp-idf-version")
# 既存環境を確認し、利用できる場合は再インストールしない。
probe() {
    eim run 'idf.py --version' "$version" &&
        eim run 'xtensa-esp32s3-elf-gcc --version' "$version"
}
if probe; then
    printf 'Reusing ESP-IDF %s\n' "$version"
else
    eim install -i "$version" -t esp32s3
    probe
fi
eim select "$version"
