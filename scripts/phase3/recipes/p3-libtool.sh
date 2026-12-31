#!/bin/sh
# SPDX-License-Identifier: 0BSD
# libtool 2.5.4: configure, build and test suite (shell, sed, grep, awk, find, sort).
# shellcheck disable=SC2034 # read by pkg-inner.sh, which sources this file
src=lfs
tarball=libtool-2.5.4.tar.xz
dir=libtool-2.5.4
phases="configure build check"
check_timeout=2400
configure() { ./configure --prefix=/usr; }
build() { make -j"$JOBS"; }
check() { make -j"$JOBS" check TESTSUITEFLAGS="-j$JOBS"; }
