#!/bin/sh
# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
# SPDX-License-Identifier: Apache-2.0
set -eu
cd "$(dirname "$0")/../.."
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
export PATH="$dir:$PATH" LOG="$dir/log" READY="$dir/ready"
version=$(cat tools/esp-idf-version)
cat > "$dir/eim" <<'MOCK'
#!/bin/sh
printf '%s\n' "$*" >> "$LOG"
case "$1" in
    run) printf "mock EIM diagnostic\n"; test -f "$READY" ;;
    install) test "${FAIL_INSTALL:-0}" = 0 && touch "$READY" ;;
    select) printf "mock selection diagnostic\n"; test -f "$READY" && test "${FAIL_SELECT:-0}" = 0 ;;
    *) exit 1 ;;
esac
MOCK
chmod +x "$dir/eim"
sh tools/setup_esp_idf.sh
grep -Fx "install -i $version -t esp32s3" "$LOG"
grep -Fx "select $version" "$LOG"
: > "$LOG"
sh tools/setup_esp_idf.sh > "$dir/output" 2>&1
grep -F 'ESP-IDF: OK' "$dir/output"
grep -F 'ESP32-S3 toolchain: OK' "$dir/output"
! grep -q 'mock .*diagnostic' "$dir/output" || exit 1
if FAIL_SELECT=1 sh tools/setup_esp_idf.sh > "$dir/output" 2>&1; then exit 1; fi
grep -F 'mock selection diagnostic' "$dir/output"
! grep -q '^install ' "$LOG" || exit 1
grep -Fx "run xtensa-esp32s3-elf-gcc --version $version" "$LOG"
rm "$READY"
: > "$LOG"
if FAIL_INSTALL=1 sh tools/setup_esp_idf.sh > "$dir/output" 2>&1; then exit 1; fi
grep -F "mock EIM diagnostic" "$dir/output"
! grep -q '^select ' "$LOG" || exit 1
printf 'setup-idf mock checks passed\n'
