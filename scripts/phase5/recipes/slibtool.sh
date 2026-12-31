#!/bin/sh
# SPDX-License-Identifier: 0BSD
# shellcheck disable=SC2034
src=p5dl
tarball=slibtool-0.7.4.tar.xz
dir=slibtool-0.7.4
phases="configure build check install"

configure() {
	./configure --prefix=/usr
}
build() {
	make -j"$JOBS"
}
check() {
	./bin/slibtool --version >/dev/null
}
install() {
	make DESTDIR=/work/dest install
	ln -sf slibtool /work/dest/usr/bin/libtool
}
