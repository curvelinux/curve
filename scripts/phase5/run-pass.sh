#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Run the Phase 5 verification builds for one pass (shadow or removal), one
# disposable container per package (curve-p5v-PASS-PKG), sequentially, followed
# by check-image.sh, check-removal.sh (removal pass), and Phase 4 image checks.
#
#   run-pass.sh PASS IMAGE OUTDIR STRESS_SRC P5_SRC [PKG...]
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
# shellcheck source=../config.sh source-path=SCRIPTDIR
. "$repo/scripts/config.sh"

[ $# -ge 5 ] || { echo "usage: run-pass.sh PASS IMAGE OUTDIR STRESS_SRC P5_SRC [PKG...]" >&2; exit 2; }
pass=$1 image=$2 outdir=$3 stress=$4 p5src=$5
shift 5
case $pass in shadow|removal) ;; *) echo "unknown pass $pass" >&2; exit 2 ;; esac

full=0
if [ $# -eq 0 ]; then
	full=1
	set -- \
		lovelibc repoc curio credere plugd oksh texforge msgc mandoc \
		byacc om4 flex samurai slibtool bmake libelf \
		xz p2-bzip2-patched libffi libarchive curl cxx-cmake
fi
[ "$1" != - ] || shift

mkdir -p "$outdir/$pass"
status_file="$outdir/$pass/status.txt"
if [ "$full" -eq 1 ] || [ ! -f "$status_file" ]; then
	: >"$status_file"
fi

record_status() {
	key=$1 val=$2
	if [ -f "$status_file" ]; then
		grep -v "^$key exit " "$status_file" >"$status_file.tmp" || true
		mv "$status_file.tmp" "$status_file"
	fi
	printf '%s exit %s\n' "$key" "$val" >>"$status_file"
}

for pkg in "$@"; do
	pout="$outdir/$pass/$pkg"
	rm -rf "$pout"
	mkdir -p "$pout"
	cname="curve-p5v-$pass-$pkg"
	podman rm -f "$cname" >/dev/null 2>&1 || true
	rc=0
	curve_podman run --rm --name "$cname" --network=none \
		-e "PKG=$pkg" -e "PASS=$pass" -e "JOBS=$JOBS" \
		-v "$repo/scripts/phase5:/phase5:ro" \
		-v "$repo/scripts/phase4:/phase4:ro" \
		-v "$repo/scripts/phase3:/phase3:ro" \
		-v "$repo/scripts/phase2:/phase2:ro" \
		-v "$repo/scripts/phase1:/phase1:ro" \
		-v "$repo/scripts/trace:/trace:ro" \
		-v "curve-sources:/src-lfs:ro" \
		-v "$stress:/src-stress:ro" \
		-v "$p5src:/src-p5:ro" \
		-v "$pout:/out:rw,Z" \
		"$image" \
		nice -n "$CURVE_NICE" sh /phase5/pkg-inner.sh || rc=$?
	record_status "$pkg" "$rc"
done

mkdir -p "$outdir/$pass/image"
rc=0
curve_podman run --rm --name "curve-p5v-$pass-imgchk" --network=none \
	-e "PASS=$pass" -e "LC_ALL=C.UTF-8" \
	-v "$repo/scripts/phase5:/phase5:ro" \
	"$image" \
	nice -n "$CURVE_NICE" sh /phase5/check-image.sh \
	>"$outdir/$pass/image/check-image.txt" 2>&1 || rc=$?
record_status "image-checks" "$rc"

if [ "$pass" = removal ]; then
	rc=0
	curve_podman run --rm --name "curve-p5v-$pass-remchk" --network=none \
		-e "LC_ALL=C.UTF-8" \
		-v "$repo/scripts/phase5:/phase5:ro" \
		"$image" \
		nice -n "$CURVE_NICE" sh /phase5/check-removal.sh /phase5 \
		>"$outdir/$pass/image/check-removal.txt" 2>&1 || rc=$?
	record_status "removal-check" "$rc"

	rc=0
	curve_podman run --rm --name "curve-p5v-$pass-p4chk" --network=none \
		-e "PASS=removal" -e "LC_ALL=C.UTF-8" \
		-v "$repo/scripts:/repo-scripts:ro" \
		-v "$repo/scripts/phase4:/phase4:ro" \
		-v "$outdir/$pass/image:/out:rw,Z" \
		"$image" \
		nice -n "$CURVE_NICE" sh /phase4/check-image.sh \
		>"$outdir/$pass/image/phase4-check-image.txt" 2>&1 || rc=$?
	record_status "phase4-image-checks" "$rc"
fi
