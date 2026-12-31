#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Assemble the build context for containers/Containerfile.phase2.
#
#   make-context.sh CTXDIR DLDIR
#
# CTXDIR must not exist or must be empty.  DLDIR holds the two downloaded
# source archives:
#
#   libarchive-3.8.11.tar.xz   release tarball of libarchive 3.8.11
#   chimerautils-v15.1.2.tar.gz  GitHub archive of the chimerautils tag
#                              v15.1.2 (FreeBSD 15.1 userland)
#
# Both SHA-256 values are checked here (and again by build-tools.sh); a
# mismatch stops the script.  Nothing from the archives is executed.
# CTXDIR/SOURCES.txt records name and checksum of each archive.
set -eu

here=$(cd "$(dirname "$0")" && pwd)

LIBARCHIVE=libarchive-3.8.11.tar.xz
LIBARCHIVE_SHA256=a3dc0872b1b39da34dc18ef1b944f0f11ffd37425d70ae04be679279f1cf43d2
CHIMERA=chimerautils-v15.1.2.tar.gz
CHIMERA_SHA256=b03e279e0e291968852094ec2946329ac450c863eda909bed0b8a2e1baf884fe

[ $# -eq 2 ] || { echo "usage: make-context.sh CTXDIR DLDIR" >&2; exit 2; }
ctx=$1
dl=$2
mkdir -p "$ctx"
[ -z "$(ls -A "$ctx")" ] || { echo "$ctx is not empty" >&2; exit 1; }
ctx=$(cd "$ctx" && pwd)

mkdir -p "$ctx/src" "$ctx/phase2"
: >"$ctx/SOURCES.txt"
for pair in "$LIBARCHIVE $LIBARCHIVE_SHA256" "$CHIMERA $CHIMERA_SHA256"; do
	# shellcheck disable=SC2086 # split into name and checksum
	set -- $pair
	[ -f "$dl/$1" ] || { echo "missing $dl/$1" >&2; exit 1; }
	got=$(sha256sum "$dl/$1" | cut -d' ' -f1)
	[ "$got" = "$2" ] || { echo "checksum mismatch: $1 ($got)" >&2; exit 1; }
	cp "$dl/$1" "$ctx/src/$1"
	printf '%s sha256 %s\n' "$1" "$got" >>"$ctx/SOURCES.txt"
done

cp "$here/build-tools.sh" "$here/remove-gnu.sh" "$here/chimerautils-meson.build" "$ctx/phase2/"
cp -R "$here/patches" "$ctx/phase2/patches"
cp -R "$here/manifests" "$ctx/phase2/manifests"
cat "$ctx/SOURCES.txt"
