#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Generate the file manifests for the 13 LFS packages removed in Phase 5:
# bison 3.8.2, remaining gettext 0.26 libraries/headers, m4 1.4.20,
# ninja 1.13.1, libtool 2.5.4, make 4.4.1, elfutils libelf 0.193,
# binutils 2.45, gcc 15.2.0, gmp 6.3.0, mpfr 4.2.2, mpc 1.3.1 and gperf 3.3.
#
# Each package (except gettext, derived directly from scripts/phase1/manifests/
# gettext.files) is built as a black box from the verified LFS tarball in
# volume curve-sources with the Chapter 8 configure/install steps into a
# DESTDIR; only the resulting path lists are kept.
#
#   gen-manifests.sh OUTDIR [PKG...]
#
# Runs in a disposable container named curve-p5-manifest with resource limits
# from scripts/config.sh.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
# shellcheck source=../config.sh source-path=SCRIPTDIR
. "$repo/scripts/config.sh"

[ $# -ge 1 ] || { echo "usage: gen-manifests.sh OUTDIR [PKG...]" >&2; exit 2; }
mkdir -p "$1"
out=$(cd "$1" && pwd)
shift
[ $# -gt 0 ] || set -- gettext m4 gmp mpfr mpc binutils gcc bison libtool gperf libelf ninja make

# Extract gettext's remaining runtime library/header lines from Phase 1's manifest.
for req in "$@"; do
	if [ "$req" = gettext ]; then
		awk '
		/^\/usr\/lib\/lib/ || /^\/usr\/lib\/preloadable_libintl\.so$/ || /^\/usr\/include\// || /^d \/usr\/(lib|include)/ {
			print
		}
		' "$repo/scripts/phase1/manifests/gettext.files" >"$out/gettext.files"
	fi
done

# Filter out gettext before running the container build loop.
rem=
for req in "$@"; do
	[ "$req" = gettext ] && continue
	rem="$rem $req"
done
[ -n "$rem" ] || exit 0

# shellcheck disable=SC2016,SC2086 # $rem is space-separated package names; inner script expands inside container
curve_podman run --rm --name curve-p5-manifest --network=none \
	-v curve-sources:/sources:ro -v "$out:/out:rw,Z" -e "JOBS=$JOBS" \
	localhost/curve/base:phase0 nice -n "$CURVE_NICE" sh -c '
set -eu

emit_files() {
	pkg=$1
	cd "/dest/$pkg"
	( find . ! -type d | sed "s|^\.||" | LC_ALL=C sort
	  find . -type d | sed "s|^\.||; /^\$/d; s|^|d |" | LC_ALL=C sort ) >"/out/$pkg.files"
}

prep() {
	pkg=$1; tb=$2
	rm -rf "/work/$pkg" "/dest/$pkg"
	mkdir -p "/work/$pkg" "/dest/$pkg"
	tar -xf "/sources/$tb" -C "/work/$pkg" --strip-components=1
	cd "/work/$pkg"
}

for pkg in "$@"; do
	echo "=== manifest: $pkg ==="
	case $pkg in
	m4)
		prep m4 m4-1.4.20.tar.xz
		./configure --prefix=/usr >/out/m4.configure.log 2>&1
		make -j"$JOBS" >/out/m4.make.log 2>&1
		make install DESTDIR=/dest/m4 >/out/m4.install.log 2>&1
		emit_files m4
		;;
	gmp)
		prep gmp gmp-6.3.0.tar.xz
		sed -i "/long long t1;/,+1s/()/(...)/" configure
		./configure --prefix=/usr --enable-cxx --disable-static \
			--docdir=/usr/share/doc/gmp-6.3.0 >/out/gmp.configure.log 2>&1
		make -j"$JOBS" >/out/gmp.make.log 2>&1
		make html >>/out/gmp.make.log 2>&1
		make install DESTDIR=/dest/gmp >/out/gmp.install.log 2>&1
		make install-html DESTDIR=/dest/gmp >>/out/gmp.install.log 2>&1
		emit_files gmp
		;;
	mpfr)
		prep mpfr mpfr-4.2.2.tar.xz
		./configure --prefix=/usr --disable-static --enable-thread-safe \
			--docdir=/usr/share/doc/mpfr-4.2.2 >/out/mpfr.configure.log 2>&1
		make -j"$JOBS" >/out/mpfr.make.log 2>&1
		make html >>/out/mpfr.make.log 2>&1
		make install DESTDIR=/dest/mpfr >/out/mpfr.install.log 2>&1
		make install-html DESTDIR=/dest/mpfr >>/out/mpfr.install.log 2>&1
		emit_files mpfr
		;;
	mpc)
		prep mpc mpc-1.3.1.tar.gz
		./configure --prefix=/usr --disable-static \
			--docdir=/usr/share/doc/mpc-1.3.1 >/out/mpc.configure.log 2>&1
		make -j"$JOBS" >/out/mpc.make.log 2>&1
		make html >>/out/mpc.make.log 2>&1
		make install DESTDIR=/dest/mpc >/out/mpc.install.log 2>&1
		make install-html DESTDIR=/dest/mpc >>/out/mpc.install.log 2>&1
		emit_files mpc
		;;
	binutils)
		prep binutils binutils-2.45.tar.xz
		mkdir -p build && cd build
		../configure --prefix=/usr --sysconfdir=/etc --enable-ld=default \
			--enable-plugins --enable-shared --disable-werror \
			--enable-64-bit-bfd --enable-new-dtags --with-system-zlib \
			--enable-default-hash-style=gnu >/out/binutils.configure.log 2>&1
		make -j"$JOBS" tooldir=/usr >/out/binutils.make.log 2>&1
		make tooldir=/usr DESTDIR=/dest/binutils install >/out/binutils.install.log 2>&1
		rm -rf /dest/binutils/usr/lib/libbfd.a \
			/dest/binutils/usr/lib/libctf.a \
			/dest/binutils/usr/lib/libctf-nobfd.a \
			/dest/binutils/usr/lib/libgprofng.a \
			/dest/binutils/usr/lib/libopcodes.a \
			/dest/binutils/usr/lib/libsframe.a \
			/dest/binutils/usr/share/doc/gprofng
		emit_files binutils
		;;
	gcc)
		prep gcc gcc-15.2.0.tar.xz
		sed -e "/m64=/s/lib64/lib/" -i.orig gcc/config/i386/t-linux64
		mkdir -p build && cd build
		../configure --prefix=/usr LD=ld --enable-languages=c,c++ \
			--enable-default-pie --enable-default-ssp --enable-host-pie \
			--disable-multilib --disable-bootstrap --disable-fixincludes \
			--with-system-zlib >/out/gcc.configure.log 2>&1
		make -j"$JOBS" >/out/gcc.make.log 2>&1
		make DESTDIR=/dest/gcc install >/out/gcc.install.log 2>&1
		D=/dest/gcc
		mkdir -p "$D/usr/lib/bfd-plugins" "$D/usr/share/gdb/auto-load/usr/lib" "$D/usr/share/man/man1"
		ln -sf ../bin/cpp "$D/usr/lib/cpp"
		ln -sf gcc "$D/usr/bin/cc"
		ln -sf gcc.1 "$D/usr/share/man/man1/cc.1"
		mach=$(gcc -dumpmachine)
		ln -sf "../../libexec/gcc/$mach/15.2.0/liblto_plugin.so" "$D/usr/lib/bfd-plugins/liblto_plugin.so"
		for gf in "$D"/usr/lib/*gdb.py; do
			[ -e "$gf" ] || continue
			mv "$gf" "$D/usr/share/gdb/auto-load/usr/lib/"
		done
		emit_files gcc
		;;
	bison)
		prep bison bison-3.8.2.tar.xz
		./configure --prefix=/usr --docdir=/usr/share/doc/bison-3.8.2 >/out/bison.configure.log 2>&1
		make -j"$JOBS" >/out/bison.make.log 2>&1
		make install DESTDIR=/dest/bison >/out/bison.install.log 2>&1
		emit_files bison
		;;
	libtool)
		prep libtool libtool-2.5.4.tar.xz
		./configure --prefix=/usr >/out/libtool.configure.log 2>&1
		make -j"$JOBS" >/out/libtool.make.log 2>&1
		make install DESTDIR=/dest/libtool >/out/libtool.install.log 2>&1
		rm -f /dest/libtool/usr/lib/libltdl.a
		emit_files libtool
		;;
	gperf)
		prep gperf gperf-3.3.tar.gz
		./configure --prefix=/usr --docdir=/usr/share/doc/gperf-3.3 >/out/gperf.configure.log 2>&1
		make -j"$JOBS" >/out/gperf.make.log 2>&1
		make install DESTDIR=/dest/gperf >/out/gperf.install.log 2>&1
		emit_files gperf
		;;
	libelf)
		prep libelf elfutils-0.193.tar.bz2
		./configure --prefix=/usr --disable-debuginfod --enable-libdebuginfod=dummy >/out/libelf.configure.log 2>&1
		make -j"$JOBS" >/out/libelf.make.log 2>&1
		make -C libelf DESTDIR=/dest/libelf install >/out/libelf.install.log 2>&1
		mkdir -p /dest/libelf/usr/lib/pkgconfig
		install -m644 config/libelf.pc /dest/libelf/usr/lib/pkgconfig/libelf.pc
		rm -f /dest/libelf/usr/lib/libelf.a
		emit_files libelf
		;;
	ninja)
		prep ninja ninja-1.13.1.tar.gz
		python3 configure.py --bootstrap >/out/ninja.build.log 2>&1
		install -Dm755 ninja /dest/ninja/usr/bin/ninja
		install -Dm644 misc/bash-completion /dest/ninja/usr/share/bash-completion/completions/ninja
		install -Dm644 misc/zsh-completion /dest/ninja/usr/share/zsh/site-functions/_ninja
		emit_files ninja
		;;
	make)
		prep make make-4.4.1.tar.gz
		./configure --prefix=/usr >/out/make.configure.log 2>&1
		make -j"$JOBS" >/out/make.make.log 2>&1
		make install DESTDIR=/dest/make >/out/make.install.log 2>&1
		emit_files make
		;;
	*)
		echo "unknown package $pkg" >&2
		exit 2
		;;
	esac
	rm -rf "/work/$pkg" "/dest/$pkg"
done
' sh $rem
