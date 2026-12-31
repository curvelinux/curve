#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Build oksh from the archive in /src and install it into /stage, from where
# containers/Containerfile.phase4 copies it into the image.  Runs in the
# "build" stage of the Containerfile.  Files (the Containerfile copies them;
# make-context.sh writes the context):
#
#   /src/oksh-7.9.tar.gz      the pinned archive (digest in /phase4/sources.list)
#   /phase4/patches/oksh/     patches, applied in name order with patch -p1
#
# oksh is built without curses (./configure --disable-curses; patch 0001 makes
# that build compile) and installed under /opt/curve:
#
#   /opt/curve/bin/oksh        the shell
#   /opt/curve/bin/sh          link to oksh
#   /opt/curve/share/man/man1  oksh(1) and sh(1)
#   /usr/share/licenses/oksh   LEGAL and the notices of the files that carry
#                              a license header and are compiled in
#
# The build runs twice, in two directories, and the two binaries must be
# identical.  Environment: JOBS (default 8).
set -eu

: "${JOBS:=8}"
PREFIX=/opt/curve
STAGE=/stage
SRC=/src
B=/build
OKSH=oksh-7.9
export MAKEFLAGS=
LC_ALL=C.UTF-8
export LC_ALL
umask 022

note() { printf '== %s\n' "$*"; }
die() { echo "build-tools: $*" >&2; exit 1; }

# The archive must be the pinned one.
want=$(awk -v n="$OKSH.tar.gz" '$0 !~ /^#/ && $1 == n { print $2 }' /phase4/sources.list)
[ -n "$want" ] || die "$OKSH.tar.gz is not in sources.list"
got=$(sha256sum "$SRC/$OKSH.tar.gz" | cut -d' ' -f1)
[ "$got" = "$want" ] || die "$OKSH.tar.gz has digest $got, expected $want"
echo "$OKSH.tar.gz sha256 $got"

# build NAME: unpack, patch, configure, compile in $B/NAME.
build() {
	d=$B/$1
	rm -rf "$d"
	mkdir -p "$d"
	tar -xzf "$SRC/$OKSH.tar.gz" -C "$d" --strip-components=1
	(
		cd "$d"
		for p in /phase4/patches/oksh/*.patch; do
			[ -e "$p" ] || die "no patches in /phase4/patches/oksh"
			echo "patch ${p##*/}"
			patch -p1 <"$p" >/dev/null
		done
		./configure --prefix="$PREFIX" --disable-curses \
			--cflags="-O2 -Wall -ffile-prefix-map=$d=." >configure.log 2>&1 \
			|| { cat configure.log; die "configure failed"; }
		make -j"$JOBS" >make.log 2>&1 || { tail -n 40 make.log; die "make failed"; }
		if grep -q -E 'warning:' make.log; then
			echo "compiler warnings:"
			grep -E 'warning:' make.log | sort | uniq -c | sort -rn | head -n 20
		fi
	)
}

note "oksh (first build)"
build a
note "oksh (second build, other directory)"
build b
cmp "$B/a/oksh" "$B/b/oksh" || die "two builds of oksh differ"
echo "reproducible: $(sha256sum "$B/a/oksh" | cut -d' ' -f1)  oksh"

# No curses, no readline: the C library only.
needed=$(readelf -d "$B/a/oksh" | sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p' | tr '\n' ' ')
echo "oksh needs: $needed"
for l in $needed; do
	case $l in
	libc.so.6) ;;
	*) die "oksh needs $l" ;;
	esac
done

note install
mkdir -p "$STAGE$PREFIX/bin" "$STAGE$PREFIX/share/man/man1" "$STAGE/var/lib/curve-build"
install -m 755 -s "$B/a/oksh" "$STAGE$PREFIX/bin/oksh"
ln -s oksh "$STAGE$PREFIX/bin/sh"
install -m 644 "$B/a/oksh.1" "$B/a/sh.1" "$STAGE$PREFIX/share/man/man1/"

# ---- license notices
# LEGAL says that most of the code is in the public domain and names the
# files with other terms.  The ISC and University of California notices of
# the files that are compiled in must stay with the binary; each is taken
# from the first comment block that has a Copyright line.
note notices
L=$STAGE/usr/share/licenses/oksh
mkdir -p "$L"
install -m 644 "$B/a/LEGAL" "$L/LEGAL"
first_comment() {
	awk '/^\/\*/ { on = 1; buf = "" }
	on { buf = buf $0 "\n" }
	on && /\*\// { on = 0; if (buf ~ /Copyright/) { printf "%s", buf; exit } }' "$1"
}
{
	printf 'Notices of the files of oksh that carry their own license, in the order of\n'
	printf 'the oksh sources.  The rest of oksh is in the public domain (see LEGAL).\n'
	for f in asprintf.c confstr.c issetugid.c reallocarray.c siglist.c signame.c strlcat.c strlcpy.c \
		strtonum.c sys-queue.h unvis.c vis.c vis.h; do
		n=$(first_comment "$B/a/$f" | wc -l)
		[ "$n" -gt 5 ] || die "no notice in $f"
		printf '\n==== %s\n' "$f"
		first_comment "$B/a/$f"
	done
	printf '\n==== sh.1\n'
	sed -n '/^\.\\"/p' "$B/a/sh.1" | head -n 20
} >"$L/NOTICES"
grep -q 'Regents of the University of California' "$L/NOTICES" || die "NOTICES lacks the University of California text"
grep -q 'Permission to use, copy, modify' "$L/NOTICES" || die "NOTICES lacks the ISC text"
chmod 644 "$L/NOTICES"

# ---- libcurl, the core package of ADR 0040: the package built by repoc-build
# from the curl recipe.  Its digest is checked against sources.list, and its
# metadata files are left out.
note libcurl
pkg=libcurl-8.23.0-1-x86_64.pkg.tar.zst
want=$(awk -v n="$pkg" '$0 !~ /^#/ && $1 == n { print $2 }' /phase4/sources.list)
[ -n "$want" ] || die "$pkg is not in sources.list"
got=$(sha256sum "$SRC/$pkg" | cut -d' ' -f1)
[ "$got" = "$want" ] || die "$pkg digest $got, expected $want"
bsdtar -xpf "$SRC/$pkg" -C "$STAGE" --exclude '.[A-Z]*'
[ -e "$STAGE/usr/lib/libcurl.so.4" ] || die "libcurl did not install usr/lib/libcurl.so.4"

# ---- repoc, the package builder (ADR 0029): the package built by repoc-build.
note repoc
pkg=repoc-0.1.0-2-x86_64.pkg.tar.zst
want=$(awk -v n="$pkg" '$0 !~ /^#/ && $1 == n { print $2 }' /phase4/sources.list)
[ -n "$want" ] || die "$pkg is not in sources.list"
got=$(sha256sum "$SRC/$pkg" | cut -d' ' -f1)
[ "$got" = "$want" ] || die "$pkg digest $got, expected $want"
bsdtar -xpf "$SRC/$pkg" -C "$STAGE" --exclude '.[A-Z]*'
[ -x "$STAGE/usr/bin/repoc" ] || die "repoc did not install usr/bin/repoc"

note "repoc license-policy.conf"
pol=license-policy.conf
want=$(awk -v n="$pol" '$0 !~ /^#/ && $1 == n { print $2 }' /phase4/sources.list)
[ -n "$want" ] || die "$pol is not in sources.list"
got=$(sha256sum "$SRC/$pol" | cut -d' ' -f1)
[ "$got" = "$want" ] || die "$pol digest $got, expected $want"
mkdir -p "$STAGE/usr/share/repoc"
install -m 644 "$SRC/$pol" "$STAGE/usr/share/repoc/license-policy.conf"

# ---- CA bundle (docs/license-policy.rst, the Mozilla root list exception).
# Generated from the pinned certdata.txt by scripts/phase4/ca-bundle; the
# digest is checked against sources.list.
note ca-bundle
pem=ca-bundle-mozilla-certdata.pem
want=$(awk -v n="$pem" '$0 !~ /^#/ && $1 == n { print $2 }' /phase4/sources.list)
[ -n "$want" ] || die "$pem is not in sources.list"
got=$(sha256sum "$SRC/$pem" | cut -d' ' -f1)
[ "$got" = "$want" ] || die "$pem digest $got, expected $want"
mkdir -p "$STAGE/etc/ssl"
install -m 644 "$SRC/$pem" "$STAGE/etc/ssl/cert.pem"

# ---- curio (ADR 0038): pinned Phase 4 revision with hardened getty, modprobe,
# syslogd and klogd, plus links for killall5, insmod, rmmod, lsmod and modinfo.
note curio
curio_want=$(tr -d ' \t\r\n' </phase4/curio.rev)
curio_got=$(gzip -dc "$SRC/curio.tar.gz" | head -c 4096 | grep -a -o 'comment=[0-9a-f]*' | head -n 1 | cut -d= -f2)
[ "$curio_got" = "$curio_want" ] || die "curio.tar.gz commit '$curio_got', expected '$curio_want'"
mkdir -p "$B/curio"
tar -xzf "$SRC/curio.tar.gz" -C "$B/curio" --strip-components=1
(
	cd "$B/curio"
	CFLAGS="-O2 -ffile-prefix-map=$B=." make defconfig >defconfig.log 2>&1 || { cat defconfig.log; die "curio defconfig failed"; }
	CFLAGS="-O2 -ffile-prefix-map=$B=." make -j"$JOBS" >make.log 2>&1 || { tail -n 40 make.log; die "curio make failed"; }
)
cneed=$(readelf -d "$B/curio/curio" | sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p' | tr '\n' ' ')
echo "curio needs: $cneed"
for l in $cneed; do
	case $l in
	libc.so.6|libm.so.6) ;;
	*) die "curio needs $l" ;;
	esac
done
install -m 755 "$B/curio/curio" "$STAGE$PREFIX/bin/curio"
capplets=$("$B/curio/curio" | tr ' ' '\n' | grep -v '^$')
for a in getty killall5 syslogd klogd modprobe insmod rmmod lsmod modinfo; do
	printf '%s\n' "$capplets" | grep -qxF -- "$a" || die "curio lacks applet $a"
	ln -sf curio "$STAGE$PREFIX/bin/$a"
done
(
	cd "$B/curio"
	sh scripts/install-man.sh "$STAGE" "$PREFIX/share/man"
)
printf '%s\n' "$curio_want" >"$STAGE/var/lib/curve-build/phase4-curio-rev"

# ---- Init and device stack packages (ADR 0003, ADR 0017, ADR 0025, ADR 0037, ADR 0038).
for pkg in \
	plugd-1.0.5-1-x86_64.pkg.tar.zst \
	mdevd-0.1.8.2-1-x86_64.pkg.tar.zst \
	runit-2.3.1-1-x86_64.pkg.tar.zst \
	runit-curve-0.1.0-2-any.pkg.tar.zst; do
	note "$pkg"
	want=$(awk -v n="$pkg" '$0 !~ /^#/ && $1 == n { print $2 }' /phase4/sources.list)
	[ -n "$want" ] || die "$pkg is not in sources.list"
	got=$(sha256sum "$SRC/$pkg" | cut -d' ' -f1)
	[ "$got" = "$want" ] || die "$pkg digest $got, expected $want"
	bsdtar -xpf "$SRC/$pkg" -C "$STAGE" --exclude '.[A-Z]*'
done
[ -f "$STAGE/usr/lib/libudev.so.1" ] && [ ! -L "$STAGE/usr/lib/libudev.so.1" ] || die "plugd did not install usr/lib/libudev.so.1"
[ -x "$STAGE/usr/bin/mdevd" ] || die "mdevd did not install usr/bin/mdevd"
[ -x "$STAGE/usr/sbin/runit-init" ] || die "runit did not install usr/sbin/runit-init"
[ -f "$STAGE/etc/mdev.conf" ] || die "runit-curve did not install etc/mdev.conf"

printf '%s\n' "$OKSH" >"$STAGE/var/lib/curve-build/phase4-oksh"
note finished
