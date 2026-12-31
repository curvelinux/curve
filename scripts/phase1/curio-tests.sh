#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Build curio from its git archive and run its own test suite (make tests) in
# a disposable container of localhost/curve/base:phase0.  Only the "which"
# applet matters for Phase 1; the full result is recorded for reference.
#
#   curio-tests.sh CTXDIR OUTDIR
#
# Writes OUTDIR/curio-tests.log and OUTDIR/curio-tests.summary.  Resource
# limits come from scripts/config.sh.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
# shellcheck source=../config.sh source-path=SCRIPTDIR
. "$repo/scripts/config.sh"

[ $# -eq 2 ] || { echo "usage: curio-tests.sh CTXDIR OUTDIR" >&2; exit 2; }
ctx=$(cd "$1" && pwd)
mkdir -p "$2"
out=$(cd "$2" && pwd)

# shellcheck disable=SC2016 # expanded by the container shell
curve_podman run --rm --name curve-phase1-curio-tests --network=none \
	-v "$ctx/src:/src:ro,Z" -v "$out:/out:rw,Z" -e "JOBS=$JOBS" \
	localhost/curve/base:phase0 nice -n "$CURVE_NICE" sh -c '
	set -u
	mkdir /w && cd /w && tar -xf /src/curio.tar && cd curio
	make defconfig >/dev/null 2>&1
	make -j"$JOBS" >/out/curio-build.log 2>&1 || { echo "build failed" >/out/curio-tests.summary; exit 1; }
	rc=0
	make tests >/out/curio-tests.log 2>&1 || rc=$?
	{
		echo "make tests exit status: $rc"
		echo "PASS lines: $(grep -c "^PASS:" /out/curio-tests.log)"
		echo "FAIL lines: $(grep -c "^FAIL:" /out/curio-tests.log)"
		echo "SKIP lines: $(grep -c "^SKIP:" /out/curio-tests.log)"
		echo "failing tests:"
		grep "^FAIL:" /out/curio-tests.log | head -n 20
		echo "which tests:"
		grep -E "^(PASS|FAIL|SKIP): which" /out/curio-tests.log | head
	} >/out/curio-tests.summary
'
