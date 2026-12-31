#!/bin/sh
# SPDX-License-Identifier: 0BSD
# shellcheck disable=SC2034
src=p5dl
tarball=samurai-1.3.tar.gz
dir=samurai-1.3
phases="build check install"

build() {
	make -j"$JOBS" CC="${CC:-cc}" PREFIX=/usr LDLIBS= CFLAGS="$CFLAGS"
}
check() {
	td=$(mktemp -d)
	printf 'rule g\n  command = printf ok > $out\nbuild a: g\ndefault a\n' >"$td/build.ninja"
	./samu -C "$td"
	[ "$(cat "$td/a")" = "ok" ]
	rm -rf "$td"
}
install() {
	make CC="${CC:-cc}" PREFIX=/usr DESTDIR=/work/dest LDLIBS= install
	ln -sf samu /work/dest/usr/bin/ninja
}
