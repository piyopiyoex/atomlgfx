#!/bin/sh
# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
# SPDX-License-Identifier: Apache-2.0
set -eu

version=$(cat "$(dirname "$0")/esp-idf-version")
# 既存環境を確認し、利用できる場合は再インストールしない。
check() {
    label=$1
    shift
    if output=$("$@" 2>&1); then
        printf '  %s: OK\n' "$label"
    else
        printf '  %s: FAILED\n%s\n' "$label" "$output" >&2
        return 1
    fi
}
probe() {
    check 'ESP-IDF' eim run 'idf.py --version' "$version" &&
        check 'ESP32-S3 toolchain' eim run 'xtensa-esp32s3-elf-gcc --version' "$version"
}
printf 'Checking ESP-IDF %s...\n' "$version"
if probe; then
    printf 'Reusing ESP-IDF %s\n' "$version"
else
    eim install -i "$version" -t esp32s3
    probe || exit 1
fi
check 'Selected ESP-IDF' eim select "$version"
