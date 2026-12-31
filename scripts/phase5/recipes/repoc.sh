#!/bin/sh
# SPDX-License-Identifier: 0BSD
# shellcheck disable=SC2034
src=p5dl
tarball=repoc.tar.gz
dir=repoc
phases="build check install"

build() {
	make -j"$JOBS" CFLAGS="$CFLAGS"
}
check() {
	make check CFLAGS="$CFLAGS"
}
install() {
	make DESTDIR=/work/dest PREFIX=/usr install CFLAGS="$CFLAGS"
}
