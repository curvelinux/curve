#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Run the comparison tests of scripts/phase2/tests against an image, one
# disposable container per test file (curve-phase2-compat-MODE-NAME).
#
#   run-compat.sh MODE IMAGE OUTDIR [FILE...]
#
#   MODE    gnu (baseline image: the tools on PATH are GNU) or p2 (shadow
#           image: the Phase 2 tools come first on PATH and the GNU tools in
#           /usr/bin are the reference)
#   IMAGE   localhost/curve/base:phase1 for gnu, phase2-shadow for p2
#   OUTDIR  results go to OUTDIR/MODE/NAME/ (results.tsv, failures.txt and
#           the captured outputs)
#   FILE    default: compat-tar compat-gzip compat-diff compat-patch
#
# compat-tar also runs a second time with C.UTF-8 as the locale and a UTF-8
# file name in the fixture (OUTDIR/MODE-u8/).  Test names in results.tsv are
# PASS or FAIL (exit status 0 or not, 8-second limit) or CAP (output
# captured for comparison with compare-compat.sh).  Resource limits come from
# scripts/config.sh.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
# shellcheck source=../config.sh source-path=SCRIPTDIR
. "$repo/scripts/config.sh"

[ $# -ge 3 ] || { echo "usage: run-compat.sh MODE IMAGE OUTDIR [FILE...]" >&2; exit 2; }
mode=$1 image=$2 outdir=$3
shift 3
[ $# -gt 0 ] || set -- compat-tar compat-gzip compat-diff compat-patch
mkdir -p "$outdir"
outdir=$(cd "$outdir" && pwd)

run() { # run LABEL FILE FX_UTF8 LOCALE
	label=$1 f=$2 fx=$3 loc=$4
	mkdir -p "$outdir/$label"
	rc=0
	# shellcheck disable=SC2086 # $locale is empty or one -e option pair
	curve_podman run --rm --name "curve-phase2-compat-$label-$f" --network=none \
		-v "$here/tests:/tests:ro,Z" -v "$outdir:/out:rw,Z" \
		-e "MODE=$mode" -e "OUT=/out/$label/$f" -e "FX_UTF8=$fx" $loc \
		"$image" nice -n "$CURVE_NICE" sh "/tests/$f.sh" \
		>"$outdir/$label/$f.log" 2>&1 || rc=$?
	echo "$label $f exit $rc" >>"$outdir/status.txt"
}

for f in "$@"; do
	run "$mode" "$f" 0 ""
done
for f in "$@"; do
	[ "$f" != compat-tar ] || run "$mode-u8" "$f" 1 "-e LC_ALL=C.UTF-8"
done
echo "done" >>"$outdir/status.txt"
