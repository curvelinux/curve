#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# The whole Phase 3 verification, from the sources to the comparison:
#
#   run-all.sh WORKDIR DLDIR STRESS_SRC [PKG...]
#
#   1. make-context.sh and build-images.sh: the shadow and removal images
#      (WORKDIR/ctx; tags phase3-shadow and phase3, plus CURVE_TAG_SUFFIX)
#   2. run-pass.sh baseline on localhost/curve/base:phase2 (GNU tools only),
#      unless the environment variable BASELINE names the directory of an
#      earlier baseline pass (layout of WORKDIR/results/baseline)
#   3. run-pass.sh removal and shadow
#   4. check-image.sh and check-removal.sh run inside run-pass.sh
#   5. compare-passes.sh WORKDIR/results, written to WORKDIR/compare.txt
#
# PKG defaults to the 19 packages of run-pass.sh.  DLDIR holds
# byacc-20260126.tgz; STRESS_SRC the libarchive, curl and musl tarballs.
# curio and credere are built from the commits of curio.rev and credere.rev
# (CURIO_REV and CREDERE_REV override them for dry runs, and
# CURVE_ALLOW_MISSING_APPLETS=1 lets a dry run continue without the applets
# the curio commit lacks).  The full run takes about two hours; start it
# detached (nohup) and read WORKDIR/progress.txt.  Resource limits come from
# scripts/config.sh.  Exit status: that of compare-passes.sh.
set -eu

here=$(cd "$(dirname "$0")" && pwd)

[ $# -ge 3 ] || { echo "usage: run-all.sh WORKDIR DLDIR STRESS_SRC [PKG...]" >&2; exit 2; }
work=$1 dl=$2 stress=$3
shift 3
mkdir -p "$work"
work=$(cd "$work" && pwd)
suffix=${CURVE_TAG_SUFFIX:-}
progress=$work/progress.txt
step() { printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M')" "$*" >>"$progress"; }

if [ ! -d "$work/ctx/src" ]; then
	rm -rf "$work/ctx"
	step "make-context"
	"$here/make-context.sh" "$work/ctx" "$dl" >"$work/make-context.log"
fi
step "build-images"
"$here/build-images.sh" "$work/ctx" "$dl" >"$work/build-images.log" 2>&1

res=$work/results
if [ -n "${BASELINE:-}" ]; then
	step "baseline: using $BASELINE"
else
	step "baseline"
	"$here/run-pass.sh" baseline localhost/curve/base:phase2 "$res" "$stress" "$@"
	BASELINE=$res/baseline
fi
step "removal"
"$here/run-pass.sh" removal "localhost/curve/base:phase3$suffix" "$res" "$stress" "$@"
step "shadow"
"$here/run-pass.sh" shadow "localhost/curve/base:phase3-shadow$suffix" "$res" "$stress" "$@"
step "compare"
rc=0
BASELINE=$BASELINE "$here/compare-passes.sh" "$res" >"$work/compare.txt" 2>&1 || rc=$?
step "done, compare-passes exit $rc"
exit "$rc"
