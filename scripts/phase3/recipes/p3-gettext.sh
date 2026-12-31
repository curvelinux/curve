#!/bin/sh
# SPDX-License-Identifier: 0BSD
# gettext 0.26 (LFS options): configure and build (large configure scripts and libtool use).
# shellcheck disable=SC2034 # read by pkg-inner.sh, which sources this file
src=lfs
tarball=gettext-0.26.tar.xz
dir=gettext-0.26
phases="configure build"
configure() { ./configure --disable-shared; }
build() { make -j"$JOBS"; }
