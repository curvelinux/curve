#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Run the verification builds for one pass, one disposable container per
# package (curve-phase3v-PASS-PKG), sequentially.
#
#   run-pass.sh PASS IMAGE OUTDIR STRESS_SRC [PKG...]
#
#   PASS        baseline, shadow or removal
#   IMAGE       image to test: localhost/curve/base:phase2 for the baseline (GNU
#               tools only), phase3-shadow, phase3 (a "-dry" tag in dry runs)
#   OUTDIR      results go to OUTDIR/PASS/
#   STRESS_SRC  directory with the verified libarchive, curl and musl
#               tarballs (flat; libarchive-3.8.11.tar.xz, curl-8.23.0.tar.xz,
#               musl-1.2.6.tar.gz)
#   PKG         default: the 19 packages of the Phase 3 verification
#               (the six Phase 1 stress packages flex xz libffi libarchive curl
#               musl, p2-bzip2-patched, p2-automake-dist, and p3-coreutils-distro
#               p3-gcc-configure p3-bash p3-binutils p3-python p3-linux p3-perl
#               p3-m4 p3-gettext p3-autoconf p3-libtool); "-" runs only the
#               image checks
#
# Per-package status lines are appended to OUTDIR/PASS/status.txt.  Then the
# image checks (check-image.sh) run in one more container (not in the baseline
# pass), and in the removal pass check-removal.sh.  Resource limits come from
# scripts/config.sh.  compare-passes.sh summarises the result.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
# shellcheck source=../config.sh source-path=SCRIPTDIR
. "$repo/scripts/config.sh"

[ $# -ge 4 ] || { echo "usage: run-pass.sh PASS IMAGE OUTDIR STRESS_SRC [PKG...]" >&2; exit 2; }
pass=$1 image=$2 outdir=$3 stress=$4
shift 4
case $pass in baseline|shadow|removal) ;; *) echo "unknown pass $pass" >&2; exit 2 ;; esac
[ $# -gt 0 ] || set -- flex xz libffi libarchive curl musl p2-bzip2-patched p3-coreutils-distro p2-automake-dist \
	p3-gcc-configure p3-bash p3-binutils p3-python p3-linux p3-perl p3-m4 p3-gettext p3-autoconf p3-libtool
# "-" as the only package name runs just the image checks.
[ "$1" != - ] || shift
mkdir -p "$outdir/$pass"
out=$(cd "$outdir/$pass" && pwd)
stress=$(cd "$stress" && pwd)

for pkg in "$@"; do
	mkdir -p "$out/$pkg"
	echo "$pkg running" >>"$out/status.txt"
	rc=0
	curve_podman run --rm --name "curve-phase3v-$pass-$pkg" --network=none \
		-v "$here:/phase3:ro,Z" -v "$repo/scripts/phase2:/phase2:ro,Z" -v "$repo/scripts/phase1:/phase1:ro,Z" \
		-v "$repo/scripts/trace:/trace:ro,Z" \
		-v curve-sources:/src-lfs:ro -v "$stress:/src-stress:ro,Z" \
		-v "$out/$pkg:/out:rw,Z" \
		-e "PKG=$pkg" -e "PASS=$pass" -e "JOBS=$JOBS" \
		"$image" nice -n "$CURVE_NICE" sh /phase3/pkg-inner.sh \
		>"$out/$pkg.log" 2>&1 || rc=$?
	echo "$pkg exit $rc" >>"$out/status.txt"
done

# The image checks look for the Phase 3 tools; they make no sense for the
# baseline image.
if [ "$pass" = baseline ]; then
	echo "done" >>"$out/status.txt"
	exit 0
fi
mkdir -p "$out/image"
rc=0
curve_podman run --rm --name "curve-phase3v-$pass-image" --network=none \
	-v "$here:/phase3:ro,Z" -v curve-sources:/src-lfs:ro \
	-v "$out/image:/out:rw,Z" -e "PASS=$pass" -e "JOBS=$JOBS" -e LC_ALL=C.UTF-8 \
	"$image" nice -n "$CURVE_NICE" sh /phase3/check-image.sh \
	>"$out/image.log" 2>&1 || rc=$?
echo "image-checks exit $rc" >>"$out/status.txt"
if [ "$pass" = removal ]; then
	rc=0
	curve_podman run --rm --name "curve-phase3v-$pass-removal-check" --network=none \
		-v "$here:/phase3:ro,Z" -e LC_ALL=C.UTF-8 \
		"$image" nice -n "$CURVE_NICE" sh /phase3/check-removal.sh \
		>"$out/removal-check.txt" 2>&1 || rc=$?
	echo "removal-check exit $rc" >>"$out/status.txt"
fi
echo "done" >>"$out/status.txt"
