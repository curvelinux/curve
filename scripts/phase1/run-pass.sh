#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Run the stress-test builds for one verification pass, one disposable
# container per package (curve-phase1-PASS-PKG), sequentially.
#
#   run-pass.sh PASS IMAGE OUTDIR STRESS_SRC [PKG...]
#
#   PASS        shadow or removal
#   IMAGE       image to test (phase1-shadow or phase1)
#   OUTDIR      results go to OUTDIR/PASS/
#   STRESS_SRC  directory with the verified libarchive, curl and musl
#               tarballs (flat)
#   PKG         default: flex xz libffi libarchive curl musl; "-" runs only
#               the image checks
#
# Per-package status lines are appended to OUTDIR/PASS/status.txt.  Then the
# image checks (check-image.sh) run in one more container.  Resource limits
# come from scripts/config.sh.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
# shellcheck source=../config.sh source-path=SCRIPTDIR
. "$repo/scripts/config.sh"

[ $# -ge 4 ] || { echo "usage: run-pass.sh PASS IMAGE OUTDIR STRESS_SRC [PKG...]" >&2; exit 2; }
pass=$1 image=$2 outdir=$3 stress=$4
shift 4
[ $# -gt 0 ] || set -- flex xz libffi libarchive curl musl
# "-" as the only package name runs just the image checks.
[ "$1" != - ] || shift
mkdir -p "$outdir/$pass"
out=$(cd "$outdir/$pass" && pwd)
stress=$(cd "$stress" && pwd)

for pkg in "$@"; do
	mkdir -p "$out/$pkg"
	echo "$pkg running" >>"$out/status.txt"
	rc=0
	curve_podman run --rm --name "curve-phase1-$pass-$pkg" --network=none \
		-v "$here:/phase1:ro,Z" -v "$repo/scripts/trace:/trace:ro,Z" \
		-v curve-sources:/src-lfs:ro -v "$stress:/src-stress:ro,Z" \
		-v "$out/$pkg:/out:rw,Z" \
		-e "PKG=$pkg" -e "PASS=$pass" -e "JOBS=$JOBS" \
		"$image" nice -n "$CURVE_NICE" sh /phase1/pkg-inner.sh \
		>"$out/$pkg.log" 2>&1 || rc=$?
	echo "$pkg exit $rc" >>"$out/status.txt"
done

mkdir -p "$out/image"
rc=0
curve_podman run --rm --name "curve-phase1-$pass-image" --network=none \
	-v "$here:/phase1:ro,Z" -v curve-sources:/src-lfs:ro \
	-v "$out/image:/out:rw,Z" -e "PASS=$pass" -e "JOBS=$JOBS" \
	"$image" nice -n "$CURVE_NICE" sh /phase1/check-image.sh \
	>"$out/image.log" 2>&1 || rc=$?
echo "image-checks exit $rc" >>"$out/status.txt"
echo "done" >>"$out/status.txt"
