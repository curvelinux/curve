#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Verify that the base image (localhost/curve/base:phase5) already contains no
# prohibited GNU compiler, binutils, bison, GNU m4 or elfutils files.
set -eu

for p in /usr/bin/ld.bfd /usr/lib/gcc /usr/libexec/gcc /usr/lib/libbfd.so \
	/usr/lib/libopcodes.so /usr/include/bfd.h /usr/include/dis-asm.h \
	/usr/include/elfutils /usr/share/bison; do
	if [ -e "$p" ] || [ -L "$p" ]; then
		echo "remove-prohibited: unexpected path in phase5 base: $p" >&2
		exit 1
	fi
done
