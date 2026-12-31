# SPDX-License-Identifier: 0BSD
#
# Common test helpers.  Sourced by compat-*.sh, which run-compat.sh starts in a
# container with /tests (this directory) and /out mounted.
#   MODE   gnu  the tools on the image's PATH are the GNU tools (baseline image)
#          p2   the Phase 2 tools are first on the image's PATH (shadow image)
#   Tests: chk NAME 'shell commands'   pass = exit status 0
#          cap NAME 'shell commands'   output + status captured to $OUT/NAME.txt
# GNU tools by absolute path are the oracle for checking the output of the
# Phase 2 tools (they exist in the baseline and shadow images):
#   REFDIFF=/usr/bin/diff  REFTAR=/usr/bin/tar  REFGZIP=/usr/bin/gzip  etc.
# shellcheck shell=bash
# shellcheck disable=SC2016 # test scripts are sourced; test commands are single-quoted on purpose
: "${MODE:=gnu}" "${OUT:=/out/$MODE}" "${GROUP:=misc}"
mkdir -p "$OUT"
REFDIFF=/usr/bin/diff REFCMP=/usr/bin/cmp REFTAR=/usr/bin/tar REFGZIP=/usr/bin/gzip
REFPATCH=/usr/bin/patch REFXZ=/usr/bin/xz REFBZIP2=/usr/bin/bzip2
export REFDIFF REFCMP REFTAR REFGZIP REFPATCH REFXZ REFBZIP2
case $MODE in
gnu | p2) ;;
*) echo "MODE must be gnu or p2" >&2; exit 2 ;;
esac
RES=$OUT/results.tsv
: >"$RES"

# fixture tree in $1
mkfx() {
	d=$1; mkdir -p "$d/src/sub/deep" "$d/src/empty"
	printf 'alpha\nbeta\ngamma\ndelta\nepsilon\n' >"$d/src/a.txt"
	printf 'one\ntwo\nthree\n' >"$d/src/b.txt"
	printf 'nested c\n' >"$d/src/sub/c.txt"
	printf 'deep d\n' >"$d/src/sub/deep/d.txt"
	printf '\0\1\2\3\377\376binary\0' >"$d/src/bin.dat"
	printf '#!/bin/sh\necho hi\n' >"$d/src/run.sh"; chmod 755 "$d/src/run.sh"
	printf 'noeol' >"$d/src/noeol.txt"
	printf 'sp\n' >"$d/src/with space.txt"
	[ "${FX_UTF8:-0}" = 1 ] && printf 'u\n' >"$d/src/ü-ñ.txt"
	ln -s a.txt "$d/src/link"
	ln "$d/src/b.txt" "$d/src/hardlink"
	long=$(printf 'dir%.0s/' 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30)
	mkdir -p "$d/src/$long"; printf 'long\n' >"$d/src/${long}file-with-a-fairly-long-name-to-exceed-the-ustar-limits.txt"
	chmod 640 "$d/src/a.txt"; chmod 600 "$d/src/sub/c.txt"
	touch -d '2020-02-03 04:05:06' "$d/src/a.txt" "$d/src/sub/c.txt"
	dd if=/dev/zero of="$d/src/sparse.bin" bs=1 count=0 seek=1048576 2>/dev/null; printf 'x' >>"$d/src/sparse.bin"
}
# tree listing: path type mode target (no times)
tl() { (cd "$1" && find . -printf '%P\t%y\t%m\t%l\n' | sort); }
# tree listing with mtime and link count
tlt() { (cd "$1" && find . -printf '%P\t%y\t%m\t%l\t%T@\t%n\n' | sort); }

run1() { # run1 TYPE NAME CMD
	typ=$1; name=$2; cmd=$3
	w=$(mktemp -d /tmp/t.XXXXXX); mkfx "$w"; cd "$w" || exit
	umask 022
	timeout -s KILL "${TLIMIT:-8}" bash -c "$(declare -f); eval \"\$1\"" _ "$cmd" >"$w/.stdout" 2>"$w/.stderr" </dev/null; rc=$?
	if [ "$typ" = chk ]; then
		if [ $rc -eq 0 ]; then r=PASS; else r=FAIL; fi
		printf '%s\t%s\t%s\t%s\n' "$r" "$GROUP" "$name" "rc=$rc" >>"$RES"
		[ $rc -eq 0 ] || { printf '== %s rc=%s\n--stdout\n' "$name" $rc; head -c 600 "$w/.stdout"; printf '\n--stderr\n'; head -c 600 "$w/.stderr"; } >>"$OUT/failures.txt"
	else
		{ cat "$w/.stdout"; echo "[stderr]"; cat "$w/.stderr"; echo "[rc=$rc]"; } >"$OUT/$name.txt"
		printf 'CAP\t%s\t%s\t%s\n' "$GROUP" "$name" "rc=$rc" >>"$RES"
	fi
	cd /; rm -rf "$w"
}
chk() { run1 chk "$1" "$2"; }
cap() { run1 cap "$1" "$2"; }
