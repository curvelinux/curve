#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# A small automake project, with each tar format automake supports (v7,
# ustar, pax) and the compressions dist-xz, dist-bzip2 and dist-zstd:
# autoreconf, configure and make distcheck.  The project has a file name of
# more than 100 characters, which a v7 archive cannot hold in the GNU
# implementation ("file name is too long") but bsdtar can.
# shellcheck disable=SC2034 # read by pkg-inner.sh, which sources this file
src=lfs
tarball=automake-1.18.1.tar.xz
dir=automake-1.18.1
phases="distcheck"
check_timeout=1200

distcheck() {
	mkdir -p /work/demo
	cd /work/demo || return 1
	ln=long-$(printf 'a%.0s' $(seq 1 80)).txt
	fails=0
	for fmt in v7 ustar pax; do
		d=p-$fmt
		rm -rf "$d"
		mkdir -p "$d/src" "$d/data"
		cd "$d" || return 1
		cat >configure.ac <<CA
AC_INIT([demo],[1.0])
AM_INIT_AUTOMAKE([foreign tar-$fmt dist-xz dist-bzip2 dist-zstd subdir-objects])
AC_PROG_CC
AC_CONFIG_FILES([Makefile])
AC_OUTPUT
CA
		cat >Makefile.am <<MA
bin_PROGRAMS = demo
demo_SOURCES = src/demo.c
dist_pkgdata_DATA = data/a.txt data/b.txt
EXTRA_DIST = data/$ln
MA
		echo 'int main(void){return 0;}' >src/demo.c
		echo a >data/a.txt
		echo b >data/b.txt
		echo l >"data/$ln"
		rc=0
		(autoreconf -fi && ./configure && make -j"$JOBS" distcheck) >"/out/automake-$fmt.log" 2>&1 || rc=$?
		echo "distcheck tar-$fmt rc=$rc"
		[ "$rc" -eq 0 ] || fails=$((fails + 1))
		ls -l demo-1.0.tar.* 2>/dev/null
		cd /work/demo || return 1
	done
	return "$fails"
}
