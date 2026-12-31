#!/bin/sh
# SPDX-License-Identifier: 0BSD
# shellcheck disable=SC2034
src=p5dl
tarball=plugd.tar.gz
dir=plugd
phases="build check install"

build() {
	make -j"$JOBS" CC="${CC:-cc}" PREFIX=/usr CFLAGS="$CFLAGS"
}
check() {
	[ -f libudev.so.1 ] && [ -f libudev.a ]
	! readelf -d libudev.so.1 | grep -E 'NEEDED.*(libstdc\+\+|libgcc_s)'
}
install() {
	make CC="${CC:-cc}" PREFIX=/usr DESTDIR=/work/dest install
}
