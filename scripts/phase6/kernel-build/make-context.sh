#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Assemble the build context for containers/Containerfile.kernel-build (Phase 6).
#
#   make-context.sh CTXDIR DLDIR
set -eu

here=$(cd "$(dirname "$0")" && pwd)

[ $# -eq 2 ] || { echo "usage: make-context.sh CTXDIR DLDIR" >&2; exit 2; }
ctx=$1
dl=$2
mkdir -p "$ctx"
[ -z "$(ls -A "$ctx")" ] || { echo "$ctx is not empty" >&2; exit 1; }
ctx=$(cd "$ctx" && pwd)

mkdir -p "$ctx/src" "$ctx/kbuild"
: >"$ctx/COMMITS.txt"

grep -v '^#' "$here/sources.list" | while read -r name sha _; do
	[ -n "$name" ] || continue
	[ -f "$dl/$name" ] || { echo "missing $dl/$name" >&2; exit 1; }
	got=$(sha256sum "$dl/$name" | cut -d' ' -f1)
	[ "$got" = "$sha" ] || { echo "checksum mismatch: $name ($got != $sha)" >&2; exit 1; }
	cp "$dl/$name" "$ctx/src/"
	printf '%s sha256 %s\n' "$name" "$got" >>"$ctx/COMMITS.txt"
done

for f in sources.list bison-shim.sh rsync-headers.sh build-tools.sh remove-prohibited.sh; do
	cp "$here/$f" "$ctx/kbuild/$f"
done
cat "$ctx/COMMITS.txt"
