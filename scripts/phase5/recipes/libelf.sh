#!/bin/sh
# SPDX-License-Identifier: 0BSD
# shellcheck disable=SC2034
src=p5dl
tarball=elftoolchain-f7e9afc6f9ad0d84ea73b4659c5d6d13275d2306.tar.gz
dir=elftoolchain-f7e9afc6f9ad0d84ea73b4659c5d6d13275d2306
phases="prepare build check install"

prepare() {
	patch -p1 </phase4/kernel-build/gelf_symshndx.patch
}
build() {
	cd libelf
	for t in convert fsize msize; do
		m4 -D SRCDIR=. "libelf_$t.m4" >"libelf_$t.c"
	done
	mkdir -p /work/et-inc/sys
	cp libelf.h gelf.h /work/et-inc/
	(cd ../common/sys && m4 -I. -D SRCDIR=. elfdefinitions.m4 >/work/et-inc/sys/elfdefinitions.h)
	srcs="$(sed -n '/^SRCS=/,/GENSRCS/p' Makefile | grep -o '[a-z_0-9]*\.c' | sort -u) libelf_fsize.c libelf_msize.c libelf_convert.c"
	for f in $srcs; do
		cc $CFLAGS -fPIC -I. -I/work/et-inc -I../common -D_GNU_SOURCE -c "$f"
	done
	cc -shared -Wl,-soname,libelf.so.1 -Wl,--version-script=Version.map -o libelf.so.1 ./*.o
	ln -sf libelf.so.1 libelf.so
}
check() {
	cd libelf
	td=$(mktemp -d)
	printf '#include <libelf.h>\nint main(void){return elf_version(EV_CURRENT)==EV_NONE?1:0;}\n' >"$td/t.c"
	cc -O2 -I/work/et-inc "$td/t.c" -L. -lelf -Wl,-rpath,"$PWD" -o "$td/t"
	"$td/t"
	rm -rf "$td"
}
install() {
	cd libelf
	command install -Dm755 libelf.so.1 /work/dest/usr/lib/libelf.so.1
	ln -sf libelf.so.1 /work/dest/usr/lib/libelf.so
	command install -Dm644 libelf.h /work/dest/usr/include/libelf.h
	command install -Dm644 gelf.h /work/dest/usr/include/gelf.h
	command install -Dm644 /work/et-inc/sys/elfdefinitions.h /work/dest/usr/include/sys/elfdefinitions.h
}
