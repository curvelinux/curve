#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Container side of run-pass.sh: build one stress-test package from source
# with the Phase 1 tools traced.  Mounts:
#
#   /phase1       scripts/phase1 (read-only)
#   /trace        scripts/trace (read-only)
#   /src-lfs      volume curve-sources (LFS 12.4 tarballs and md5sums)
#   /src-stress   verified libarchive, curl and musl tarballs
#   /out          result directory (read-write)
#
# Environment: PKG, PASS (shadow or removal), JOBS.
#
# Recipe contract (recipes/PKG.sh): sets src (lfs or stress), tarball, dir and
# phases, and defines a function for each phase.  Each phase runs in
# /work/DIR with output in /out/PKG.PHASE.out, the Phase 1 tool calls in
# /out/PKG.PHASE.tools.log and its exit status in /out/PKG.PHASE.rc.  A
# "check" phase never stops the run; any other failing phase does.
set -eu

: "${PKG:?}" "${PASS:?}" "${JOBS:?}"
WORK=/work
export WORK JOBS
out=/out
umask 022

# shellcheck source=/dev/null
. "/phase1/recipes/$PKG.sh"
: "${src:?}" "${tarball:?}" "${dir:?}" "${phases:?}"

mkdir -p "$WORK"
case $src in
lfs)
	(cd /src-lfs && grep "  $tarball\$" md5sums | md5sum -c -) >"$out/$PKG.source.txt"
	archive=/src-lfs/$tarball
	;;
stress)
	sha256sum "/src-stress/$tarball" >"$out/$PKG.source.txt"
	archive=/src-stress/$tarball
	;;
esac
tar -xf "$archive" -C "$WORK"

# PATH-mode wrappers: one log line per call, then exec of the first match on
# the image's PATH.  The resolved targets prove which tool a call reaches.
/trace/mkwrappers.sh -t /phase1/tools.list -l "$out/$PKG.default.tools.log" /opt/trace-bin \
	2>"$out/$PKG.wrappers.txt"
for w in /opt/trace-bin/*; do
	[ -f "$w" ] || continue
	case ${w##*/} in trace.log|manifest) continue ;; esac
	printf '%s\t%s\n' "${w##*/}" "$(sed -n 's/^exec "\(.*\)" "\$@"$/\1/p' "$w")"
done >"$out/$PKG.tool-paths.txt"
PATH=/opt/trace-bin:$PATH
CONFIG_SHELL=/bin/sh
export PATH CONFIG_SHELL

cd "$WORK/$dir"
fail=0
for phase in $phases; do
	TRACE_LOG=$out/$PKG.$phase.tools.log
	export TRACE_LOG
	: >"$TRACE_LOG"
	echo "== phase $phase" >&2
	rc=0
	if [ "$phase" = check ]; then
		timeout "${check_timeout:-1200}" sh -c ". /phase1/recipes/$PKG.sh; check" \
			>"$out/$PKG.$phase.out" 2>&1 || rc=$?
	else
		"$phase" >"$out/$PKG.$phase.out" 2>&1 || rc=$?
	fi
	echo "== phase $phase exit $rc" >&2
	echo "$rc" >"$out/$PKG.$phase.rc"
	if [ "$rc" -ne 0 ] && [ "$phase" != check ]; then
		fail=$rc
		break
	fi
done

# Installed files and generated translation catalogs.
if [ -d "$WORK/dest" ]; then
	(cd "$WORK/dest" && find . \( -type f -o -type l \) | sort) >"$out/$PKG.files"
fi
(cd "$WORK/$dir" && find . \( -name '*.gmo' -o -name '*.mo' \) -exec sha256sum {} + | sort -k2) \
	>"$out/$PKG.mo.sha256" 2>/dev/null || :
(cd "$WORK/$dir" && find . \( -name '*.info' -o -name '*.info-[0-9]*' \) -exec ls -l {} + ) \
	>"$out/$PKG.info.txt" 2>/dev/null || :
# Source-tree state needed by the report: info files and dir files built.
cat "$out"/"$PKG".*.tools.log | cut -f1 | sort | uniq -c | sort -rn >"$out/$PKG.tools.count"
echo "$fail" >"$out/$PKG.status"
exit "$fail"
