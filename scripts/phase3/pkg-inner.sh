#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Container side of run-pass.sh: build one package from source with the
# Phase 3 tools traced.  Derived from scripts/phase2/pkg-inner.sh.  Mounts:
#
#   /phase3       scripts/phase3 (read-only; recipes, programs.list)
#   /phase2       scripts/phase2 (read-only; recipes and tools.list)
#   /phase1       scripts/phase1 (read-only; recipes and tools.list)
#   /trace        scripts/trace (read-only)
#   /src-lfs      volume curve-sources (LFS 12.4 tarballs, patches, md5sums)
#   /src-stress   verified libarchive, curl and musl tarballs
#   /out          result directory (read-write)
#
# Environment: PKG, PASS (baseline, shadow or removal), JOBS.
#
# Recipe contract: as in scripts/phase2/pkg-inner.sh (recipes/PKG.sh in
# /phase3, /phase2 or /phase1; src, tarball, dir, phases and a function per
# phase).  Per phase: /out/PKG.PHASE.out, .tools.log and .rc.
#
# Results beyond those of Phase 2:
#
#   /out/PKG.hashes   SHA-256 and path of every file the install phase put
#                     into /work/dest, and "L path target" for symlinks, sorted
#                     by path.  The digests come from Python's hashlib, not
#                     from the tools under test.  compare-passes.sh compares
#                     them with the baseline pass.
#
# Tracing:
#   * PATH wrappers (scripts/trace/mkwrappers.sh) log every call of the tools
#     in the tool lists and of the names in programs.list.
#   * Shadow pass: the GNU programs of the seven packages are moved to
#     /opt/gnu-orig; at the old path a tripwire writes one line to
#     /out/PKG.gnu-tripwire.log and runs the real program, so a call by
#     absolute path (/usr/bin/sed, ...) is recorded.
#   * Removal pass: the names without a replacement ("none" in programs.list;
#     gawk excepted, because configure scripts search for it by name) get a
#     stub at the end of PATH that logs the call and exits with status 127.
#
# The locale is C.UTF-8 (D10; also what bsdtar needs).
set -eu

: "${PKG:?}" "${PASS:?}" "${JOBS:?}"
WORK=/work
export WORK JOBS
LC_ALL=C.UTF-8
export LC_ALL
out=/out
umask 022

recipe=
for d in /phase3/recipes /phase2/recipes /phase1/recipes; do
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

# Shadow pass: tripwires on the GNU programs.
if [ "$PASS" = shadow ]; then
	mkdir -p /opt/gnu-orig
	while read -r n s d; do
		case $n in ''|'#'*) continue ;; esac
		f=/usr/$d/$n
		[ -f "$f" ] && [ ! -L "$f" ] || continue
		mv "$f" "/opt/gnu-orig/$n"
		cat >"$f" <<TRIP
#!/bin/sh
# SPDX-License-Identifier: 0BSD
# tripwire: record the call of a GNU program, then run it
printf '%s\t%s\t%s\n' "$n" "\$PWD" "\$*" >>"\${TRIP_LOG:-/out/gnu-tripwire.log}" 2>/dev/null || :
exec /opt/gnu-orig/$n "\$@"
TRIP
		chmod 755 "$f"
	done </phase3/programs.list
fi

# Removal pass: stubs for the programs that no longer exist.
if [ "$PASS" = removal ]; then
	mkdir -p /opt/trip-bin
	while read -r n s d; do
		case $n in ''|'#'*) continue ;; esac
		[ "$s" = none ] || continue
		case $n in gawk|gawk-*) continue ;; esac
		[ ! -e "/usr/$d/$n" ] || continue
		cat >"/opt/trip-bin/$n" <<TRIP
#!/bin/sh
# SPDX-License-Identifier: 0BSD
# tripwire: record the call of a program that Phase 3 removed
printf '%s\t%s\t%s\n' "$n" "\$PWD" "\$*" >>"\${TRIP_LOG:-/out/gnu-tripwire.log}" 2>/dev/null || :
echo "$n: command removed in Phase 3" >&2
exit 127
TRIP
		chmod 755 "/opt/trip-bin/$n"
	done </phase3/programs.list
	PATH=$PATH:/opt/trip-bin
	export PATH
fi

# PATH-mode wrappers: one log line per call, then exec of the first match on
# the image's PATH.  The resolved targets prove which tool a call reaches.
{
	cat /phase1/tools.list /phase2/tools.list
	awk '$0 !~ /^#/ && NF { print $1 }' /phase3/programs.list
} >/tmp/tools.all
/trace/mkwrappers.sh -t /tmp/tools.all -l "$out/$PKG.default.tools.log" /opt/trace-bin \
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
