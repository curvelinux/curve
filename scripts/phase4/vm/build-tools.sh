#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Build QEMU (qemu-system-x86_64 and qemu-img) and its direct runtime libraries
# (pcre2, pixman, glib2) into /opt/curve/vm-test, then stage /opt/curve/vm-test
# and /etc/ld.so.conf.d/vm-test.conf under /stage for Containerfile.vm-test.
set -eu

: "${JOBS:=8}"
PREFIX=/opt/curve/vm-test
STAGE=/stage
SRC=/src
B=/build
export MAKEFLAGS=
export LC_ALL=C.UTF-8
umask 022

note() { printf '== %s\n' "$*"; }
die() { echo "vm/build-tools: $*" >&2; exit 1; }

check_sha() {
	name=$1
	want=$(awk -v n="$name" '$0 !~ /^#/ && $1 == n { print $2 }' /vm/sources.list)
	[ -n "$want" ] || die "$name is not in sources.list"
	[ -f "$SRC/$name" ] || die "missing $SRC/$name"
	got=$(sha256sum "$SRC/$name" | cut -d' ' -f1)
	[ "$got" = "$want" ] || die "$name has digest $got, expected $want"
	printf '%s sha256 %s\n' "$name" "$got"
}

PCRE2=pcre2-10.45.tar.bz2
PIXMAN=pixman-0.46.4.tar.gz
GLIB=glib-2.84.4.tar.xz
DISTLIB=distlib-0.3.9-py2.py3-none-any.whl
QEMU=qemu-10.0.2.tar.xz

for a in "$PCRE2" "$PIXMAN" "$GLIB" "$DISTLIB" "$QEMU"; do
	check_sha "$a"
done

rm -rf "$B" "$STAGE" "$PREFIX"
mkdir -p "$B" "$PREFIX/lib/pkgconfig" /etc/ld.so.conf.d
printf '%s/lib\n' "$PREFIX" >/etc/ld.so.conf.d/vm-test.conf

export PATH="$PREFIX/bin:$PATH"
export PKG_CONFIG_PATH="$PREFIX/lib/pkgconfig:$PREFIX/share/pkgconfig"
export CPPFLAGS="-I$PREFIX/include"
export LDFLAGS="-L$PREFIX/lib -Wl,-rpath,$PREFIX/lib"

note "building pcre2 10.45"
mkdir -p "$B/pcre2"
bsdtar -xf "$SRC/$PCRE2" -C "$B/pcre2"
(
	cd "$B/pcre2/pcre2-10.45"
	./configure --prefix="$PREFIX" --libdir="$PREFIX/lib" --disable-static
	make -j"$JOBS"
	make install
)

note "building pixman 0.46.4"
mkdir -p "$B/pixman"
bsdtar -xf "$SRC/$PIXMAN" -C "$B/pixman"
(
	cd "$B/pixman/pixman-0.46.4"
	meson setup --prefix="$PREFIX" --libdir=lib --buildtype=release \
		-Dgtk=disabled -Dlibpng=disabled -Dtests=disabled -Ddemos=disabled build
	ninja -C build -j"$JOBS"
	ninja -C build install
)

note "building glib 2.84.4"
mkdir -p "$B/glib"
bsdtar -xf "$SRC/$GLIB" -C "$B/glib"
(
	cd "$B/glib/glib-2.84.4"
	meson setup --prefix="$PREFIX" --libdir=lib --buildtype=release \
		-Dtests=false -Dintrospection=disabled -Dglib_debug=disabled \
		-Dman-pages=disabled -Ddocumentation=false \
		-Dselinux=disabled -Dsysprof=disabled -Dlibelf=disabled build
	ninja -C build -j"$JOBS"
	ninja -C build install
)

ldconfig

note "building qemu 10.0.2 (x86_64-softmmu + qemu-img, headless)"
python3 -m zipfile -e "$SRC/$DISTLIB" /usr/lib/python3.13/site-packages
mkdir -p "$B/qemu"
bsdtar -xf "$SRC/$QEMU" -C "$B/qemu"
(
	cd "$B/qemu/qemu-10.0.2"
	mkdir -p build
	cd build
	../configure \
		--prefix="$PREFIX" \
		--libdir="$PREFIX/lib" \
		--target-list=x86_64-softmmu \
		--without-default-features \
		--enable-tcg \
		--enable-kvm \
		--enable-system \
		--enable-tools \
		--enable-pixman \
		--disable-docs \
		--disable-download
	ninja -j"$JOBS"
	ninja install
)

# Remove build-only headers and static archives from the test container prefix.
rm -rf "$PREFIX/include" "$PREFIX/lib/pkgconfig" "$PREFIX/share/pkgconfig" \
	"$PREFIX/share/aclocal" "$PREFIX/share/doc" "$PREFIX/share/gtk-doc" \
	"$PREFIX/share/man" "$PREFIX/share/glib-2.0/codegen" \
	"$PREFIX/share/glib-2.0/gdb" "$PREFIX/share/glib-2.0/gettext" \
	"$PREFIX/share/glib-2.0/schemas" "$PREFIX/share/glib-2.0/valgrind"
find "$PREFIX/lib" -name '*.a' -exec rm -f {} +

# Record the exact file manifest installed under /opt/curve/vm-test.
(
	cd "$PREFIX"
	find . \( -type f -o -type l \) | sed 's|^\./|/opt/curve/vm-test/|' | sort
) >"$PREFIX/MANIFEST.txt"

mkdir -p "$STAGE/opt/curve" "$STAGE/etc/ld.so.conf.d"
cp -a "$PREFIX" "$STAGE/opt/curve/vm-test"
cp -a /etc/ld.so.conf.d/vm-test.conf "$STAGE/etc/ld.so.conf.d/vm-test.conf"

rm -rf "$B"
note "vm-test tools staged ($(wc -l <"$STAGE/opt/curve/vm-test/MANIFEST.txt") files)"
