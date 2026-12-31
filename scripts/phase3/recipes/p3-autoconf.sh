#!/bin/sh
# SPDX-License-Identifier: 0BSD
# autoconf 2.72: configure, build and the whole test suite (several hundred tests; sed, grep, awk, expr, tr, sort, cat, ...).
# shellcheck disable=SC2034 # read by pkg-inner.sh, which sources this file
src=lfs
tarball=autoconf-2.72.tar.xz
dir=autoconf-2.72
phases="configure build check"
check_timeout=2400
configure() { ./configure --prefix=/usr; }
build() { make -j"$JOBS"; }
check() { make -j"$JOBS" check TESTSUITEFLAGS="-j$JOBS"; }
