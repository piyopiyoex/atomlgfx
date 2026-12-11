#!/bin/sh
# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
# SPDX-License-Identifier: Apache-2.0
set -eu

repo=$(CDPATH='' cd -- "$(dirname -- "$0")/../.." && pwd -P)
cd "$repo"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' 0 HUP INT TERM
atomvm="$tmp/AtomVM"
components="$atomvm/src/platforms/esp32/components"
mkdir -p "$components" "$tmp/other"
link="$components/atomlgfx"

helper() {
    command=$1
    shift
    elixir tools/atomvm_esp32.exs "$command" --atomvm-dir "$atomvm" "$@"
}

reject() {
    if helper component-link --component ./native > "$tmp/rejected.log" 2>&1; then
        echo "Unexpected success: $1" >&2
        exit 1
    fi
    grep -F "$1" "$tmp/rejected.log"
}

# Fresh registration and the old root argument are idempotent.
helper component-link --component ./native
test "$(readlink "$link")" = "$repo/native"
test ! -e "$components/native"
helper component-link --component .
helper component-status --component ./native | grep -F 'linked to this component'
helper component-unlink --component ./native
test ! -L "$link"

# Migrate only the old link to this repository, not another checkout.
ln -s "$repo" "$link"
helper component-status --component ./native | grep -F 'legacy AtomLGFX root link'
helper component-link --component ./native
test "$(readlink "$link")" = "$repo/native"
helper component-unlink --component ./native
ln -s "$tmp/other" "$link"
reject 'points elsewhere'
test "$(readlink "$link")" = "$tmp/other"
rm "$link"
ln -s "$tmp/missing" "$link"
reject 'could not be resolved'
test "$(readlink "$link")" = "$tmp/missing"
rm "$link"
mkdir "$link"
reject 'not a symlink'
test -d "$link"
rmdir "$link"

# A duplicate registration is rejected without deleting it.
ln -s "$repo/native" "$components/native"
reject 'Duplicate AtomLGFX component symlink'
test -L "$components/native"
test ! -L "$link"
rm "$components/native"

# Generic components keep their basename.
helper component-link --component "$tmp/other"
test "$(readlink "$components/other")" = "$tmp/other"
helper component-unlink --component "$tmp/other"
test ! -L "$components/other"
echo 'AtomLGFX component link checks passed'
