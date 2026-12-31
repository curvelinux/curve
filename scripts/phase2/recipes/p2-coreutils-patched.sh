#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# coreutils 9.7 with both LFS patches (patch -Np1 -i), autoreconf and
# automake, configure and build: a large tree patched and regenerated.
# shellcheck disable=SC2034 # read by pkg-inner.sh, which sources this file
src=lfs
tarball=coreutils-9.7.tar.xz
dir=coreutils-9.7
phases="prepare configure build"

prepare() {
	patch -Np1 -i /src-lfs/coreutils-9.7-i18n-1.patch
	patch -Np1 -i /src-lfs/coreutils-9.7-upstream_fix-1.patch
	autoreconf -fv
	automake -af
}
configure() {
	FORCE_UNSAFE_CONFIGURE=1 ./configure --prefix=/usr --enable-no-install-program=kill,uptime
}
build() {
	make -j"$JOBS"
}
