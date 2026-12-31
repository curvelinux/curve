#!/bin/sh
# SPDX-License-Identifier: 0BSD
# m4 1.4.20: configure, build and test suite.
# shellcheck disable=SC2034 # read by pkg-inner.sh, which sources this file
src=lfs
tarball=m4-1.4.20.tar.xz
dir=m4-1.4.20
phases="configure build check"
check_timeout=1800
configure() { ./configure --prefix=/usr; }
build() { make -j"$JOBS"; }
check() { make -j"$JOBS" check; }
