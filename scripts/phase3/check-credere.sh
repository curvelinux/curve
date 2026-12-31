#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Checks of the credere programs (the output of build-credere.sh).
#
#   check-credere.sh STAGE [TREE]
#
# STAGE is the install root (the directory that holds opt/curve).  For every
# ELF file below STAGE/opt/curve it prints the shared libraries it needs and
# fails if one of them is not in the allowed list: libc and libm of the C
# library, and libz, libbz2, liblzma and libzstd (gzip only).  It also fails
# if a program or library defines or calls the compat strftime
# (BSD-4.3-Tahoe; ADR 0026 does not cover it) or contains a Bison banner.
#
# With TREE (the unpacked credere source) it scans the directories that the
# subset compiles for the advertising clause of the BSD-4-Clause license (and
# its acknowledgement variants), and for GPL and LGPL notices, and fails on a
# hit.  Known files: src.freebsd/compat/strftime.c (not compiled in the
# subset, which the STAGE check supports) and diffutils/diff/diffreg.c and
# diffutils/diff3/diff3.c (Caldera notice, accepted in ADR 0026).  Files with
# no notice at all are listed for a person to check.  Needs readelf, grep and
# strings.
set -eu

[ $# -ge 1 ] || { echo "usage: check-credere.sh STAGE [TREE]" >&2; exit 2; }
stage=$1
tree=${2:-}
fail=0
bad() { echo "FAIL: $*"; fail=1; }

echo "== shared libraries (NEEDED)"
for f in "$stage"/opt/curve/bin/* "$stage"/opt/curve/lib/*; do
	[ -f "$f" ] && [ ! -L "$f" ] || continue
	readelf -h "$f" >/dev/null 2>&1 || continue
	needed=$(readelf -d "$f" | sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p' | tr '\n' ' ')
	echo "${f#"$stage"}: ${needed:-none}"
	for n in $needed; do
		case $n in
		libc.so.6|libm.so.6) ;;
		libz.so.1|libbz2.so.1.0|liblzma.so.5|libzstd.so.1)
			[ "${f##*/}" = gzip ] || bad "${f#"$stage"} needs $n" ;;
		*) bad "${f#"$stage"} needs $n" ;;
		esac
	done
	if readelf -Ws --dyn-syms "$f" 2>/dev/null | grep -q ' strftime_bsd$'; then
		bad "${f#"$stage"} refers to strftime_bsd (compat strftime.c linked)"
	fi
	if strings -a "$f" | grep -qi 'bison'; then
		bad "${f#"$stage"} contains a Bison banner"
	fi
done

if [ -n "$tree" ]; then
	echo "== license scan of the compiled directories of $tree"
	cd "$tree"
	dirs="src.compat src.freebsd/compat src.freebsd/util include src.freebsd/include
	src.freebsd/awk src.freebsd/grep src.freebsd/gzip src.freebsd/patch
	src.freebsd/diffutils src.freebsd/findutils/find src.freebsd/findutils/xargs
	src.freebsd/coreutils/sort src.freebsd/coreutils/join
	src.freebsd/coreutils/pathchk src.freebsd/coreutils/stdbuf
	src.freebsd/coreutils/unexpand src.freebsd/libstdbuf"
	# shellcheck disable=SC2086 # word splitting of the list is intended
	files=$(find $dirs -type f \( -name '*.c' -o -name '*.h' -o -name '*.y' \) | sort)
	for f in $files; do
		h=$(head -n 80 "$f" | tr '[:upper:]' '[:lower:]')
		case $h in
		*"all advertising materials"*|*"advertising materials mentioning"*|*"this product includes software developed"*|*"acknowledge that the software was developed"*)
			case $f in
			src.freebsd/compat/strftime.c)
				echo "known: $f has the 4.3BSD-Tahoe acknowledgement clause; not compiled in the subset" ;;
			src.freebsd/diffutils/diff/diffreg.c|src.freebsd/diffutils/diff3/diff3.c)
				echo "known: $f has the Caldera advertising clause; accepted by ADR 0026" ;;
			*) bad "$f has an advertising clause" ;;
			esac ;;
		esac
		case $h in
		*"gnu general public"*|*"gnu lesser general"*|*"gnu affero"*) bad "$f has a GPL notice" ;;
		esac
	done
	echo "== files with no license notice in the first 80 lines (review)"
	for f in $files; do
		h=$(head -n 80 "$f" | tr '[:upper:]' '[:lower:]')
		case $h in
		*"redistribution and use"*|*"permission to use"*|*"permission is hereby"*|*"public domain"*|*"spdx-license-identifier"*) ;;
		*) echo "$f" ;;
		esac
	done
fi

[ "$fail" -eq 0 ] && echo "OK"
exit "$fail"
