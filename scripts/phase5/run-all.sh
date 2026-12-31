#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Full Phase 5 image build and multi-package toolchain verification driver:
#
#   run-all.sh WORKDIR DLDIR STRESS_SRC P5_SRC [PKG...]
set -eu

here=$(cd "$(dirname "$0")" && pwd)

[ $# -ge 4 ] || { echo "usage: run-all.sh WORKDIR DLDIR STRESS_SRC P5_SRC [PKG...]" >&2; exit 2; }
work=$1 dl=$2 stress=$3 p5src=$4
shift 4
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
step "removal"
"$here/run-pass.sh" removal "localhost/curve/base:phase5$suffix" "$res" "$stress" "$p5src" "$@"
step "shadow"
"$here/run-pass.sh" shadow "localhost/curve/base:phase5-shadow$suffix" "$res" "$stress" "$p5src" "$@"
step "compare"
rc=0
"$here/compare-passes.sh" "$res" >"$work/compare.txt" 2>&1 || rc=$?
step "done, compare-passes exit $rc"
exit "$rc"
