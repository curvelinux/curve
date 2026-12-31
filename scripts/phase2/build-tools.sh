#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Build the Phase 2 tools from the archives in /src and install them into
# /stage, from where containers/Containerfile.phase2 copies them into the
# image.  Runs in the "build" stage of the Containerfile.
#
#   libarchive 3.8.11   bsdtar, bsdcpio, bsdcat, bsdunzip (as tar link and
#                       the three bsd* names) and the library in /usr;
#                       configured --disable-acl, so that neither libacl nor
#                       libattr (both LGPL) is linked
#   chimerautils 15.1.2 diff, diff3, sdiff, cmp, patch, gzip and its z*
#                       scripts (FreeBSD 15.1 userland), built as a subset
#                       with the patch series in /phase2/patches
#   zgrep.sh            from the same tree, installed as zgrep and linked
#                       under the names of the zgrep family
#
# Each archive's SHA-256 is checked here.  libarchive's test suites run; the
# exit status is logged ("CHECK libarchive rc=N") and does not stop the
# build.  Environment: JOBS (default 8).
set -eu

: "${JOBS:=8}"
PREFIX=/opt/curve
STAGE=/stage
SRC=/src
B=/build
export MAKEFLAGS=
umask 022

mkdir -p "$B" "$STAGE$PREFIX/bin" "$STAGE$PREFIX/share/man/man1" "$STAGE/var/lib/curve-build"

note() { printf '== %s\n' "$*"; }

# sum FILE SHA256
sum() {
	got=$(sha256sum "$1" | cut -d' ' -f1)
	[ "$got" = "$2" ] || { echo "checksum mismatch: $1" >&2; exit 1; }
}

# ---- libarchive
note libarchive
sum "$SRC/libarchive-3.8.11.tar.xz" a3dc0872b1b39da34dc18ef1b944f0f11ffd37425d70ae04be679279f1cf43d2
tar -xf "$SRC/libarchive-3.8.11.tar.xz" -C "$B"
(
	cd "$B/libarchive-3.8.11"
	CFLAGS="-O2 -ffile-prefix-map=$B=." ./configure --prefix=/usr --disable-static --disable-acl
	make -j"$JOBS"
	crc=0
	make check -j"$JOBS" >"$B/libarchive.check.log" 2>&1 || crc=$?
	tail -n 40 "$B/libarchive.check.log"
	printf 'CHECK libarchive rc=%s\n' "$crc"
	printf '%s\n' "$crc" >"$STAGE/var/lib/curve-build/phase2-check-libarchive"
	make install DESTDIR="$STAGE"
)
# The programs go to /opt/curve/bin, the library stays in /usr.
for p in bsdtar bsdcpio bsdcat bsdunzip; do
	mv "$STAGE/usr/bin/$p" "$STAGE$PREFIX/bin/$p"
	mv "$STAGE/usr/share/man/man1/$p.1" "$STAGE$PREFIX/share/man/man1/$p.1"
done
ln -s bsdtar "$STAGE$PREFIX/bin/tar"
ln -s bsdtar.1 "$STAGE$PREFIX/share/man/man1/tar.1"
rmdir "$STAGE/usr/bin" 2>/dev/null || :
rm -f "$STAGE"/usr/lib/libarchive.la

# ---- chimerautils subset
note chimerautils
sum "$SRC/chimerautils-v15.1.2.tar.gz" b03e279e0e291968852094ec2946329ac450c863eda909bed0b8a2e1baf884fe
mkdir -p "$B/cu"
tar -xf "$SRC/chimerautils-v15.1.2.tar.gz" -C "$B/cu" --strip-components=1
(
	cd "$B/cu"
	# Patches 0007 and 0008 replace these files with new ones of the same
	# names; the originals are deleted first and never compiled.
	rm -f src.freebsd/diffutils/diff/xmalloc.c src.freebsd/diffutils/diff/xmalloc.h \
		src.freebsd/patch/backupfile.c src.freebsd/patch/backupfile.h
	for p in /phase2/patches/*.patch; do
		echo "applying $p"
		patch -Np1 -i "$p"
	done
	# GNU patch leaves .orig files for hunks that applied with an offset.
	find . -name '*.orig' -delete
	cp /phase2/chimerautils-meson.build meson.build
	CFLAGS="-O2 -ffile-prefix-map=$B=." meson setup build --prefix="$PREFIX" --buildtype=plain \
		-Dlibedit=disabled -Dopenssl=disabled -Dinstall-lib=false
	ninja -C build -j"$JOBS"
	DESTDIR="$STAGE" meson install -C build
)
install -m 755 "$B/cu/src.freebsd/grep/zgrep.sh" "$STAGE$PREFIX/bin/zgrep"
install -m 644 "$B/cu/src.freebsd/grep/zgrep.1" "$STAGE$PREFIX/share/man/man1/zgrep.1"
# The zgrep family: one script, behaviour chosen by the name.  The zdiff and
# zmore families are linked by chimerautils' own meson files.
for l in zegrep zfgrep bzgrep bzegrep bzfgrep lzgrep lzegrep lzfgrep xzgrep xzegrep xzfgrep; do
	ln -s zgrep "$STAGE$PREFIX/bin/$l"
done
for l in bzmore bzless lzmore lzless xzmore xzless; do
	ln -s zmore "$STAGE$PREFIX/bin/$l"
done
ln -s gzip "$STAGE$PREFIX/bin/uncompress"
# chimerautils' compat library is not needed: fts and rpmatch come from the
# C library.
rm -rf "${STAGE:?}$PREFIX/include" "${STAGE:?}$PREFIX/lib"

for t in libarchive chimerautils; do
	: >"$STAGE/var/lib/curve-build/phase2-$t"
done
note finished
