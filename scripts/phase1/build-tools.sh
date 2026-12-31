#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Build the Phase 1 tools from the archives in /src and install them into
# /stage, from where containers/Containerfile.phase1 copies them into the
# image.  Runs in the "build" stage of the Containerfile.
#
#   texforge, msgc, curio   git archives of the local repositories
#   mandoc                  mandoc-1.14.6.tar.gz (checksum verified here
#                           against mandoc-1.14.6.sha256 as well), with the
#                           patches of /src/mandoc-patches applied
#
# Each test suite runs; its exit status is logged ("CHECK <name> rc=N") and
# does not stop the build.  Environment: JOBS (default 8).
set -eu

: "${JOBS:=8}"
PREFIX=/opt/curve
STAGE=/stage
SRC=/src
B=/build
export MAKEFLAGS=
umask 022

mkdir -p "$B" "$STAGE$PREFIX/bin" "$STAGE/var/lib/curve-build"

note() { printf '== %s\n' "$*"; }

# check NAME CMD...: run a test suite, log its status, never fail the build.
check() {
	cname=$1; shift
	crc=0
	"$@" || crc=$?
	printf 'CHECK %s rc=%s\n' "$cname" "$crc"
	printf '%s\n' "$crc" >"$STAGE/var/lib/curve-build/phase1-check-$cname"
}

# ---- texforge: makeinfo, texi2any, install-info
note texforge
tar -xf "$SRC/texforge.tar" -C "$B"
(
	cd "$B/texforge"
	make -j"$JOBS" CFLAGS="-O2 -ffile-prefix-map=$B=."
	check texforge make check
	make install PREFIX="$PREFIX" DESTDIR="$STAGE"
)

# ---- msgc: msgfmt, msgmerge, xgettext, msginit, msgcat, msgunfmt, gettext.h
note msgc
tar -xf "$SRC/msgc.tar" -C "$B"
(
	cd "$B/msgc"
	make -j"$JOBS" CFLAGS="-O2 -ffile-prefix-map=$B=."
	check msgc make check
	make install PREFIX="$PREFIX" DESTDIR="$STAGE"
)

# ---- mandoc
note mandoc
(
	cd "$SRC"
	want=$(sed 's/.*= //' mandoc-1.14.6.sha256)
	got=$(sha256sum mandoc-1.14.6.tar.gz | cut -d' ' -f1)
	[ "$want" = "$got" ] || { echo "mandoc checksum mismatch" >&2; exit 1; }
)
tar -xf "$SRC/mandoc-1.14.6.tar.gz" -C "$B"
(
	cd "$B/mandoc-1.14.6"
	for p in "$SRC"/mandoc-patches/*.patch; do
		[ -e "$p" ] || continue
		note "mandoc patch ${p##*/}"
		patch -p1 <"$p"
	done
	cat >configure.local <<CONF
PREFIX=$PREFIX
BINDIR=$PREFIX/bin
SBINDIR=$PREFIX/bin
MANDIR=$PREFIX/share/man
MANPATH_DEFAULT="/usr/share/man:/usr/local/share/man:$PREFIX/share/man"
OSNAME="Curve Linux"
LN="ln -sf"
CFLAGS="-O2 -ffile-prefix-map=$B=."
CONF
	./configure
	make -j"$JOBS"
	check mandoc make regress
	make install DESTDIR="$STAGE"
)

# ---- curio: only the "which" applet is linked in Phase 1
note curio
tar -xf "$SRC/curio.tar" -C "$B"
(
	cd "$B/curio"
	make defconfig
	make -j"$JOBS"
	install -m 755 curio "$STAGE$PREFIX/bin/curio"
	ln -s curio "$STAGE$PREFIX/bin/which"
)

for t in texforge msgc mandoc curio; do
	: >"$STAGE/var/lib/curve-build/phase1-$t"
done
note finished
