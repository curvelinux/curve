#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Container side of run-pass.sh: build one package from source with the
# tools traced, for the Phase 4 verification (oksh as /bin/sh, bash removed).
# Derived from scripts/phase3/pkg-inner.sh.  Mounts:
#
#   /phase4       scripts/phase4 (read-only; recipes, if any)
#   /phase3       scripts/phase3 (read-only; recipes, programs.list)
#   /phase2       scripts/phase2 (read-only; recipes and tools.list)
#   /phase1       scripts/phase1 (read-only; recipes and tools.list)
#   /trace        scripts/trace (read-only)
#   /src-lfs      volume curve-sources (LFS 12.4 tarballs, patches, md5sums)
#   /src-stress   verified libarchive, curl and lovelibc tarballs
#   /out          result directory (read-write)
#
# Environment: PKG, PASS (baseline, shadow or removal), JOBS.  SOURCE_DATE_EPOCH
# is fixed (below) so that man pages and other files that carry a date are the
# same in every pass, whatever the day it runs.
#
#   baseline   localhost/curve/base:phase3: bash is /bin/sh
#   shadow     phase4-shadow: oksh is /bin/sh, bash is installed
#   removal    phase4: oksh is /bin/sh, bash is not installed
#
# Recipe contract: as in scripts/phase2/pkg-inner.sh (recipes/PKG.sh in
# /phase4, /phase3, /phase2 or /phase1; src, tarball, dir, phases and a
# function per phase).  The Phase 4 verification needs no recipe of its own: the
# recipes of Phase 1 to 3 run unchanged.  Per phase: /out/PKG.PHASE.out,
# .tools.log and .rc.
#
# Results beyond those of Phase 2:
#
#   /out/PKG.hashes   SHA-256 and path of every file the install phase put
#                     into /work/dest, and "L path target" for symlinks, sorted
#                     by path.  The digests come from Python's hashlib, not
#                     from the tools under test.  compare-passes.sh compares
#                     them with the baseline pass.
#   /out/PKG.shell    what /bin/sh and bash were in this pass
#
# Tracing:
#   * PATH wrappers (scripts/trace/mkwrappers.sh) log every call of the tools
#     in the tool lists and of the names in programs.list.  In the shadow and
#     removal passes the wrappers write with the printf program (oksh has no
#     printf builtin; mkwrappers.sh -P).
#   * Shadow pass: bash is moved to /opt/gnu-orig; at /usr/bin/bash a tripwire
#     writes one line to /out/PKG.gnu-tripwire.log and runs the real bash with the same argv, so
#     a call of bash by any name that resolves to /usr/bin/bash is recorded.
#   * Removal pass: bash does not exist, and nothing stands in for it: a
#     configure script that looks for bash must not find a stub.  A build that
#     needs bash fails.
#
# The locale is C.UTF-8 (D10; also what bsdtar needs).
set -eu

: "${PKG:?}" "${PASS:?}" "${JOBS:?}"
WORK=/work
export WORK JOBS
LC_ALL=C.UTF-8
export LC_ALL
# Pages of curl and binutils carry the date of the build (UTC); a pass that
# crosses midnight differed from the baseline for that reason.
SOURCE_DATE_EPOCH=1767225600
export SOURCE_DATE_EPOCH
out=/out
umask 022

recipe=
for d in /phase4/recipes /phase3/recipes /phase2/recipes /phase1/recipes; do
	if [ -f "$d/$PKG.sh" ]; then recipe=$d/$PKG.sh; break; fi
done
[ -n "$recipe" ] || { echo "no recipe for $PKG" >&2; exit 2; }
# shellcheck source=/dev/null
. "$recipe"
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

# What the shell is in this pass.
{
	echo "pass $PASS"
	echo "/bin/sh -> $(readlink -f /bin/sh)"
	if [ -e /usr/bin/bash ] || [ -L /usr/bin/bash ]; then
		echo "/usr/bin/bash present"
	else
		echo "/usr/bin/bash absent"
	fi
} >"$out/$PKG.shell"
case $PASS in
baseline) [ "$(readlink -f /bin/sh)" = /usr/bin/bash ] || { echo "baseline: /bin/sh is not bash" >&2; exit 2; } ;;
shadow|removal) [ "$(readlink -f /bin/sh)" = /opt/curve/bin/oksh ] || { echo "$PASS: /bin/sh is not oksh" >&2; exit 2; } ;;
esac

# Shadow pass: a tripwire on bash, a small program that logs the call and runs
# the real bash with the same argv (a shell script would change argv[0]).
if [ "$PASS" = shadow ]; then
	mkdir -p /opt/gnu-orig
	mv /usr/bin/bash /opt/gnu-orig/bash
	gcc -O2 -o /usr/bin/bash /phase4/tests/bash-tripwire.c
	chmod 755 /usr/bin/bash
fi

# Removal pass: bash must be absent.
if [ "$PASS" = removal ]; then
	[ ! -e /usr/bin/bash ] && [ ! -L /usr/bin/bash ] || { echo "removal: bash is installed" >&2; exit 2; }
fi

# PATH-mode wrappers: one log line per call, then exec of the first match on
# the image's PATH.  The resolved targets prove which tool a call reaches.
{
	cat /phase1/tools.list /phase2/tools.list
	awk '$0 !~ /^#/ && NF { print $1 }' /phase3/programs.list
} >/tmp/tools.all
wropt=
[ "$PASS" = baseline ] || wropt=-P
# shellcheck disable=SC2086 # wropt is empty or one option
/trace/mkwrappers.sh $wropt -t /tmp/tools.all -l "$out/$PKG.default.tools.log" /opt/trace-bin \
	2>"$out/$PKG.wrappers.txt"
for w in /opt/trace-bin/*; do
	[ -f "$w" ] || continue
	case ${w##*/} in trace.log|manifest) continue ;; esac
	printf '%s\t%s\n' "${w##*/}" "$(sed -n 's/^exec "\(.*\)" "\$@"$/\1/p' "$w")"
done >"$out/$PKG.tool-paths.txt"
PATH=/opt/trace-bin:$PATH
CONFIG_SHELL=/bin/sh
export PATH CONFIG_SHELL
TRIP_LOG=$out/$PKG.gnu-tripwire.log
export TRIP_LOG
: >"$TRIP_LOG"

cd "$WORK/$dir"
fail=0
for phase in $phases; do
	TRACE_LOG=$out/$PKG.$phase.tools.log
	export TRACE_LOG
	: >"$TRACE_LOG"
	echo "== phase $phase" >&2
	rc=0
	if [ "$phase" = check ]; then
		timeout "${check_timeout:-1200}" sh -c ". $recipe; check" \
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

# Installed files and their digests.
if [ -d "$WORK/dest" ]; then
	(cd "$WORK/dest" && find . \( -type f -o -type l \) | sort) >"$out/$PKG.files"
	python3 - "$WORK/dest" >"$out/$PKG.hashes" <<'PY'
import hashlib
import os
import sys

root = sys.argv[1]
rows = []
for d, _, fs in os.walk(root):
    for f in fs:
        p = os.path.join(d, f)
        rel = os.path.relpath(p, root)
        if os.path.islink(p):
            rows.append((rel, "L " + rel + " " + os.readlink(p)))
        else:
            with open(p, "rb") as fh:
                h = hashlib.sha256(fh.read()).hexdigest()
            rows.append((rel, h + " " + rel))
for _, line in sorted(rows):
    print(line)
PY
fi
# Calls per tool over all phases.
cat "$out"/"$PKG".*.tools.log | cut -f1 | sort | uniq -c | sort -rn >"$out/$PKG.tools.count"
echo "$fail" >"$out/$PKG.status"
exit "$fail"
