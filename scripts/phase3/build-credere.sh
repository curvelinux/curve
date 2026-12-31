#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Build the programs of credere (Curve's fork of chimerautils, docs/credere.rst
# in its tree) and install them into /stage.  Runs in a build container
# (scripts/phase3/run-credere.sh starts it); the Containerfile of Phase 3 can
# run the same file in its build stage.  Mounts:
#
#   /src      credere.tar.gz, made with
#               git -C CREDERE archive --prefix=credere/ REV
#             and byacc-20260126.tgz
#   /phase3   scripts/phase3 (this file)
#   /stage    output; the programs land in /stage/opt/curve
#
#   byacc 20260126  public domain; built first and used only to generate
#                   awk's grammar and find's date parser.  It is not
#                   installed into /stage.  Bison is never called.
#   credere         built with -Dsubset=curve: the programs of Phase 2 (diff,
#                   diff3, sdiff, cmp, patch, gzip and the z* scripts) and of
#                   Phase 3 (grep with egrep and fgrep, find, xargs, sort,
#                   awk, join, unexpand, pathchk, stdbuf and libstdbuf.so).
#                   The Phase 2 programs are the ones that Phase 2 builds from
#                   the same sources; the Phase 3 image can take the whole
#                   tree or only the Phase 3 programs from /stage.
#
# The SHA-256 of byacc is checked here.  The commit that credere.tar.gz was
# made from is read from the tar header that git archive writes and compared
# with CREDERE_REV (the full commit id; the host script sets it).
# Environment: JOBS (default 8), CREDERE_REV (required).
set -eu

: "${JOBS:=8}"
: "${CREDERE_REV:?CREDERE_REV (full commit id of the archive) is required}"
PREFIX=/opt/curve
STAGE=/stage
SRC=/src
B=/build
export MAKEFLAGS=
umask 022

mkdir -p "$B" "$STAGE$PREFIX/bin" "$STAGE/var/lib/curve-build"

note() { printf '== %s\n' "$*"; }

# sum FILE SHA256
sum() {
	got=$(sha256sum "$1" | cut -d' ' -f1)
	[ "$got" = "$2" ] || { echo "checksum mismatch: $1" >&2; exit 1; }
}

# ---- byacc (build tool only)
note byacc
sum "$SRC/byacc-20260126.tgz" b618c5fb44c2f5f048843db90f7d1b24f78f47b07913c8c7ba8c942d3eb24b00
mkdir -p "$B/byacc"
tar -xf "$SRC/byacc-20260126.tgz" -C "$B/byacc" --strip-components=1
(
	cd "$B/byacc"
	CFLAGS="-O2 -ffile-prefix-map=$B=." ./configure --prefix="$B/byacc-root"
	make -j"$JOBS"
	make install
)
ln -sf yacc "$B/byacc-root/bin/byacc"
PATH="$B/byacc-root/bin:$PATH"
export PATH

# ---- credere
note credere
got=$(gzip -dc "$SRC/credere.tar.gz" | head -c 4096 | grep -a -o 'comment=[0-9a-f]*' | head -n 1 | cut -d= -f2)
[ "$got" = "$CREDERE_REV" ] || { echo "credere.tar.gz is of commit '$got', expected $CREDERE_REV" >&2; exit 1; }
echo "credere commit $got, archive sha256 $(sha256sum "$SRC/credere.tar.gz" | cut -d' ' -f1)"
mkdir -p "$B/cu"
tar -xf "$SRC/credere.tar.gz" -C "$B/cu" --strip-components=1
(
	cd "$B/cu"
	CFLAGS="-O2 -ffile-prefix-map=$B=." meson setup build --prefix="$PREFIX" --libdir=lib \
		--buildtype=plain -Dsubset=curve -Dinstall-lib=false
	ninja -C build -j"$JOBS"
	DESTDIR="$STAGE" meson install -C build
)

: >"$STAGE/var/lib/curve-build/phase3-credere"
note finished
