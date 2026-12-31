#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# List the files that the packages removed in Phase 4 install in
# localhost/curve/base:phase0: bash 5.3, sysvinit 3.14, systemd udev 257.8
# (with udev-lfs-20230818 and its man pages), sysklogd 2.7.2 and kmod 34.2.
# Each package is built from the verified LFS tarball in volume curve-sources
# with the options of the LFS book (chapter 8) and installed into a DESTDIR;
# only the resulting path lists are kept.  The packages are treated as black
# boxes: nothing in them is read.
#
#   gen-manifests.sh OUTDIR [PKG...]
#
# PKG defaults to: bash sysvinit udev sysklogd kmod.  Writes OUTDIR/PKG.files,
# one path per line (files and symlinks; directories are prefixed with "d "),
# in the format of scripts/phase3/gen-manifests.sh.  The build logs are written
# to OUTDIR as well; only *.files belong in scripts/phase4/manifests.
#
# Runs in a disposable container named curve-p4-manifest.  Resource limits
# come from scripts/config.sh.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
# shellcheck source=../config.sh source-path=SCRIPTDIR
. "$repo/scripts/config.sh"

[ $# -ge 1 ] || { echo "usage: gen-manifests.sh OUTDIR [PKG...]" >&2; exit 2; }
mkdir -p "$1"
out=$(cd "$1" && pwd)
shift
[ $# -gt 0 ] || set -- bash sysvinit udev sysklogd kmod

# shellcheck disable=SC2016 # expanded by the container shell
curve_podman run --rm --name curve-p4-manifest --network=none \
	-v curve-sources:/sources:ro -v "$out:/out:rw,Z" -e "JOBS=$JOBS" \
	localhost/curve/base:phase0 nice -n "$CURVE_NICE" sh -c '
set -eu

emit_files() {
	pkg=$1
	cd "/dest/$pkg"
	( find . ! -type d | sed "s|^\.||" | LC_ALL=C sort
	  find . -type d | sed "s|^\.||; /^\$/d; s|^|d |" | LC_ALL=C sort ) >"/out/$pkg.files"
}

for pkg in "$@"; do
	rm -rf "/work/$pkg" "/dest/$pkg"
	mkdir -p "/work/$pkg" "/dest/$pkg"
	case $pkg in
	bash)
		tar -xf /sources/bash-5.3.tar.gz -C /work/bash --strip-components=1
		cd /work/bash
		./configure --prefix=/usr --without-bash-malloc --with-installed-readline \
			--docdir=/usr/share/doc/bash-5.3 >/out/bash.configure.log 2>&1
		make -j"$JOBS" >/out/bash.make.log 2>&1
		make install DESTDIR=/dest/bash >/out/bash.install.log 2>&1
		emit_files bash
		;;
	sysvinit)
		tar -xf /sources/sysvinit-3.14.tar.xz -C /work/sysvinit --strip-components=1
		cd /work/sysvinit
		patch -Np1 -i /sources/sysvinit-3.14-consolidated-1.patch >/out/sysvinit.patch.log 2>&1
		make -j"$JOBS" >/out/sysvinit.make.log 2>&1
		make install ROOT=/dest/sysvinit DESTDIR=/dest/sysvinit >/out/sysvinit.install.log 2>&1
		emit_files sysvinit
		;;
	sysklogd)
		tar -xf /sources/sysklogd-2.7.2.tar.gz -C /work/sysklogd --strip-components=1
		cd /work/sysklogd
		./configure --prefix=/usr --sysconfdir=/etc --runstatedir=/run \
			--without-logger --disable-static \
			--docdir=/usr/share/doc/sysklogd-2.7.2 >/out/sysklogd.configure.log 2>&1
		make -j"$JOBS" >/out/sysklogd.make.log 2>&1
		make install DESTDIR=/dest/sysklogd >/out/sysklogd.install.log 2>&1
		mkdir -p /dest/sysklogd/etc
		: >/dest/sysklogd/etc/syslog.conf
		emit_files sysklogd
		;;
	kmod)
		tar -xf /sources/kmod-34.2.tar.xz -C /work/kmod --strip-components=1
		mkdir -p /work/kmod/build
		cd /work/kmod/build
		meson setup --prefix=/usr .. --buildtype=release -Dmanpages=false >/out/kmod.meson.log 2>&1
		ninja -j"$JOBS" >/out/kmod.ninja.log 2>&1
		DESTDIR=/dest/kmod ninja install >/out/kmod.install.log 2>&1
		emit_files kmod
		;;
	udev)
		tar -xf /sources/systemd-257.8.tar.gz -C /work/udev --strip-components=1
		cd /work/udev
		sed -e '\''s/GROUP="render"/GROUP="video"/'\'' \
		    -e '\''s/GROUP="sgx", //'\'' \
		    -i rules.d/50-udev-default.rules.in
		sed -i '\''/systemd-sysctl/s/^/#/'\'' rules.d/99-systemd.rules.in
		sed -e '\''/NETWORK_DIRS/s/systemd/udev/'\'' \
		    -i src/libsystemd/sd-network/network-util.h
		mkdir -p build
		cd build
		meson setup .. --prefix=/usr --buildtype=release -Dmode=release \
			-Ddev-kvm-mode=0660 -Dlink-udev-shared=false \
			-Dlogind=false -Dvconsole=false >/out/udev.meson.log 2>&1
		udev_helpers=$(grep "'\''name'\'' :" ../src/udev/meson.build | \
			awk '\''{print $3}'\'' | tr -d ",'\''" | grep -v '\''udevadm'\'')
		# shellcheck disable=SC2046,SC2086
		ninja -j"$JOBS" udevadm systemd-hwdb \
			$(ninja -n | grep -Eo '\''(src/(lib)?udev|rules.d|hwdb.d)/[^ ]*'\'') \
			$(realpath libudev.so --relative-to .) \
			$udev_helpers >/out/udev.ninja.log 2>&1
		D=/dest/udev
		install -m755 -d "$D/usr/bin" "$D/usr/sbin" "$D/usr/lib" "$D/usr/include" \
			"$D/usr/lib/pkgconfig" "$D/usr/share/pkgconfig" "$D/usr/share/man" \
			"$D/usr/lib/udev/hwdb.d" "$D/usr/lib/udev/rules.d" "$D/usr/lib/udev/network" \
			"$D/etc/udev/hwdb.d" "$D/etc/udev/rules.d" "$D/etc/udev/network"
		install -m755 udevadm "$D/usr/bin/"
		install -m755 systemd-hwdb "$D/usr/bin/udev-hwdb"
		ln -sfn ../bin/udevadm "$D/usr/sbin/udevd"
		cp -a libudev.so libudev.so.*[0-9] "$D/usr/lib/"
		install -m644 ../src/libudev/libudev.h "$D/usr/include/"
		install -m644 src/libudev/*.pc "$D/usr/lib/pkgconfig/"
		install -m644 src/udev/*.pc "$D/usr/share/pkgconfig/"
		install -m644 ../src/udev/udev.conf "$D/etc/udev/"
		install -m644 rules.d/* ../rules.d/README "$D/usr/lib/udev/rules.d/"
		# shellcheck disable=SC2046
		install -m644 $(find ../rules.d/*.rules -not -name '\''*power-switch*'\'') "$D/usr/lib/udev/rules.d/"
		install -m644 hwdb.d/* ../hwdb.d/*.hwdb ../hwdb.d/README "$D/usr/lib/udev/hwdb.d/"
		# shellcheck disable=SC2086
		install -m755 $udev_helpers "$D/usr/lib/udev/"
		install -m644 ../network/99-default.link "$D/usr/lib/udev/network/"
		tar -xf /sources/udev-lfs-20230818.tar.xz
		make -f udev-lfs-20230818/Makefile.lfs DESTDIR="$D" install >/out/udev.lfs.log 2>&1
		tar -xf /sources/systemd-man-pages-257.8.tar.xz --no-same-owner --strip-components=1 \
			-C "$D/usr/share/man" --wildcards '\''*/udev*'\'' '\''*/libudev*'\'' \
			'\''*/systemd.link.5'\'' '\''*/systemd-hwdb.8'\'' '\''*/systemd-udevd.service.8'\''
		sed '\''s|systemd/network|udev/network|'\'' "$D/usr/share/man/man5/systemd.link.5" >"$D/usr/share/man/man5/udev.link.5"
		sed '\''s/systemd\(\\\?-\)/udev\1/'\'' "$D/usr/share/man/man8/systemd-hwdb.8" >"$D/usr/share/man/man8/udev-hwdb.8"
		sed '\''s|lib.*udevd|sbin/udevd|'\'' "$D/usr/share/man/man8/systemd-udevd.service.8" >"$D/usr/share/man/man8/udevd.8"
		rm -f "$D"/usr/share/man/man*/systemd*
		: >"$D/etc/udev/hwdb.bin"
		emit_files udev
		;;
	*)
		echo "unknown package $pkg" >&2
		exit 2
		;;
	esac
done
' sh "$@"
