#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Container side of run-pass.sh: build one stress-test package from source
# with the Phase 2 tools (and the Phase 1 tools) traced.  Mounts:
#
#   /phase2       scripts/phase2 (read-only)
#   /phase1       scripts/phase1 (read-only; recipes and tools.list)
#   /trace        scripts/trace (read-only)
#   /src-lfs      volume curve-sources (LFS 12.4 tarballs, patches, md5sums)
#   /src-stress   verified libarchive, curl and musl tarballs
#   /out          result directory (read-write)
#
# Environment: PKG, PASS (baseline, shadow or removal), JOBS.
#
# Recipe contract (recipes/PKG.sh in /phase2 or, for the Phase 1 packages,
# in /phase1): sets src (lfs or stress), tarball, dir and phases, and defines
# a function for each phase.  Each phase runs in /work/DIR with output in
# /out/PKG.PHASE.out, the traced tool calls in /out/PKG.PHASE.tools.log and
# its exit status in /out/PKG.PHASE.rc.  A "check" phase never stops the run;
# any other failing phase does.
#
# Tracing:
#   * PATH wrappers (scripts/trace/mkwrappers.sh) log every call of the tools
#     in the tool lists and run the first match on the image's PATH; the
#     resolved targets are in /out/PKG.tool-paths.txt.
#   * In the shadow pass, the GNU programs that Phase 2 replaces are moved to
#     /opt/gnu-orig and a "tripwire" is left at the old path.  It writes one
#     line to /out/PKG.gnu-tripwire.log and then runs the real program, so a
#     call by absolute path (/usr/bin/diff, ...) is recorded as well.
#
# The locale is C.UTF-8: bsdtar exits with status 1 for archives with UTF-8
# names in the C locale (libarchive cannot convert the names).
set -eu

: "${PKG:?}" "${PASS:?}" "${JOBS:?}"
WORK=/work
export WORK JOBS
LC_ALL=C.UTF-8
export LC_ALL
out=/out
umask 022

if [ -f "/phase2/recipes/$PKG.sh" ]; then
	recipe=/phase2/recipes/$PKG.sh
else
	recipe=/phase1/recipes/$PKG.sh
fi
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
	for n in tar rmt gzip gunzip zcat uncompress zgrep zegrep zfgrep zdiff zcmp zless zmore znew \
		zforce gzexe diff diff3 sdiff cmp patch; do
		f=/usr/bin/$n
		[ "$n" != rmt ] || f=/usr/libexec/rmt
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
	done
fi

# PATH-mode wrappers: one log line per call, then exec of the first match on
# the image's PATH.  The resolved targets prove which tool a call reaches.
cat /phase1/tools.list /phase2/tools.list >/tmp/tools.all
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

# Installed files.
if [ -d "$WORK/dest" ]; then
	(cd "$WORK/dest" && find . \( -type f -o -type l \) | sort) >"$out/$PKG.files"
fi
# Calls per tool over all phases.
cat "$out"/"$PKG".*.tools.log | cut -f1 | sort | uniq -c | sort -rn >"$out/$PKG.tools.count"
echo "$fail" >"$out/$PKG.status"
exit "$fail"
