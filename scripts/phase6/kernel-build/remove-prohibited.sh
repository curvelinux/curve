#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Verify that the base image (localhost/curve/base:phase6) contains no
# prohibited GNU toolchain/deleted packages and uses standalone lovelibc.
set -eu

[ -e /usr/lib/libc.so ] || {
	echo "remove-prohibited: missing /usr/lib/libc.so in phase6 base" >&2
	exit 1
}

for p in /usr/bin/ld.bfd /usr/lib/gcc /usr/libexec/gcc /usr/lib/libbfd.so \
	/usr/lib/libopcodes.so /usr/include/bfd.h /usr/include/dis-asm.h \
	/usr/include/elfutils /usr/share/bison /usr/bin/bash /bin/bash \
	/usr/lib/libcrypt.so.2 /usr/lib/libreadline.so.8; do
	if [ -e "$p" ] || [ -L "$p" ]; then
		echo "remove-prohibited: unexpected path in phase6 base: $p" >&2
		exit 1
	fi
done
for p in /usr/lib/libc.so.6 /lib/libc.so.6 /lib64/ld-linux-x86-64.so.2; do
	if [ -e "$p" ] && [ ! -L "$p" ]; then
		echo "remove-prohibited: non-symlink glibc artifact in phase6 base: $p" >&2
		exit 1
	fi
done
