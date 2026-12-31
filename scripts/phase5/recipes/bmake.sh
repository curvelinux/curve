#!/bin/sh
# SPDX-License-Identifier: 0BSD
# shellcheck disable=SC2034
src=p5dl
tarball=bmake-20260912.tar.gz
dir=bmake
phases="configure build check install"

configure() {
	/bin/sh ./boot-strap -o /work/bmake-obj --prefix=/usr --with-default-sys-path=/usr/share/mk op=configure
}
build() {
	chmod 755 /work/bmake-obj/make-bootstrap.sh
	(cd /work/bmake-obj && ./make-bootstrap.sh)
}
check() {
	/bin/sh ./boot-strap -o /work/bmake-obj --prefix=/usr --with-default-sys-path=/usr/share/mk op=test
}
install() {
	command install -dm755 /work/dest/usr/bin /work/dest/usr/share/man/man1 /work/dest/usr/share/mk
	touch /work/bmake-obj/tested
	/bin/sh ./boot-strap -o /work/bmake-obj --prefix=/usr --with-default-sys-path=/usr/share/mk --install-destdir=/work/dest op=install
	rm -rf /work/dest/usr/share/man/cat1
	ln -sf bmake /work/dest/usr/bin/make
}
