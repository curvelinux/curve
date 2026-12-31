#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Build the kernel-build-isolated tools (GNU make 4.4.1 and kmod 34.2 depmod,
# plus the 0BSD bison front end and single-purpose rsync script) on top of
# localhost/curve/base:phase6 (lovelibc + Clang/LLD 23.1.7; ADR 0021, ADR 0023,
# ADR 0024, ADR 0043, ADR 0044).
set -eu

: "${JOBS:=8}"
KB=/opt/curve/kernel-build
STAGE=/stage
SRC=/src
B=/build
export LC_ALL=C.UTF-8
umask 022

note() { printf '== %s\n' "$*"; }
die() { echo "phase6/kernel-build/build-tools: $*" >&2; exit 1; }

check_sha() {
	name=$1
	want=$(awk -v n="$name" '$0 !~ /^#/ && $1 == n { print $2 }' /kbuild/sources.list)
	[ -n "$want" ] || die "$name is not in sources.list"
	[ -f "$SRC/$name" ] || die "missing $SRC/$name"
	got=$(sha256sum "$SRC/$name" | cut -d' ' -f1)
	[ "$got" = "$want" ] || die "$name digest $got, expected $want"
	printf '%s sha256 %s\n' "$name" "$got"
}

check_sha make-4.4.1.tar.gz
check_sha kmod-34.2.tar.xz

rm -rf "$B" "$STAGE"
mkdir -p "$B" "$STAGE$KB/bin" "$STAGE$KB/libexec" "$STAGE/usr/bin" "$STAGE/usr/sbin"

note "building GNU make 4.4.1 isolated in $KB/bin/make with Clang/LLD (ADR 0023, ADR 0024)"
mkdir -p "$B/gmake"
bsdtar -xf "$SRC/make-4.4.1.tar.gz" -C "$B/gmake" --strip-components=1
(
	cd "$B/gmake"
	CC=clang ./configure --prefix="$KB" --disable-nls --without-guile
	if [ -f build.sh ]; then
		sh ./build.sh
		install -m 0755 make "$STAGE$KB/bin/make"
	else
		bmake -j"$JOBS"
		install -m 0755 make "$STAGE$KB/bin/make"
	fi
)

note "building kmod 34.2 for depmod only with Clang/LLD + samurai (ADR 0023)"
mkdir -p "$B/kmod"
bsdtar -xf "$SRC/kmod-34.2.tar.xz" -C "$B/kmod" --strip-components=1
(
	cd "$B/kmod"
	CC=clang meson setup --prefix="$KB" --buildtype=release -Dmanpages=false build
	samu -C build -j"$JOBS"
	DESTDIR="$B/kmod-dest" samu -C build install
)
install -m 0755 "$B/kmod-dest$KB/bin/kmod" "$STAGE$KB/libexec/kmod"
ln -s ../libexec/kmod "$STAGE$KB/bin/depmod"
ln -s ../../opt/curve/kernel-build/bin/depmod "$STAGE/usr/sbin/depmod"

note "installing 0BSD bison front end and single-purpose rsync script"
install -m 0755 /kbuild/bison-shim.sh "$STAGE$KB/bin/bison"
install -m 0755 /kbuild/rsync-headers.sh "$STAGE$KB/bin/rsync"
ln -s ../../opt/curve/kernel-build/bin/bison "$STAGE/usr/bin/bison"
ln -s ../../opt/curve/kernel-build/bin/rsync "$STAGE/usr/bin/rsync"

rm -rf "$B"
note "phase6 kernel-build tools staged"
