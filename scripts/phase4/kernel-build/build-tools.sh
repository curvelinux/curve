#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Build the ADR 0021 and ADR 0023 replacement and build-only tools for
# curve/kernel-build into /stage.  Runs in the "build" stage of
# containers/Containerfile.kernel-build.
set -eu

: "${JOBS:=8}"
KB=/opt/curve/kernel-build
STAGE=/stage
SRC=/src
B=/build
export MAKEFLAGS=
LC_ALL=C.UTF-8
export LC_ALL
umask 022

note() { printf '== %s\n' "$*"; }
die() { echo "kernel-build/build-tools: $*" >&2; exit 1; }

check_sha() {
	name=$1
	want=$(awk -v n="$name" '$0 !~ /^#/ && $1 == n { print $2 }' /kbuild/sources.list)
	[ -n "$want" ] || die "$name is not in sources.list"
	[ -f "$SRC/$name" ] || die "missing $SRC/$name"
	got=$(sha256sum "$SRC/$name" | cut -d' ' -f1)
	[ "$got" = "$want" ] || die "$name has digest $got, expected $want"
	printf '%s sha256 %s\n' "$name" "$got"
}

BYACC_TGZ=byacc-20260126.tgz
OM4_REV=db1c369dac8768fbbe26000614e27a42b08c8f56
OM4_TGZ=om4-$OM4_REV.tar.gz
ET_REV=f7e9afc6f9ad0d84ea73b4659c5d6d13275d2306
ET_TGZ=elftoolchain-$ET_REV.tar.gz
KMOD_TXZ=kmod-34.2.tar.xz

for a in "$BYACC_TGZ" "$OM4_TGZ" "$ET_TGZ" "$KMOD_TXZ"; do
	check_sha "$a"
done

rm -rf "$B" "$STAGE"
mkdir -p "$B" "$STAGE$KB/bin" "$STAGE$KB/libexec" "$STAGE/usr/bin" "$STAGE/usr/sbin"

note "building byacc 20260126"
mkdir -p "$B/byacc"
bsdtar -xf "$SRC/$BYACC_TGZ" -C "$B/byacc"
(
	cd "$B/byacc/byacc-20260126"
	./configure --prefix="$KB" --program-prefix=b
	make -j"$JOBS"
	make DESTDIR="$STAGE" install
)
ln -s byacc "$STAGE$KB/bin/yacc"
install -m 0755 /kbuild/bison-shim.sh "$STAGE$KB/bin/bison"
install -d "$STAGE/usr/share/licenses/byacc"
install -m 0644 "$B/byacc/byacc-20260126/LICENSE" "$STAGE/usr/share/licenses/byacc/LICENSE"

note "building OpenBSD m4 (om4-6.7, unpatched, serial make)"
mkdir -p "$B/om4"
bsdtar -xf "$SRC/$OM4_TGZ" -C "$B/om4"
(
	cd "$B/om4/m4-$OM4_REV"
	CFLAGS="-O2 -include stdlib.h" ./configure --prefix="$KB"
	make -j1
	install -m 0755 om4 "$STAGE$KB/bin/m4"
)
install -d "$STAGE/usr/share/licenses/om4"
head -n 35 "$B/om4/m4-$OM4_REV/main.c" >"$STAGE/usr/share/licenses/om4/BSD-3-Clause.txt"
head -n 25 "$B/om4/m4-$OM4_REV/parser.y" >"$STAGE/usr/share/licenses/om4/ISC.txt"
head -n 30 "$B/om4/m4-$OM4_REV/gnum4.c" >"$STAGE/usr/share/licenses/om4/BSD-2-Clause.txt"

note "building elftoolchain libelf with gelf_update_symshndx NULL-pointer patch"
mkdir -p "$B/et"
bsdtar -xf "$SRC/$ET_TGZ" -C "$B/et"
(
	cd "$B/et/elftoolchain-$ET_REV"
	patch -p1 </kbuild/gelf_symshndx.patch
	cd libelf
	for t in convert fsize msize; do
		m4 -D "SRCDIR=$PWD" "libelf_$t.m4" >"libelf_$t.c"
	done
	mkdir -p "$B/et-inc/sys"
	cp libelf.h gelf.h "$B/et-inc/"
	(
		cd ../common/sys
		m4 -I. -D SRCDIR=. elfdefinitions.m4 >"$B/et-inc/sys/elfdefinitions.h"
	)
	srcs="$(sed -n '/^SRCS=/,/GENSRCS/p' Makefile | grep -o '[a-z_0-9]*\.c' | sort -u) libelf_fsize.c libelf_msize.c libelf_convert.c"
	for f in $srcs; do
		cc -O2 -fPIC -I. -I"$B/et-inc" -I../common -D_GNU_SOURCE -c "$f"
	done
	cc -shared -Wl,-soname,libelf.so.1 -Wl,--version-script=Version.map -o libelf.so.1 ./*.o
	ar cr libelf.a ./*.o

	install -d "$STAGE/usr/lib/pkgconfig" "$STAGE/usr/include/sys" "$STAGE/usr/share/licenses/elftoolchain-libelf"
	install -m 0755 libelf.so.1 "$STAGE/usr/lib/libelf.so.1"
	ln -s libelf.so.1 "$STAGE/usr/lib/libelf.so"
	install -m 0644 libelf.a "$STAGE/usr/lib/libelf.a"
	install -m 0644 libelf.h gelf.h "$STAGE/usr/include/"
	install -m 0644 "$B/et-inc/sys/elfdefinitions.h" "$STAGE/usr/include/sys/elfdefinitions.h"
	cat >"$STAGE/usr/lib/pkgconfig/libelf.pc" <<'EOF'
prefix=/usr
libdir=${prefix}/lib
includedir=${prefix}/include
Name: libelf
Description: elftoolchain libelf
Version: 0.8.13
Libs: -L${libdir} -lelf
Cflags: -I${includedir}
EOF
	install -m 0644 ../LICENSE "$STAGE/usr/share/licenses/elftoolchain-libelf/LICENSE"
)

note "building kmod 34.2 for depmod only (ADR 0023)"
mkdir -p "$B/kmod"
bsdtar -xf "$SRC/$KMOD_TXZ" -C "$B/kmod"
(
	cd "$B/kmod/kmod-34.2"
	meson setup --prefix="$KB" --buildtype=release -Dmanpages=false build
	ninja -C build -j"$JOBS"
	DESTDIR="$B/kmod-dest" ninja -C build install
)
install -m 0755 "$B/kmod-dest$KB/bin/kmod" "$STAGE$KB/libexec/kmod"
ln -s ../libexec/kmod "$STAGE$KB/bin/depmod"
ln -s ../../opt/curve/kernel-build/bin/depmod "$STAGE/usr/sbin/depmod"

note "installing ADR 0021 single-purpose rsync script and /usr/bin links"
install -m 0755 /kbuild/rsync-headers.sh "$STAGE$KB/bin/rsync"
ln -s ../../opt/curve/kernel-build/bin/m4 "$STAGE/usr/bin/m4"
ln -s ../../opt/curve/kernel-build/bin/bison "$STAGE/usr/bin/bison"
ln -s ../../opt/curve/kernel-build/bin/yacc "$STAGE/usr/bin/yacc"
ln -s ../../opt/curve/kernel-build/bin/rsync "$STAGE/usr/bin/rsync"

rm -rf "$B"
note "kernel-build tools staged"
