#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# libarchive 3.8.11: configure, build and make distcheck (dist with tar and
# gzip, unpack, diff of the trees, the full test suites).  The documentation
# step of "make dist" needs groff and ps2pdf, which Phase 1 removed, so this
# recipe fails in the same step in every image from Phase 1 on.
# shellcheck disable=SC2034 # read by pkg-inner.sh, which sources this file
src=stress
tarball=libarchive-3.8.11.tar.xz
dir=libarchive-3.8.11
phases="configure build distcheck"
check_timeout=3000

configure() {
	./configure --prefix=/usr --disable-static --disable-acl
}
build() {
	make -j"$JOBS"
}
distcheck() {
	DISTCHECK_CONFIGURE_FLAGS=--disable-acl make -j"$JOBS" distcheck
}
