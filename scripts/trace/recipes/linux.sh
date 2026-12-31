#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Linux kernel: x86_64_defconfig, then bzImage and modules.  GNU make, bison
# and bash are allowed here (ADR 0005); everything else is recorded.
# shellcheck disable=SC2034 # read by inner.sh, which sources this file
tarball=linux-7.3.6.tar.xz
dir=linux-7.3.6
phases="defconfig build modinstall hdrinstall"

defconfig() {
	make x86_64_defconfig
}
build() {
	make -j"$JOBS" bzImage modules
}
modinstall() {
	make modules_install INSTALL_MOD_PATH=/work/dest
}
hdrinstall() {
	make headers_install INSTALL_HDR_PATH=/work/dest/usr
}
