#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# libffi 3.5.2.  The .texi files are touched so that makeinfo (and
# install-info) must run.
# shellcheck disable=SC2034 # read by pkg-inner.sh, which sources this file
src=lfs
tarball=libffi-3.5.2.tar.gz
dir=libffi-3.5.2
phases="prepare configure build check install"
check_timeout=900

prepare() {
	find . -name '*.texi' -exec touch {} +
}
configure() {
	./configure --prefix=/usr --disable-static --with-gcc-arch=x86-64
}
build() {
	make -j"$JOBS"
}
check() {
	make -j"$JOBS" check
}
install() {
	make install DESTDIR=/work/dest
}
