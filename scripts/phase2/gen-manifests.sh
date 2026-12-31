#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# List the files that the GNU tar, gzip, bzip2, xz, patch and diffutils
# packages install in localhost/curve/base:phase0.  Each package is built
# from the verified LFS tarball in volume curve-sources with the book's
# configure options and installed into a DESTDIR; only the resulting path
# list is kept.  The packages are treated as black boxes: nothing in them is
# read.
#
#   gen-manifests.sh OUTDIR
#
# Writes OUTDIR/<package>.files for tar, gzip, bzip2, xz, patch and
# diffutils, one path per line (files and symlinks; directories are prefixed
# with "d "), and the two subsets that Phase 2 removes from packages it
# keeps:
#
#   xz-scripts.files     xzdiff, xzgrep, xzless, xzmore, their links
#                        (lz*, xzcmp, xzegrep, xzfgrep) and the man pages of
#                        all of them, in every language
#   bzip2-scripts.files  bzdiff, bzgrep, bzmore, their links (bzcmp, bzegrep,
#                        bzfgrep, bzless) and their man pages
#
# Runs in a disposable container named curve-phase2-manifest.  Resource
# limits come from scripts/config.sh.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
# shellcheck source=../config.sh source-path=SCRIPTDIR
. "$repo/scripts/config.sh"

[ $# -eq 1 ] || { echo "usage: gen-manifests.sh OUTDIR" >&2; exit 2; }
mkdir -p "$1"
out=$(cd "$1" && pwd)

# shellcheck disable=SC2016 # expanded by the container shell
curve_podman run --rm --name curve-phase2-manifest --network=none \
	-v curve-sources:/sources:ro -v "$out:/out:rw,Z" -e "JOBS=$JOBS" \
	localhost/curve/base:phase0 nice -n "$CURVE_NICE" sh -c '
set -eu
list() {
	pkg=$1
	( cd "/dest/$pkg" && find . ! -type d | sed "s|^\.||" | sort
	  find . -type d | sed "s|^\.||; /^\$/d; s|^|d |" | sort ) >"/out/$pkg.files"
}
prep() {
	pkg=$1; tb=$2
	rm -rf "/work/$pkg" "/dest/$pkg"
	mkdir -p "/work/$pkg" "/dest/$pkg"
	tar -xf "/sources/$tb" -C "/work/$pkg" --strip-components=1
	cd "/work/$pkg"
}

prep tar tar-1.35.tar.xz
FORCE_UNSAFE_CONFIGURE=1 ./configure --prefix=/usr >/out/tar.configure.log 2>&1
make -j"$JOBS" >/out/tar.make.log 2>&1
make install DESTDIR=/dest/tar >/out/tar.install.log 2>&1
make -C doc install-html docdir=/usr/share/doc/tar-1.35 DESTDIR=/dest/tar >>/out/tar.install.log 2>&1
list tar; cd /

prep gzip gzip-1.14.tar.xz
./configure --prefix=/usr >/out/gzip.configure.log 2>&1
make -j"$JOBS" >/out/gzip.make.log 2>&1
make install DESTDIR=/dest/gzip >/out/gzip.install.log 2>&1
list gzip; cd /

# bzip2 as in the book: the documentation patch, relative links, shared
# library and the shared build of the program.
prep bzip2 bzip2-1.0.8.tar.gz
patch -Np1 -i /sources/bzip2-1.0.8-install_docs-1.patch >/out/bzip2.patch.log
sed -i "s@\(ln -s -f \)\$(PREFIX)/bin/@\1@" Makefile
sed -i "s@(PREFIX)/man@(PREFIX)/share/man@g" Makefile
make -f Makefile-libbz2_so >/out/bzip2.make.log 2>&1
make clean >>/out/bzip2.make.log 2>&1
make -j"$JOBS" >>/out/bzip2.make.log 2>&1
D=/dest/bzip2
mkdir -p $D/usr/lib
make PREFIX=$D/usr install >/out/bzip2.install.log 2>&1
cp -a libbz2.so.* $D/usr/lib
ln -s libbz2.so.1.0.8 $D/usr/lib/libbz2.so
cp bzip2-shared $D/usr/bin/bzip2
for i in bzcat bunzip2; do ln -sf bzip2 $D/usr/bin/$i; done
rm -f $D/usr/lib/libbz2.a
list bzip2; cd /

prep xz xz-5.8.1.tar.xz
./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/xz-5.8.1 >/out/xz.configure.log 2>&1
make -j"$JOBS" >/out/xz.make.log 2>&1
make install DESTDIR=/dest/xz >/out/xz.install.log 2>&1
list xz; cd /

prep patch patch-2.8.tar.xz
./configure --prefix=/usr >/out/patch.configure.log 2>&1
make -j"$JOBS" >/out/patch.make.log 2>&1
make install DESTDIR=/dest/patch >/out/patch.install.log 2>&1
list patch; cd /

prep diffutils diffutils-3.12.tar.xz
./configure --prefix=/usr >/out/diffutils.configure.log 2>&1
make -j"$JOBS" >/out/diffutils.make.log 2>&1
make install DESTDIR=/dest/diffutils >/out/diffutils.install.log 2>&1
list diffutils; cd /

# The script subsets: the program names (in /usr/bin) and their man pages.
grep -E "/(xzdiff|xzgrep|xzless|xzmore|lzcmp|lzdiff|lzegrep|lzfgrep|lzgrep|lzless|lzmore|xzcmp|xzegrep|xzfgrep)(\.1)?\$" \
	/out/xz.files >/out/xz-scripts.files
grep -E "/(bzdiff|bzgrep|bzmore|bzcmp|bzegrep|bzfgrep|bzless)(\.1)?\$" \
	/out/bzip2.files >/out/bzip2-scripts.files
'
