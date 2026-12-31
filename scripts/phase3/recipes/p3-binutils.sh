#!/bin/sh
# SPDX-License-Identifier: 0BSD
# binutils 2.45 (LFS options): out-of-tree configure, build, install.
# shellcheck disable=SC2034 # read by pkg-inner.sh, which sources this file
src=lfs
tarball=binutils-2.45.tar.xz
dir=binutils-2.45
phases="configure build install"
configure() {
	mkdir -p build && cd build &&
	../configure --prefix=/usr --sysconfdir=/etc --enable-ld=default --enable-plugins \
		--enable-shared --disable-werror --enable-64-bit-bfd --enable-new-dtags \
		--with-system-zlib --enable-default-hash-style=gnu
}
build() { make tooldir=/usr -j"$JOBS"; }
install() { make tooldir=/usr install DESTDIR=/work/dest; }
