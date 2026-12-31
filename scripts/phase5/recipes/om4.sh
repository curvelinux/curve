#!/bin/sh
# SPDX-License-Identifier: 0BSD
# shellcheck disable=SC2034
src=p5dl
tarball=om4-db1c369dac8768fbbe26000614e27a42b08c8f56.tar.gz
dir=m4-db1c369dac8768fbbe26000614e27a42b08c8f56
phases="configure build check install"

configure() {
	CFLAGS="$CFLAGS -include stdlib.h" ./configure --prefix=/usr
}
build() {
	make -j1
}
check() {
	out=$(printf 'm4_define(`X'\'', `42'\'')X\n' | ./om4 -P)
	[ "$out" = "42" ]
}
install() {
	command install -Dm755 om4 /work/dest/usr/bin/om4
	ln -sf om4 /work/dest/usr/bin/m4
}
