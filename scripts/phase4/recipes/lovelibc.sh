#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# lovelibc v2.0.2 from the release archive (ADR 0041).
# shellcheck disable=SC2034 # read by pkg-inner.sh, which sources this file
src=stress
tarball=lovelibc-2.0.2.tar.gz
dir=lovelibc-2.0.2
phases="configure build install check"

configure() {
	./configure --prefix=/usr/local/lovelibc --syslibdir=/usr/local/lovelibc/lib
}
build() {
	make -j"$JOBS"
}
install() {
	make install DESTDIR=/work/dest
}
check() {
	# tools/verify-compat.sh passes full readelf -Ws output as a single
	# argument to printf, which exceeds Linux MAX_ARG_STRLEN (128 KiB) when
	# /bin/sh has no built-in printf (oksh).  Verify exports, IFUNCs,
	# compatibility links, and live dynamic execution using temporary files.
	pfx=/work/dest/usr/local/lovelibc
	libc=$pfx/lib/libc.so
	liba=$pfx/lib/libc.a
	[ -f "$libc" ] && [ -f "$liba" ] && [ -f "$pfx/include/fts.h" ]
	td=$(mktemp -d)
	nm -D --defined-only "$libc" | awk '{print $NF}' >"$td/dyn"
	nm --defined-only "$liba" 2>/dev/null | awk '{print $NF}' >"$td/sta"
	for sym in fts_open argp_parse obstack_printf crypt crypt_r dcngettext \
		arc4random __open_2 __syslog_chk getcontext strtof128 \
		free_sized closefrom _dl_find_object; do
		grep -qx "$sym" "$td/dyn" || { echo "missing dynamic $sym" >&2; rm -rf "$td"; return 1; }
		grep -qx "$sym" "$td/sta" || { echo "missing static $sym" >&2; rm -rf "$td"; return 1; }
	done
	readelf -Ws "$libc" >"$td/ws"
	for isym in memcpy memmove memset strlen; do
		grep -qE "IFUNC.* ${isym}(@|$)" "$td/ws" || { echo "missing IFUNC $isym" >&2; rm -rf "$td"; return 1; }
	done
	mkdir -p "$td/links/lib"
	ln -s "$libc" "$td/links/lib/libc.so"
	DESTDIR="$td/links" ARCH=x86_64 LIBDIR=/lib sh tools/install-compat-links.sh
	for sl in libc.so.6 libm.so.6 libpthread.so.0 libdl.so.2 librt.so.1 libresolv.so.2 libmvec.so.1 libanl.so.1 libcrypt.so.1; do
		[ -L "$td/links/lib/$sl" ] && [ -e "$td/links/lib/$sl" ] || { echo "broken compat link $sl" >&2; rm -rf "$td"; return 1; }
	done
	[ -L "$td/links/lib64/ld-linux-x86-64.so.2" ] && [ -e "$td/links/lib64/ld-linux-x86-64.so.2" ]
	cat >"$td/smoke.c" <<'EOF'
#define _GNU_SOURCE
#include <crypt.h>
#include <fts.h>
#include <libintl.h>
#include <regex.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int main(int argc, char **argv)
{
	char *buf = malloc(128);
	if (!buf) return 1;
	snprintf(buf, 128, "%s", dgettext("curve", "ok"));
	if (strcmp(buf, "ok") != 0) return 2;
	free(buf);
	char *h = crypt("secret", "$6$rounds=1000$saltsalt$");
	if (!h || strncmp(h, "$6$", 3) != 0) return 3;
	char *paths[2] = { argv[1], NULL };
	FTS *ft = fts_open(paths, FTS_PHYSICAL | FTS_NOCHDIR, NULL);
	if (!ft) return 4;
	FTSENT *e = fts_read(ft);
	if (!e) return 5;
	fts_close(ft);
	regex_t re;
	if (regcomp(&re, "^lovelibc-[0-9]+$", REG_EXTENDED) != 0) return 6;
	if (regexec(&re, "lovelibc-2", 0, NULL, 0) != 0) return 7;
	regfree(&re);
	puts("SMOKE_OK");
	return 0;
}
EOF
	libcc=$(gcc -print-libgcc-file-name)
	gcc -O2 -fPIE -pie -nostdlib -nostdinc -isystem "$pfx/include" \
		"$pfx/lib/Scrt1.o" "$pfx/lib/crti.o" "$td/smoke.c" \
		-L"$pfx/lib" -lc "$libcc" "$pfx/lib/crtn.o" \
		-o "$td/smoke"
	out=$("$libc" "$td/smoke" "$td")
	rm -rf "$td"
	[ "$out" = "SMOKE_OK" ] || { echo "unexpected smoke output: $out" >&2; return 1; }
	echo "verify-compat: PASS (x86_64: symbols, compat links, and runtime smoke)"
}
