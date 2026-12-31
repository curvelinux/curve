#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Assemble the build context for containers/Containerfile.phase3.
#
#   make-context.sh CTXDIR DLDIR
#
# CTXDIR must not exist or must be empty.  DLDIR holds the downloaded
# byacc-20260126.tgz (its SHA-256 is checked here and again by
# build-credere.sh).  The local repositories curio and credere (siblings of
# this repository, or $CURVE_REPOS) are packed with "git archive" at the
# commit in scripts/phase3/curio.rev and scripts/phase3/credere.rev: tracked
# files only, no .git directory, and the working tree is not read.  The
# environment variables CURIO_REV and CREDERE_REV override the pin files (a
# commit id, tag or branch; used for dry runs).  With
# CURVE_ALLOW_MISSING_APPLETS=1 the build does not stop when that curio commit
# lacks an applet that programs.list names (dry runs only).  CTXDIR/COMMITS.txt records
# the commit ids and archive checksums.  Nothing from the archives is
# executed.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
repos=${CURVE_REPOS:-$(cd "$repo/.." && pwd)}

BYACC=byacc-20260126.tgz
BYACC_SHA256=b618c5fb44c2f5f048843db90f7d1b24f78f47b07913c8c7ba8c942d3eb24b00

# pin FILE: the commit id of a pin file.
pin() { grep -v '^#' "$1" | head -n 1; }

[ $# -eq 2 ] || { echo "usage: make-context.sh CTXDIR DLDIR" >&2; exit 2; }
ctx=$1
dl=$2
mkdir -p "$ctx"
[ -z "$(ls -A "$ctx")" ] || { echo "$ctx is not empty" >&2; exit 1; }
ctx=$(cd "$ctx" && pwd)

[ -f "$dl/$BYACC" ] || { echo "missing $dl/$BYACC" >&2; exit 1; }
got=$(sha256sum "$dl/$BYACC" | cut -d' ' -f1)
[ "$got" = "$BYACC_SHA256" ] || { echo "checksum mismatch: $BYACC ($got)" >&2; exit 1; }

mkdir -p "$ctx/src" "$ctx/phase3"
cp "$dl/$BYACC" "$ctx/src/"
printf '%s sha256 %s\n' "$BYACC" "$got" >"$ctx/COMMITS.txt"

curio_rev=$(git -C "$repos/curio" rev-parse --verify "${CURIO_REV:-$(pin "$here/curio.rev")}^{commit}")
credere_rev=$(git -C "$repos/credere" rev-parse --verify "${CREDERE_REV:-$(pin "$here/credere.rev")}^{commit}")
# The output path is absolute: git runs in the repository.
git -C "$repos/curio" archive --format=tar.gz --prefix=curio/ -o "$ctx/src/curio.tar.gz" "$curio_rev"
git -C "$repos/credere" archive --format=tar.gz --prefix=credere/ -o "$ctx/src/credere.tar.gz" "$credere_rev"
for r in curio credere; do
	if gzip -dc "$ctx/src/$r.tar.gz" | tar -tf - | grep -q -E '(^|/)\.git/'; then
		echo "$r archive contains forbidden files" >&2
		exit 1
	fi
	printf '%s %s archive sha256 %s\n' "$r" "$(if [ $r = curio ]; then echo "$curio_rev"; else echo "$credere_rev"; fi)" \
		"$(sha256sum "$ctx/src/$r.tar.gz" | cut -d' ' -f1)" >>"$ctx/COMMITS.txt"
done
printf 'CURIO_REV=%s\nCREDERE_REV=%s\n' "$curio_rev" "$credere_rev" >"$ctx/phase3/revs"
if [ "${CURVE_ALLOW_MISSING_APPLETS:-}" = 1 ]; then
	echo 'ALLOW_MISSING_APPLETS=1' >>"$ctx/phase3/revs"
fi

cp "$here/build-tools.sh" "$here/build-credere.sh" "$here/check-credere.sh" "$here/remove-gnu.sh" \
	"$here/programs.list" "$ctx/phase3/"
cp -R "$here/manifests" "$ctx/phase3/manifests"
cat "$ctx/COMMITS.txt"
