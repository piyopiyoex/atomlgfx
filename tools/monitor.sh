#!/bin/sh
# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

set -eu

port="${1:?Serial port is required}"
baud=115200

if command -v tio >/dev/null 2>&1; then
    echo 'Serial monitor: tio (exit: Ctrl+T, Q)' >&2
    exec tio -b "$baud" "$port"
elif command -v picocom >/dev/null 2>&1; then
    echo 'Serial monitor: picocom (exit: Ctrl+A, Ctrl+X)' >&2
    exec picocom -b "$baud" "$port"
elif command -v screen >/dev/null 2>&1; then
    echo 'Serial monitor: screen (exit: Ctrl+A, K, then confirm)' >&2
    exec screen "$port" "$baud"
elif command -v minicom >/dev/null 2>&1; then
    echo 'Serial monitor: minicom (exit: Ctrl+A, X, then confirm)' >&2
    exec minicom -D "$port" -b "$baud"
else
    echo 'No serial monitor found. Install tio, picocom, screen, or minicom.' >&2
    exit 1
fi
