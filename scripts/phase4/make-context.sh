#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Assemble the build context for containers/Containerfile.phase4.
#
#   make-context.sh CTXDIR DLDIR
#
# CTXDIR must not exist or must be empty.  DLDIR holds the downloaded oksh
# archive named in sources.list; its SHA-256 is checked here and again by
# build-tools.sh.  The runit, skalibs and mdevd archives of sources.list are
# not part of the image build (run-init.sh uses them) and are not copied.
# CTXDIR/COMMITS.txt records the archive digests.  Nothing from the archive is
# executed.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)

[ $# -eq 2 ] || { echo "usage: make-context.sh CTXDIR DLDIR" >&2; exit 2; }
ctx=$1
dl=$2
mkdir -p "$ctx"
[ -z "$(ls -A "$ctx")" ] || { echo "$ctx is not empty" >&2; exit 1; }
ctx=$(cd "$ctx" && pwd)

mkdir -p "$ctx/src" "$ctx/phase4"
: >"$ctx/COMMITS.txt"
grep -v '^#' "$here/sources.list" | while read -r name sha _; do
	case $name in
	oksh-*.tar.gz|*.pkg.tar.zst|ca-bundle-*|license-policy.conf) ;;
	*) continue ;;
	esac
	[ -f "$dl/$name" ] || { echo "missing $dl/$name" >&2; exit 1; }
	got=$(sha256sum "$dl/$name" | cut -d' ' -f1)
	[ "$got" = "$sha" ] || { echo "checksum mismatch: $name ($got)" >&2; exit 1; }
	cp "$dl/$name" "$ctx/src/"
	printf '%s sha256 %s\n' "$name" "$got" >>"$ctx/COMMITS.txt"
done
[ -s "$ctx/COMMITS.txt" ] || { echo "no oksh archive in sources.list" >&2; exit 1; }

curio_rev=$(tr -d ' \t\r\n' <"$here/curio.rev")
[ -n "$curio_rev" ] || { echo "empty curio.rev" >&2; exit 1; }
git -C "$repo/../curio" archive --format=tar.gz --prefix=curio/ "$curio_rev" >"$ctx/src/curio.tar.gz"
printf 'curio %s sha256 %s\n' "$curio_rev" "$(sha256sum "$ctx/src/curio.tar.gz" | cut -d' ' -f1)" >>"$ctx/COMMITS.txt"

cp "$here/build-tools.sh" "$here/remove-bash.sh" "$here/remove-init.sh" \
	"$here/sources.list" "$here/curio.rev" "$ctx/phase4/"
cp -R "$here/patches" "$ctx/phase4/patches"
cp -R "$here/manifests" "$ctx/phase4/manifests"
cat "$ctx/COMMITS.txt"
