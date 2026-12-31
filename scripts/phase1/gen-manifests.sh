#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# List the files that the GNU texinfo, gettext, groff and man-db packages
# install in localhost/curve/base:phase0.  Each package is built from the
# verified LFS tarball in volume curve-sources with the book's configure
# options and installed into a DESTDIR; only the resulting path list is kept.
# The packages are treated as black boxes: nothing in them is read.
#
#   gen-manifests.sh OUTDIR
#
# Writes OUTDIR/<package>.files, one path per line (files and symlinks,
# prefixed with "d " for directories).  Runs in a disposable container named
# curve-phase1-manifest.  Resource limits come from scripts/config.sh.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
# shellcheck source=../config.sh source-path=SCRIPTDIR
. "$repo/scripts/config.sh"

[ $# -eq 1 ] || { echo "usage: gen-manifests.sh OUTDIR" >&2; exit 2; }
mkdir -p "$1"
out=$(cd "$1" && pwd)

# shellcheck disable=SC2016 # expanded by the container shell
curve_podman run --rm --name curve-phase1-manifest --network=none \
	-v curve-sources:/sources:ro -v "$out:/out:rw,Z" -e "JOBS=$JOBS" \
	localhost/curve/base:phase0 nice -n "$CURVE_NICE" sh -c '
set -eu
build() {
	pkg=$1; tb=$2; shift 2
	rm -rf "/work/$pkg" "/dest/$pkg"
	mkdir -p "/work/$pkg" "/dest/$pkg"
	tar -xf "/sources/$tb" -C "/work/$pkg" --strip-components=1
	cd "/work/$pkg"
	./configure "$@" >"/out/$pkg.configure.log" 2>&1
	make -j"$JOBS" >"/out/$pkg.make.log" 2>&1
	make install DESTDIR="/dest/$pkg" >"/out/$pkg.install.log" 2>&1
	if [ "$pkg" = texinfo ]; then
		make TEXMF=/usr/share/texmf install-tex DESTDIR="/dest/$pkg" >>"/out/$pkg.install.log" 2>&1
	fi
	( cd "/dest/$pkg" && find . ! -type d | sed "s|^\.||" | sort
	  find . -type d | sed "s|^\.||; /^\$/d; s|^|d |" | sort ) >"/out/$pkg.files"
	cd /
}
build texinfo texinfo-7.2.tar.xz --prefix=/usr
build gettext gettext-0.26.tar.xz --prefix=/usr --disable-static --docdir=/usr/share/doc/gettext-0.26
build groff groff-1.23.0.tar.gz --prefix=/usr
build man-db man-db-2.13.1.tar.xz --prefix=/usr --docdir=/usr/share/doc/man-db-2.13.1 \
	--sysconfdir=/etc --disable-setuid --enable-cache-owner=bin \
	--with-browser=/usr/bin/lynx --with-vgrind=/usr/bin/vgrind --with-grap=/usr/bin/grap \
	--with-systemdtmpfilesdir= --with-systemdsystemunitdir=
'
