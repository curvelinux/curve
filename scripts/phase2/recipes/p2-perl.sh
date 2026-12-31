#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# perl 5.42.0: build and run the whole test harness (2915 test files; it
# calls tar, gzip, bzip2, xz, diff and cmp through Archive::Tar, IPC::Cmd and
# the Pod::Html tests).
# shellcheck disable=SC2034 # read by pkg-inner.sh, which sources this file
src=lfs
tarball=perl-5.42.0.tar.xz
dir=perl-5.42.0
phases="configure build check"
check_timeout=3000

configure() {
	./Configure -des -Dprefix=/usr -Dcc=gcc
}
build() {
	make -j"$JOBS"
}
check() {
	TEST_JOBS=$JOBS make test_harness
}
