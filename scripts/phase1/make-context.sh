#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Assemble the build context for containers/Containerfile.phase1.
#
#   make-context.sh CTXDIR MANDOC_DIR
#
# CTXDIR must not exist or must be empty.  MANDOC_DIR holds the downloaded
# mandoc-1.14.6.tar.gz and mandoc-1.14.6.sha256; the checksum is verified
# here.  The patches in scripts/phase3/patches/mandoc are copied next to it.
# Nothing from the download is executed.  The local repositories
# texforge, msgc and curio (siblings of this repository, or $CURVE_REPOS) are
# packed with "git archive" at their current HEAD: tracked files only, no
# .git directory.  CTXDIR/COMMITS.txt records the commit hashes.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
repos=${CURVE_REPOS:-$(cd "$repo/.." && pwd)}

[ $# -eq 2 ] || { echo "usage: make-context.sh CTXDIR MANDOC_DIR" >&2; exit 2; }
ctx=$1
mdir=$2
mkdir -p "$ctx"
[ -z "$(ls -A "$ctx")" ] || { echo "$ctx is not empty" >&2; exit 1; }
ctx=$(cd "$ctx" && pwd)

mkdir -p "$ctx/src" "$ctx/phase1"

# mandoc: verify the published checksum.
want=$(sed 's/.*= //' "$mdir/mandoc-1.14.6.sha256")
got=$(sha256sum "$mdir/mandoc-1.14.6.tar.gz" | cut -d' ' -f1)
[ "$want" = "$got" ] || { echo "mandoc checksum mismatch" >&2; exit 1; }
cp "$mdir/mandoc-1.14.6.tar.gz" "$mdir/mandoc-1.14.6.sha256" "$ctx/src/"
printf 'mandoc 1.14.6 sha256 %s\n' "$got" >"$ctx/COMMITS.txt"

# The patches that build-tools.sh applies to mandoc (scripts/phase3/patches).
mkdir -p "$ctx/src/mandoc-patches"
for p in "$repo"/scripts/phase3/patches/mandoc/*.patch; do
	cp "$p" "$ctx/src/mandoc-patches/"
	printf 'mandoc patch %s sha256 %s\n' "${p##*/}" "$(sha256sum "$p" | cut -d' ' -f1)" >>"$ctx/COMMITS.txt"
done

for r in texforge msgc curio; do
	git -C "$repos/$r" archive --format=tar --prefix="$r/" -o "$ctx/src/$r.tar" HEAD
	if tar -tf "$ctx/src/$r.tar" | grep -q -E '(^|/)\.git/'; then
		echo "$r archive contains forbidden files" >&2
		exit 1
	fi
	printf '%s %s\n' "$r" "$(git -C "$repos/$r" rev-parse HEAD)" >>"$ctx/COMMITS.txt"
done

cp "$here/build-tools.sh" "$here/remove-gnu.sh" "$ctx/phase1/"
cp -R "$here/manifests" "$ctx/phase1/manifests"
cat "$ctx/COMMITS.txt"
