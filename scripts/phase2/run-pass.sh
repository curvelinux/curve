#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Run the stress-test builds for one verification pass, one disposable
# container per package (curve-phase2-PASS-PKG), sequentially.
#
#   run-pass.sh PASS IMAGE OUTDIR STRESS_SRC [PKG...]
#
#   PASS        baseline, shadow or removal
#   IMAGE       image to test (phase1 for the baseline, phase2-shadow, phase2)
#   OUTDIR      results go to OUTDIR/PASS/
#   STRESS_SRC  directory with the verified libarchive, curl and musl
#               tarballs (flat)
#   PKG         default: the six Phase 1 packages (flex xz libffi libarchive
#               curl musl) and the Phase 2 packages (p2-flex-dist
#               p2-bzip2-patched p2-coreutils-patched p2-libarchive-distcheck
#               p2-automake-dist p2-lfs-patches p2-extract-all p2-perl);
#               "-" runs only the image checks
#
# Per-package status lines are appended to OUTDIR/PASS/status.txt.  Then
# the image checks (check-image.sh) run in one more container (not in the
# baseline pass), and in the removal pass check-removal.sh.  Resource limits come from scripts/config.sh.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
# shellcheck source=../config.sh source-path=SCRIPTDIR
. "$repo/scripts/config.sh"

[ $# -ge 4 ] || { echo "usage: run-pass.sh PASS IMAGE OUTDIR STRESS_SRC [PKG...]" >&2; exit 2; }
pass=$1 image=$2 outdir=$3 stress=$4
shift 4
[ $# -gt 0 ] || set -- flex xz libffi libarchive curl musl p2-flex-dist p2-bzip2-patched \
	p2-coreutils-patched p2-libarchive-distcheck p2-automake-dist p2-lfs-patches p2-extract-all p2-perl
# "-" as the only package name runs just the image checks.
[ "$1" != - ] || shift
mkdir -p "$outdir/$pass"
out=$(cd "$outdir/$pass" && pwd)
stress=$(cd "$stress" && pwd)

for pkg in "$@"; do
	mkdir -p "$out/$pkg"
	echo "$pkg running" >>"$out/status.txt"
	rc=0
	curve_podman run --rm --name "curve-phase2-$pass-$pkg" --network=none \
		-v "$here:/phase2:ro,Z" -v "$repo/scripts/phase1:/phase1:ro,Z" \
		-v "$repo/scripts/trace:/trace:ro,Z" \
		-v curve-sources:/src-lfs:ro -v "$stress:/src-stress:ro,Z" \
		-v "$out/$pkg:/out:rw,Z" \
		-e "PKG=$pkg" -e "PASS=$pass" -e "JOBS=$JOBS" \
		"$image" nice -n "$CURVE_NICE" sh /phase2/pkg-inner.sh \
		>"$out/$pkg.log" 2>&1 || rc=$?
	echo "$pkg exit $rc" >>"$out/status.txt"
done

# The image checks look for the Phase 2 tools; they make no sense for the
# baseline image.
if [ "$pass" = baseline ]; then
	echo "done" >>"$out/status.txt"
	exit 0
fi
mkdir -p "$out/image"
rc=0
curve_podman run --rm --name "curve-phase2-$pass-image" --network=none \
	-v "$here:/phase2:ro,Z" -v curve-sources:/src-lfs:ro \
	-v "$out/image:/out:rw,Z" -e "PASS=$pass" -e "JOBS=$JOBS" -e LC_ALL=C.UTF-8 \
	"$image" nice -n "$CURVE_NICE" sh /phase2/check-image.sh \
	>"$out/image.log" 2>&1 || rc=$?
echo "image-checks exit $rc" >>"$out/status.txt"
if [ "$pass" = removal ]; then
	rc=0
	curve_podman run --rm --name "curve-phase2-$pass-removal-check" --network=none \
		-v "$here:/phase2:ro,Z" -e LC_ALL=C.UTF-8 \
		"$image" nice -n "$CURVE_NICE" sh /phase2/check-removal.sh \
		>"$out/removal-check.txt" 2>&1 || rc=$?
	echo "removal-check exit $rc" >>"$out/status.txt"
fi
echo "done" >>"$out/status.txt"
