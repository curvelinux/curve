#!/bin/sh
# SPDX-License-Identifier: 0BSD
# shellcheck disable=SC2034
src=p5dl
tarball=credere.tar.gz
dir=credere
phases="configure build check install"

configure() {
	meson setup build \
		--prefix=/opt/curve \
		--libdir=lib \
		--buildtype=plain \
		-Dsubset=curve \
		-Dinstall-lib=false
}
build() {
	ninja -C build -j"$JOBS"
}
check() {
	for p in cmp sdiff gzip grep find xargs sort join unexpand pathchk stdbuf; do
		got=$(./build/src.freebsd/*/""$p --version 2>/dev/null || find build -type f -name "$p" -perm -u+x -exec {} --version \; | head -n 1)
		[ -n "$got" ]
	done
}
install() {
	DESTDIR=/work/dest meson install -C build
}
