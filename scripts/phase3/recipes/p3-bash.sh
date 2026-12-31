#!/bin/sh
# SPDX-License-Identifier: 0BSD
# bash 5.3 (LFS options): configure, build, test suite (uses sed, grep, tr, sort, cat, diff ...).
# shellcheck disable=SC2034 # read by pkg-inner.sh, which sources this file
src=lfs
tarball=bash-5.3.tar.gz
dir=bash-5.3
phases="configure build check install"
check_timeout=1800
configure() { ./configure --prefix=/usr --without-bash-malloc --with-installed-readline; }
build() { make -j"$JOBS"; }
check() { make tests; }
install() { make install DESTDIR=/work/dest; }
