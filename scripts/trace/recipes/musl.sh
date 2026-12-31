#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# musl libc from the release tarball (hand-written configure).
# shellcheck disable=SC2034 # read by inner.sh, which sources this file
tarball=musl-1.2.6.tar.gz
dir=musl-1.2.6
phases="configure build install"

configure() {
	./configure --prefix=/usr/local/musl
}
build() {
	make -j"$JOBS"
}
install() {
	make install DESTDIR=/work/dest
}
