#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Run the Phase 3 comparison cases: each case runs once with the GNU tools
# and once with the candidate tools, and stdout, stderr and the exit status
# are compared.
#
#   run-compat.sh CURIO_BINARY OUTDIR [IMAGE]
#
# CURIO_BINARY  the curio binary to test (built in a container, never run
#               on the host)
# OUTDIR        receives NAME.jsonl (one result per case) and NAME.summary
# IMAGE         default localhost/curve/base:phase2-shadow (GNU in /usr/bin)
#
# Environment: NAME (default compat), CASEFILES (default all cases),
# ONLY (one tool), CASE_TIMEOUT (seconds, default 30), CASE_LC_ALL (the
# locale of every case: C, the default, C.UTF-8, or UNSET for none), FALLBACK
# (1: the candidate path ends in /usr/bin:/usr/sbin:/bin, so that tools that
# are not under test come from the image's GNU programs; default 0, where the
# candidate path holds only curio and the non-replaced tools).
set -eu
[ $# -ge 2 ] || { echo "usage: run-compat.sh CURIO_BINARY OUTDIR [IMAGE]" >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
bin=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
out=$2; image=${3:-localhost/curve/base:phase2-shadow}
name=${NAME:-compat}
mkdir -p "$out"; out=$(cd "$out" && pwd)
rc=0
curpath=/p3/cur:/p3/rest
[ "${FALLBACK:-0}" = 1 ] && curpath=/p3/cur:/p3/rest:/usr/bin:/usr/sbin:/bin
podman run --rm --name "curve-phase3-compat-$name" \
	--cpus=8 --memory=12g --memory-swap=12g --network=none \
	-v "$here:/h:ro,Z" -v "$here/cases:/p3/cases:ro,Z" -v "$bin:/curio:ro,Z" -v "$out:/res:rw,Z" \
	-e ONLY="${ONLY:-}" -e CASE_TIMEOUT="${CASE_TIMEOUT:-30}" \
	-e CURPATH="${CURPATH:-$curpath}" \
	-e CASEFILES="${CASEFILES:-/h/cases/*.t}" -e CASE_LC_ALL="${CASE_LC_ALL:-C}" -e LC_ALL=C.UTF-8 \
	"$image" sh -c "sh /h/compat-setup.sh /curio /h/replaced.txt &&
		nice -n 19 python3 /h/compat.py /res/$name.jsonl \$CASEFILES" \
	>"$out/$name.summary" 2>&1 || rc=$?
echo "exit $rc" >>"$out/$name.summary"
exit "$rc"
