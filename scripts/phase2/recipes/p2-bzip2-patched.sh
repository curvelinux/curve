#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# bzip2 1.0.8 with the LFS documentation patch (patch -Np1 -i), build and
# make test.
# shellcheck disable=SC2034 # read by pkg-inner.sh, which sources this file
src=lfs
tarball=bzip2-1.0.8.tar.gz
dir=bzip2-1.0.8
phases="prepare build check"

prepare() {
	patch -Np1 -i /src-lfs/bzip2-1.0.8-install_docs-1.patch
}
build() {
	make -f Makefile-libbz2_so && make clean && make -j"$JOBS"
}
check() {
	make test
}
