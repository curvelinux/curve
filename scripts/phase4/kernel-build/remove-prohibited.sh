#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Remove tools and headers prohibited in curve/kernel-build by ADR 0023:
#   - GNU bison and yacc
#   - GNU m4
#   - elfutils libelf and headers
#   - GNU binutils development headers (bfd.h, dis-asm.h and companions) and
#     libopcodes/libbfd development links, so objtool never links libopcodes.
set -eu

rm -f /usr/bin/m4 \
	/usr/share/man/man1/m4.1 /usr/share/man/man1/m4.1.* \
	/usr/share/info/m4.info /usr/share/info/m4.info-*
find /usr/share/locale -name 'm4.mo' -exec rm -f {} + 2>/dev/null || true

rm -rf /usr/bin/bison /usr/bin/yacc /usr/lib/liby.a \
	/usr/share/bison /usr/share/doc/bison-* \
	/usr/share/aclocal/bison-i18n.m4 \
	/usr/share/man/man1/bison.1 /usr/share/man/man1/bison.1.* \
	/usr/share/man/man1/yacc.1 /usr/share/man/man1/yacc.1.* \
	/usr/share/info/bison.info /usr/share/info/bison.info-*
find /usr/share/locale \( -name 'bison.mo' -o -name 'bison-runtime.mo' \) -exec rm -f {} + 2>/dev/null || true

rm -rf /usr/lib/libelf.so /usr/lib/libelf.so.* /usr/lib/libelf-*.so /usr/lib/libelf.a \
	/usr/include/libelf.h /usr/include/gelf.h /usr/include/nlist.h \
	/usr/include/elfutils /usr/lib/pkgconfig/libelf.pc

rm -f /usr/include/bfd.h /usr/include/dis-asm.h /usr/include/bfdlink.h \
	/usr/include/ansidecl.h /usr/include/diagnostics.h \
	/usr/include/plugin-api.h /usr/include/symcat.h \
	/usr/include/ctf.h /usr/include/ctf-api.h \
	/usr/include/sframe.h /usr/include/sframe-api.h \
	/usr/lib/libopcodes.so /usr/lib/libopcodes.a \
	/usr/lib/libbfd.so /usr/lib/libbfd.a
