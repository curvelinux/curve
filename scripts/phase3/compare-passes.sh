#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Summarise the verification passes written by run-pass.sh and compare them
# with the GNU baseline.
#
#   compare-passes.sh OUTDIR
#
# OUTDIR holds baseline/, shadow/ and removal/ (a pass that is missing is
# skipped).  The environment variable BASELINE names another directory with
# the layout of OUTDIR/baseline (PKG/PKG.hashes ...), for instance the
# results of an earlier run.  Prints to standard output, in sections:
#
#   per package and pass   exit status of each phase, the test result, calls of
#                          the traced tools, hits of the tripwires, and the
#                          number of installed files
#   installed files        packages whose file list differs from the baseline
#   digests                SHA-256 of every installed file, compared with the
#                          baseline; the files that may differ are listed in
#                          this script (known_unstable) and nothing else may
#   kernel                 SHA-256 of arch/x86/boot/bzImage and vmlinux of
#                          the p3-linux builds against the baseline
#   tool resolution        where the wrapped names resolve in each pass
#   tripwires              calls of the GNU programs (shadow pass) and of the
#                          removed programs (removal pass), per tool
#   test suites            result of each test suite against the baseline (the
#                          Perl "Tests=" figure is shown but not compared)
#
# Exit status: 0 when every phase except a check phase exited 0, the digests
# agree apart from known_unstable, and the kernel hashes equal the baseline's;
# 1 otherwise.  No file is changed.
set -eu

[ $# -eq 1 ] || { echo "usage: compare-passes.sh OUTDIR" >&2; exit 2; }
o=$1
base=${BASELINE:-$o/baseline}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
bad=0

passes=
for p in baseline shadow removal; do
	if [ "$p" = baseline ]; then [ -d "$base" ] && passes="$passes $p"; else [ -d "$o/$p" ] && passes="$passes $p"; fi
done
# dir PASS: the directory of a pass.
dir() { if [ "$1" = baseline ]; then echo "$base"; else echo "$o/$1"; fi; }

pkgs="flex xz libffi libarchive curl musl p2-bzip2-patched p3-coreutils-distro p2-automake-dist p3-gcc-configure p3-bash \
p3-binutils p3-python p3-linux p3-perl p3-m4 p3-gettext p3-autoconf p3-libtool"

# Installed files whose digests differ between two builds with the GNU tools
# alone (the static archives carry ar timestamps that the baseline pass itself
# does not reproduce, and one tar.gz is made from them).  Measured with two
# baseline runs of the same sources.  PACKAGE PATH, one per line.
known_unstable='musl usr/local/musl/lib/libc.a
p3-binutils usr/lib/libbfd.a
p3-binutils usr/lib/libctf-nobfd.a
p3-binutils usr/lib/libctf.a
p3-binutils usr/lib/libgprofng.a
p3-binutils usr/lib/libopcodes.a
p3-binutils usr/lib/libsframe.a
p3-binutils usr/lib/gprofng/libgp-collectorAPI.a
p3-binutils usr/share/doc/gprofng/examples.tar.gz'

# The names of programs.list.  A tripwire line starts with the name of the
# program; an argument with a newline (an awk program) continues on the next
# line, and only lines that start with a name are counted.
awk '$0 !~ /^#/ && NF { print $1 }' "$(dirname "$0")/programs.list" >"$tmp/names"
# trip FILE...: the tripwire lines that start with a name of programs.list.
trip() { cat "$@" 2>/dev/null | awk -F'\t' 'NR == FNR { n[$1] = 1; next } ($1 in n) && NF >= 2 { print }' "$tmp/names" -; }

# phases PKGDIR PKG: "phase=rc ..." in the order of the files' phases
phases() {
	for f in "$1/$2".*.rc; do
		[ -f "$f" ] || continue
		b=${f##*/}
		b=${b#"$2".}
		printf '%s=%s ' "${b%.rc}" "$(cat "$f")"
	done
}

# result PKGDIR PKG: the test result in words
result() {
	d=$1 p=$2
	c=$d/$p.check.out
	case $p in
	flex|xz|libarchive)
		[ -f "$c" ] || { printf 'no check phase'; return; }
		printf '%s PASS, %s FAIL/ERROR' "$(grep -c '^PASS:' "$c" || :)" "$(grep -c -E '^(FAIL|ERROR|XPASS):' "$c" || :)"
		;;
	libffi)
		[ -f "$c" ] || { printf 'no check phase'; return; }
		grep -E '^# of (expected passes|unexpected failures|unexpected successes|unresolved testcases)' "$c" | sed 's/^# of //; s/[[:space:]]\{1,\}/ /g' | paste -sd, - | tr -d '\n'
		;;
	p3-m4|p3-libtool)
		[ -f "$c" ] || { printf 'no check phase'; return; }
		grep -E '^# (TOTAL|PASS|SKIP|XFAIL|FAIL|XPASS|ERROR):' "$c" | sed 's/^# //; s/[[:space:]]\{1,\}/ /g' | paste -sd, - | tr -d '\n'
		;;
	p3-autoconf)
		[ -f "$c" ] || { printf 'no check phase'; return; }
		{ grep -E '^(ERROR: )?[0-9]+ (tests? (behaved|were)|failed)' "$c" | sed 's/^ERROR: //'
		  sed -n 's/.*testsuite: \(.*failed\)$/failed: \1/p' "$c"; } | paste -sd, - | tr -d '\n'
		;;
	p3-bash)
		[ -f "$c" ] || { printf 'no check phase'; return; }
		printf 'rc=%s, %s tests run' "$(cat "$d/$p.check.rc" 2>/dev/null || echo ?)" "$(grep -c '^run-' "$c" || :)"
		;;
	p3-python)
		[ -f "$c" ] || { printf 'no check phase'; return; }
		grep -E '^(Total tests|Total test files|Result):' "$c" | paste -sd, - | tr -d '\n'
		printf ' | failed: %s' "$(sed -n '/^[0-9]* tests\? failed:/,/^$/p' "$c" | grep -E '^ +test_' | sed 's/^ *//; s/ \{1,\}/,/g' | paste -sd, - | tr -d '\n')"
		;;
	p3-perl)
		[ -f "$c" ] || { printf 'no check phase'; return; }
		grep -E '^(All tests successful|Files=)' "$c" | tail -n 2 | sed 's/, [0-9]* wallclock.*//' | paste -sd' ' - | tr -d '\n'
		printf ' | failed: %s' "$(grep -E '^[^ ]+\.t +\(Wstat' "$c" | awk '{print $1}' | paste -sd, - | tr -d '\n')"
		;;
	p2-bzip2-patched)
		printf 'make test rc=%s' "$(cat "$d/$p.check.rc" 2>/dev/null || echo ?)"
		;;
	p2-automake-dist)
		grep -h '^distcheck' "$d/$p.distcheck.out" 2>/dev/null | paste -sd, - | tr -d '\n'
		;;
	p3-linux)
		[ -f "$d/$p.sha" ] && sed 's/^\(.\{12\}\)[0-9a-f]*  /\1  /' "$d/$p.sha" | paste -sd, - | tr -d '\n'
		;;
	*) printf 'no test suite' ;;
	esac
}

# norm FILE: the digest list as "path<TAB>digest", sorted by path.
norm() {
	awk '$1 == "L" { printf "%s\tL %s\n", $2, $3; next } { printf "%s\t%s\n", $2, $1 }' "$1" | LC_ALL=C sort
}

echo "== per package and pass"
for p in $pkgs; do
	for ps in $passes; do
		d=$(dir "$ps")/$p
		[ -d "$d" ] || continue
		printf '%s\t%s\tphases: %s\n' "$p" "$ps" "$(phases "$d" "$p")"
		printf '\t\tresult: %s\n' "$(result "$d" "$p")"
		printf '\t\tcalls: %s\n' "$(awk '{printf "%s %s, ", $2, $1}' "$d/$p.tools.count" 2>/dev/null | sed 's/, $//')"
		th=0 nf=0
		[ ! -f "$d/$p.gnu-tripwire.log" ] || th=$(trip "$d/$p.gnu-tripwire.log" | wc -l)
		[ ! -f "$d/$p.files" ] || nf=$(wc -l <"$d/$p.files")
		printf '\t\ttripwire hits: %s; installed files: %s\n' "$th" "$nf"
		# A phase other than a check phase that did not exit 0 is a failure.
		for f in "$d/$p".*.rc; do
			[ -f "$f" ] || continue
			case $f in *.check.rc) continue ;; esac
			[ "$(cat "$f")" = 0 ] || { echo "FAIL: $p $ps: ${f##*/} is $(cat "$f")"; bad=1; }
		done
		# A check phase may fail in the baseline too, but it must end the same
		# way as there: a time-out (124) or another status is a difference.
		if [ "$ps" != baseline ] && [ -f "$d/$p.check.rc" ]; then
			rb=$(cat "$base/$p/$p.check.rc" 2>/dev/null || echo none) rt=$(cat "$d/$p.check.rc")
			[ "$rt" = "$rb" ] || { echo "FAIL: $p $ps: check phase exit status $rt, baseline $rb"; bad=1; }
		fi
	done
done

echo
echo "== installed file lists against the baseline"
for p in $pkgs; do
	for ps in $passes; do
		[ "$ps" != baseline ] || continue
		a=$base/$p/$p.files b=$o/$ps/$p/$p.files
		[ -f "$a" ] && [ -f "$b" ] || continue
		if cmp -s "$a" "$b"; then
			echo "$p: $ps equals baseline"
		else
			echo "FAIL: $p: $ps differs from baseline:"
			diff "$a" "$b" | head -n 10 | sed 's/^/    /'
			bad=1
		fi
	done
done

echo
echo "== digests of the installed files against the baseline (known unstable files are listed, not counted)"
printf '%s\n' "$known_unstable" >"$tmp/unstable"
for p in $pkgs; do
	[ -f "$base/$p/$p.hashes" ] || continue
	norm "$base/$p/$p.hashes" >"$tmp/base.$p"
	for ps in $passes; do
		[ "$ps" != baseline ] || continue
		h=$o/$ps/$p/$p.hashes
		if [ ! -f "$h" ]; then
			[ -d "$o/$ps/$p" ] && { echo "FAIL: $p: $ps has no digest list"; bad=1; }
			continue
		fi
		norm "$h" >"$tmp/this"
		# paths whose line differs, or that exist on one side only
		diff "$tmp/base.$p" "$tmp/this" | sed -n 's/^[<>] \([^	]*\)	.*/\1/p' | LC_ALL=C sort -u >"$tmp/dpaths"
		n=0 u=0
		while IFS= read -r path; do
			[ -n "$path" ] || continue
			if grep -qxF "$p $path" "$tmp/unstable"; then
				echo "  known unstable: $p $ps $path"
				n=$((n + 1))
			else
				echo "FAIL: $p $ps: $path differs from the baseline"
				u=$((u + 1)); bad=1
			fi
		done <"$tmp/dpaths"
		printf '%s\t%s\t%s files, %s known-unstable differ, %s other differ\n' "$p" "$ps" "$(wc -l <"$tmp/this")" "$n" "$u"
	done
done

echo
echo "== kernel: arch/x86/boot/bzImage and vmlinux against the baseline"
if [ -f "$base/p3-linux/p3-linux.sha" ]; then
	for ps in $passes; do
		[ "$ps" != baseline ] || continue
		f=$o/$ps/p3-linux/p3-linux.sha
		[ -f "$f" ] || continue
		if cmp -s "$base/p3-linux/p3-linux.sha" "$f"; then
			echo "$ps: equal to the baseline"
		else
			echo "FAIL: $ps: differs from the baseline"
			sed 's/^/    baseline /' "$base/p3-linux/p3-linux.sha"
			sed "s/^/    $ps /" "$f"
			bad=1
		fi
	done
	sed 's/^/baseline: /' "$base/p3-linux/p3-linux.sha"
fi

echo
echo "== where the wrapped names resolve (tool-paths of the first package of each pass)"
for ps in $passes; do
	f=
	for p in $pkgs; do
		[ -f "$(dir "$ps")/$p/$p.tool-paths.txt" ] && { f=$(dir "$ps")/$p/$p.tool-paths.txt; break; }
	done
	[ -n "$f" ] || continue
	awk -F'\t' 'NR == FNR { n[$1] = 1; next } ($1 in n) { print }' "$tmp/names" "$f" >"$tmp/paths"
	echo "-- $ps: $(grep -c '	/opt/curve/bin/' "$tmp/paths" || :) of $(wc -l <"$tmp/paths") names resolve to /opt/curve/bin; others:"
	grep -v '	/opt/curve/bin/' "$tmp/paths" | awk -F'\t' '{printf "%s=%s ", $1, $2}' | sed 's/^/    /' || :
	echo
done

echo
echo "== tripwires: calls of GNU programs (shadow) or of removed programs (removal), per tool"
for ps in shadow removal; do
	[ -d "$o/$ps" ] || continue
	trip "$o/$ps"/*/*.gnu-tripwire.log | cut -f1 | LC_ALL=C sort | uniq -c | LC_ALL=C sort -rn >"$tmp/trip"
	echo "-- $ps: $(awk '{s += $1} END {print s + 0}' "$tmp/trip") calls"
	awk '{printf "%s %s, ", $2, $1}' "$tmp/trip" | sed 's/, $//; s/^/    /'
	echo
done

# cmpkey PKG RESULT: the part of a test result that is compared between passes.
# The Perl harness prints "Files=N, Tests=M".  M is not a property of the
# tools under test: it differs between runs of the same configuration (two runs with
# the GNU tools alone differed by 38), because
# some test files run a number of cases that depends on run-time state, and
# the harness output keeps no count per file.  Perl is therefore compared by
# Files= and the list of failing files, and the Tests= figure is only shown.
cmpkey() {
	case $1 in
	p3-perl) printf '%s' "$2" | sed 's/, Tests=[0-9]*//' ;;
	*) printf '%s' "$2" ;;
	esac
}

echo
echo "== test suites: result against the baseline (p3-perl: Files= and the failing files, not Tests=)"
for p in $pkgs; do
	[ -f "$base/$p/$p.check.out" ] || continue
	rb=$(result "$base/$p" "$p")
	printf '%s\tbaseline: %s\n' "$p" "$rb"
	kb=$(cmpkey "$p" "$rb")
	for ps in $passes; do
		[ "$ps" != baseline ] || continue
		[ -f "$o/$ps/$p/$p.check.out" ] || continue
		r=$(result "$o/$ps/$p" "$p")
		if [ "$(cmpkey "$p" "$r")" != "$kb" ]; then
			printf '\t%s: DIFFERS: %s\n' "$ps" "$r"
		elif [ "$r" = "$rb" ]; then
			printf '\t%s: same\n' "$ps"
		else
			printf '\t%s: same (not compared: %s)\n' "$ps" "$(printf '%s' "$r" | sed -n 's/.*\(Tests=[0-9]*\).*/\1/p')"
		fi
	done
done

echo
if [ "$bad" = 0 ]; then echo "summary: OK"; else echo "summary: FAILURES (see FAIL lines)"; fi
exit "$bad"
