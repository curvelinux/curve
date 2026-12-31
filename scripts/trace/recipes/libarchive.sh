#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# libarchive from the release tarball (autotools, pre-generated configure).
# shellcheck disable=SC2034 # read by inner.sh, which sources this file
tarball=libarchive-3.8.11.tar.xz
dir=libarchive-3.8.11
phases="configure build install"

configure() {
	./configure --prefix=/usr --disable-static
}
build() {
	make -j"$JOBS"
}
install() {
	make install DESTDIR=/work/dest
}
