#!/bin/sh
# SPDX-License-Identifier: 0BSD
# shellcheck disable=SC2034
src=p5dl
tarball=texforge.tar.gz
dir=texforge
phases="build check install"

build() {
	make -j"$JOBS" CFLAGS="$CFLAGS"
}
check() {
	make check CFLAGS="$CFLAGS"
}
install() {
	make PREFIX=/usr DESTDIR=/work/dest install CFLAGS="$CFLAGS"
}
