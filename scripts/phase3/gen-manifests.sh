#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# List the files that the GNU coreutils, findutils, grep, sed, gawk,
# procps-ng and psmisc packages install in localhost/curve/base:phase0.  Each
# package is built from the verified LFS tarball in volume curve-sources with
# the options and the follow-up steps of the LFS book (chapter 8), and
# installed into a DESTDIR; only the resulting path list is kept.  The
# packages are treated as black boxes: nothing in them is read.
#
#   gen-manifests.sh OUTDIR
#
# Writes OUTDIR/<package>.files for the seven packages, one path per line
# (files and symlinks; directories are prefixed with "d "), in the format of
# scripts/phase2/gen-manifests.sh.  The build logs are written to OUTDIR as
# well; only the .files files belong in scripts/phase3/manifests.
#
# Runs in a disposable container named curve-phase3v-manifest.  Resource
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
curve_podman run --rm --name curve-phase3v-manifest --network=none \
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

# coreutils: the book applies the two patches, rebuilds the configure
# script, leaves kill and uptime to util-linux and procps-ng, and moves
# chroot and its manual page.
prep coreutils coreutils-9.7.tar.xz
patch -Np1 -i /sources/coreutils-9.7-upstream_fix-1.patch >/out/coreutils.patch.log
patch -Np1 -i /sources/coreutils-9.7-i18n-1.patch >>/out/coreutils.patch.log
autoreconf -fv >/out/coreutils.autoreconf.log 2>&1
automake -af >>/out/coreutils.autoreconf.log 2>&1
FORCE_UNSAFE_CONFIGURE=1 ./configure --prefix=/usr --enable-no-install-program=kill,uptime >/out/coreutils.configure.log 2>&1
make -j"$JOBS" >/out/coreutils.make.log 2>&1
make install DESTDIR=/dest/coreutils >/out/coreutils.install.log 2>&1
D=/dest/coreutils
mkdir -p $D/usr/sbin $D/usr/share/man/man8
mv $D/usr/bin/chroot $D/usr/sbin/
mv $D/usr/share/man/man1/chroot.1 $D/usr/share/man/man8/chroot.8
sed -i "s/\"1\"/\"8\"/" $D/usr/share/man/man8/chroot.8
list coreutils; cd /

prep findutils findutils-4.10.0.tar.xz
./configure --prefix=/usr --localstatedir=/var/lib/locate >/out/findutils.configure.log 2>&1
make -j"$JOBS" >/out/findutils.make.log 2>&1
make install DESTDIR=/dest/findutils >/out/findutils.install.log 2>&1
list findutils; cd /

# grep: the book comments out the warning of egrep and fgrep.
prep grep grep-3.12.tar.xz
sed -i "s/echo/#echo/" src/egrep.sh
./configure --prefix=/usr >/out/grep.configure.log 2>&1
make -j"$JOBS" >/out/grep.make.log 2>&1
make install DESTDIR=/dest/grep >/out/grep.install.log 2>&1
list grep; cd /

# sed: the book also builds and installs the HTML manual.
prep sed sed-4.9.tar.xz
./configure --prefix=/usr >/out/sed.configure.log 2>&1
make -j"$JOBS" >/out/sed.make.log 2>&1
make html >>/out/sed.make.log 2>&1
make install DESTDIR=/dest/sed >/out/sed.install.log 2>&1
install -d -m755 /dest/sed/usr/share/doc/sed-4.9
install -m644 doc/sed.html /dest/sed/usr/share/doc/sed-4.9
list sed; cd /

# gawk: the book skips the extras directory, links awk.1 and copies the
# documents that make install leaves out.
prep gawk gawk-5.3.2.tar.xz
sed -i "s/extras//" Makefile.in
./configure --prefix=/usr >/out/gawk.configure.log 2>&1
make -j"$JOBS" >/out/gawk.make.log 2>&1
make install DESTDIR=/dest/gawk >/out/gawk.install.log 2>&1
D=/dest/gawk
ln -s gawk.1 $D/usr/share/man/man1/awk.1
mkdir -p $D/usr/share/doc/gawk-5.3.2
cp doc/awkforai.txt doc/*.eps doc/*.pdf doc/*.jpg $D/usr/share/doc/gawk-5.3.2
list gawk; cd /

prep procps-ng procps-ng-4.0.5.tar.xz
./configure --prefix=/usr --docdir=/usr/share/doc/procps-ng-4.0.5 --disable-static \
	--disable-kill --enable-watch8bit >/out/procps-ng.configure.log 2>&1
make -j"$JOBS" >/out/procps-ng.make.log 2>&1
make install DESTDIR=/dest/procps-ng >/out/procps-ng.install.log 2>&1
list procps-ng; cd /

prep psmisc psmisc-23.7.tar.xz
./configure --prefix=/usr >/out/psmisc.configure.log 2>&1
make -j"$JOBS" >/out/psmisc.make.log 2>&1
make install DESTDIR=/dest/psmisc >/out/psmisc.install.log 2>&1
list psmisc; cd /
'
