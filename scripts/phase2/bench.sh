#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Single-run timings of the GNU and the Phase 2 tools on one corpus (the
# binutils 2.45 source tree from the LFS tarballs), in one container of the
# shadow image, where both sets are installed.  The numbers are indicative
# only: one run each, on a host that is shared with other work.
#
#   bench.sh IMAGE OUTFILE
#
# IMAGE is localhost/curve/base:phase2-shadow.  The GNU tools are run by
# absolute path (/usr/bin/NAME), the Phase 2 tools as /opt/curve/bin/NAME.
# Resource limits come from scripts/config.sh.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
# shellcheck source=../config.sh source-path=SCRIPTDIR
. "$repo/scripts/config.sh"

[ $# -eq 2 ] || { echo "usage: bench.sh IMAGE OUTFILE" >&2; exit 2; }
image=$1
outfile=$2
mkdir -p "$(dirname "$outfile")"
outdir=$(cd "$(dirname "$outfile")" && pwd)

# shellcheck disable=SC2016 # expanded by the container shell
curve_podman run --rm --name curve-phase2-bench --network=none \
	-v curve-sources:/sources:ro -v "$outdir:/out:rw,Z" -e LC_ALL=C.UTF-8 \
	"$image" nice -n "$CURVE_NICE" sh -c '
G=/usr/bin
P=/opt/curve/bin
mkdir -p /work && cd /work
$G/tar -xf /sources/binutils-2.45.tar.xz -C /work
$G/tar -cf corpus.tar binutils-2.45
ls -l corpus.tar | awk "{print \"corpus bytes:\", \$5}"
t() { # t LABEL CMD...
	l=$1; shift
	s=$(date +%s.%N); "$@" >/work/out.bin 2>/dev/null; e=$(date +%s.%N)
	printf "%-34s %7.2fs %12s bytes\n" "$l" "$(echo "$e - $s" | bc)" "$(stat -c %s /work/out.bin)"
}
for lvl in 6 9; do
	t "GNU gzip -$lvl -c" $G/gzip -$lvl -c corpus.tar
	t "FreeBSD gzip -$lvl -c" $P/gzip -$lvl -c corpus.tar
done
$G/gzip -6 -c corpus.tar >c.gz
t "GNU gzip -dc" $G/gzip -dc c.gz
t "FreeBSD gzip -dc" $P/gzip -dc c.gz
t "GNU tar -cf -" $G/tar -cf - binutils-2.45
t "bsdtar -cf -" $P/tar -cf - binutils-2.45
t "GNU tar -tf" $G/tar -tf corpus.tar
t "bsdtar -tf" $P/tar -tf corpus.tar
rm -rf binutils-2.45
t "GNU tar -xf" $G/tar -xf corpus.tar -C /work
rm -rf binutils-2.45
t "bsdtar -xf" $P/tar -xf corpus.tar -C /work
mkdir copy && $G/tar -xf corpus.tar -C copy
t "GNU diff -rq (trees equal)" $G/diff -rq binutils-2.45 copy/binutils-2.45
t "FreeBSD diff -rq (trees equal)" $P/diff -rq binutils-2.45 copy/binutils-2.45
cp corpus.tar corpus2.tar
t "GNU cmp (files equal)" $G/cmp corpus.tar corpus2.tar
t "FreeBSD cmp (files equal)" $P/cmp corpus.tar corpus2.tar
echo
echo "compressed bytes (gzip -n):"
for l in 6 9; do
	for g in $G $P; do printf "%-18s -%s %s\n" "$g/gzip" $l "$($g/gzip -n -$l -c corpus.tar | sha256sum | cut -c1-16)  $($g/gzip -n -$l -c corpus.tar | wc -c)"; done
done
' >"$outfile" 2>&1
