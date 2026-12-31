#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Assemble the build context for containers/Containerfile.phase5.
#
#   make-context.sh CTXDIR DLDIR
#
# CTXDIR must not exist or must be empty.  DLDIR holds the 15 verified Phase 5
# core .pkg.tar.zst packages and iproute2-6.16.0.tar.xz named in sources.list;
# every SHA-256 is verified here and again inside build-tools.sh.
set -eu

here=$(cd "$(dirname "$0")" && pwd)

[ $# -eq 2 ] || { echo "usage: make-context.sh CTXDIR DLDIR" >&2; exit 2; }
ctx=$1
dl=$2
mkdir -p "$ctx"
[ -z "$(ls -A "$ctx")" ] || { echo "$ctx is not empty" >&2; exit 1; }
ctx=$(cd "$ctx" && pwd)

mkdir -p "$ctx/src" "$ctx/phase5"
: >"$ctx/COMMITS.txt"
grep -v '^#' "$here/sources.list" | while read -r name sha _; do
	[ -n "$name" ] || continue
	[ -f "$dl/$name" ] || { echo "missing $dl/$name" >&2; exit 1; }
	got=$(sha256sum "$dl/$name" | cut -d' ' -f1)
	[ "$got" = "$sha" ] || { echo "checksum mismatch: $name ($got != $sha)" >&2; exit 1; }
	cp "$dl/$name" "$ctx/src/"
	printf '%s sha256 %s\n' "$name" "$got" >>"$ctx/COMMITS.txt"
done
[ -s "$ctx/COMMITS.txt" ] || { echo "empty sources.list" >&2; exit 1; }

cp "$here/build-tools.sh" "$here/remove-gnu.sh" "$here/sources.list" "$ctx/phase5/"
cp -R "$here/manifests" "$ctx/phase5/manifests"
cat "$ctx/COMMITS.txt"
