#!/bin/sh
# SPDX-License-Identifier: 0BSD
# gcc 15.2: configure only (the largest configure scripts of the LFS set), then make configure-host.
# shellcheck disable=SC2034 # read by pkg-inner.sh, which sources this file
src=lfs
tarball=gcc-15.2.0.tar.xz
dir=gcc-15.2.0
phases="prepare configure"
prepare() { :; }
configure() {
	mkdir -p build && cd build &&
	../configure --prefix=/usr LD=ld --enable-languages=c,c++ --enable-default-pie --enable-default-ssp \
		--enable-host-pie --disable-multilib --disable-bootstrap --disable-fixincludes --with-system-zlib &&
	make configure-host
}
