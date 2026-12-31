#!/bin/sh
# SPDX-License-Identifier: 0BSD
# linux 6.16.1: x86_64 defconfig and bzImage with fixed build metadata, so that the image hashes can be compared.
# shellcheck disable=SC2034 # read by pkg-inner.sh, which sources this file
src=lfs
tarball=linux-6.16.1.tar.xz
dir=linux-6.16.1
phases="configure build"
check_timeout=3000
configure() { make defconfig; }
build() {
	KBUILD_BUILD_TIMESTAMP='Thu Jan  1 00:00:00 UTC 1970' KBUILD_BUILD_USER=u KBUILD_BUILD_HOST=h \
		make -j"$JOBS" bzImage && sha256sum arch/x86/boot/bzImage vmlinux >/out/p3-linux.sha
}
