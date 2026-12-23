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
    run) test -f "$READY" ;;
    install) test "${FAIL_INSTALL:-0}" = 0 && touch "$READY" ;;
    select) test -f "$READY" ;;
    *) exit 1 ;;
esac
MOCK
chmod +x "$dir/eim"
sh tools/setup_esp_idf.sh
grep -Fx "install -i $version -t esp32s3" "$LOG"
grep -Fx "select $version" "$LOG"
: > "$LOG"
sh tools/setup_esp_idf.sh
! grep -q '^install ' "$LOG" || exit 1
grep -Fx "run xtensa-esp32s3-elf-gcc --version $version" "$LOG"
rm "$READY"
: > "$LOG"
if FAIL_INSTALL=1 sh tools/setup_esp_idf.sh; then exit 1; fi
! grep -q '^select ' "$LOG" || exit 1
printf 'setup-idf mock checks passed\n'
