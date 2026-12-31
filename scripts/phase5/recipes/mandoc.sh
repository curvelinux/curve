#!/bin/sh
# SPDX-License-Identifier: 0BSD
# shellcheck disable=SC2034
src=p5dl
tarball=mandoc-1.14.6.tar.gz
dir=mandoc-1.14.6
phases="configure build check install"

configure() {
	cat >configure.local <<EOF
PREFIX=/usr
BINDIR=/usr/bin
SBINDIR=/usr/bin
MANDIR=/usr/share/man
OSNAME="Curve Linux"
LN="ln -sf"
CFLAGS="$CFLAGS"
EOF
	./configure
}
build() {
	make -j"$JOBS"
}
check() {
	./mandoc -T utf8 mandoc.1 | grep -q "MANDOC"
}
install() {
	make DESTDIR=/work/dest install
}
