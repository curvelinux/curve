#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Build runit, skalibs and mdevd from the pinned archives into a staging
# directory, run what tests they have, and check that two builds in two
# directories give the same files.  Runs in a container of the phase4 image
# (run-init.sh starts it).  Mounts:
#
#   /phase4   scripts/phase4 (read-only; sources.list)
#   /src      the directory with the three archives (read-only)
#   /out      result directory (read-write): stage/ (the staging tree),
#             stage.sha256 (digest of every file), build.log files
#
# Layout of the staging tree (prefix /usr; every file is root-owned when the
# packages are made):
#
#   runit     /usr/sbin/{runit,runit-init,utmpset}
#             /usr/bin/{runsv,runsvdir,runsvchdir,svlogd,sv,chpst}
#             /usr/share/man/man8/*.8   /usr/share/doc/runit/*.html
#             /usr/share/licenses/runit/COPYING
#   skalibs   /usr/include/skalibs/*   /usr/lib/skalibs/libskarnet.a
#             /usr/lib/skalibs/sysdeps/*   /usr/share/licenses/skalibs/COPYING
#   mdevd     /usr/bin/{mdevd,mdevd-coldplug}   /usr/share/licenses/mdevd/COPYING
#             (the config.h that mdevd installs under /usr/include is left out)
#
# Static or dynamic: skalibs is a static library (a build dependency of the
# skarnet programs); mdevd is linked dynamically against the C library only;
# runit and runit-init are linked statically by upstream (init must not need a
# library to start).  Nothing links a library outside the C library.
#
# Tests that exist upstream: runit's "make check" (package/check).  skalibs and
# mdevd have none.  The smoke tests are in run-init.sh and tests/.
# Environment: JOBS (default 8).
set -eu

: "${JOBS:=8}"
SRC=/src
OUT=/out
B=/work
LC_ALL=C.UTF-8
export LC_ALL
export MAKEFLAGS=
umask 022

note() { printf '== %s\n' "$*"; }
die() { echo "build-init: $*" >&2; exit 1; }

# The archives must be the pinned ones.
for n in runit-2.3.1.tar.gz skalibs-2.16.0.0.tar.gz mdevd-0.1.8.2.tar.gz; do
	want=$(awk -v n="$n" '$0 !~ /^#/ && $1 == n { print $2 }' /phase4/sources.list)
	[ -n "$want" ] || die "$n is not in sources.list"
	got=$(sha256sum "$SRC/$n" | cut -d' ' -f1)
	[ "$got" = "$want" ] || die "$n has digest $got, expected $want"
	echo "$n sha256 $got"
done

rm -rf "$B" "$OUT/stage" "$OUT/stage.sha256"
mkdir -p "$B" "$OUT"

# ar and ranlib that leave out the time, user and group of the members of a
# static library, so that two builds give the same libskarnet.a.  They are
# passed to make as AR and RANLIB and are not installed.
mkdir -p "$B/tools"
cat >"$B/tools/ar" <<'TOOL'
#!/bin/sh
# SPDX-License-Identifier: 0BSD
op=$1
shift
exec /usr/bin/ar "${op}D" "$@"
TOOL
cat >"$B/tools/ranlib" <<'TOOL'
#!/bin/sh
# SPDX-License-Identifier: 0BSD
exec /usr/bin/ranlib -D "$@"
TOOL
chmod 755 "$B/tools/ar" "$B/tools/ranlib"

# ---- license scan of the unpacked archives
note "license scan"
mkdir -p "$B/scan"
for n in runit-2.3.1 skalibs-2.16.0.0 mdevd-0.1.8.2; do
	tar -xzf "$SRC/$n.tar.gz" -C "$B/scan"
done
hits=$(grep -r -I -l -i -E 'GPL|GNU General|GNU Lesser|copyleft' "$B/scan" || :)
[ -z "$hits" ] || { echo "$hits"; die "copyleft text in the sources"; }
echo "no GPL, LGPL, AGPL or copyleft text in the three source trees"
grep -q 'Redistribution and use in source and binary forms' "$B/scan/admin/runit-2.3.1/package/COPYING" || die "runit COPYING is not BSD"
grep -q 'Permission to use, copy, modify, and distribute' "$B/scan/skalibs-2.16.0.0/COPYING" || die "skalibs COPYING is not ISC"
grep -q 'Permission to use, copy, modify, and distribute' "$B/scan/mdevd-0.1.8.2/COPYING" || die "mdevd COPYING is not ISC"
echo "runit: BSD-3-Clause (package/COPYING); skalibs, mdevd: ISC (COPYING)"
rm -rf "$B/scan"

# build NAME: all three packages into $B/NAME/stage, in the directory $B/NAME.
build() {
	d=$B/$1
	stage=$d/stage
	mkdir -p "$d/skalibs" "$d/mdevd" "$d/runit" "$stage"

	note "skalibs ($1)"
	tar -xzf "$SRC/skalibs-2.16.0.0.tar.gz" -C "$d/skalibs" --strip-components=1
	(
		cd "$d/skalibs"
		./configure --prefix=/usr --libdir=/usr/lib/skalibs --includedir=/usr/include \
			--enable-static --disable-shared >configure.log 2>&1 || { tail -n 30 configure.log; die "skalibs configure failed"; }
		make -j"$JOBS" AR="$B/tools/ar" RANLIB="$B/tools/ranlib" >make.log 2>&1 || { tail -n 30 make.log; die "skalibs make failed"; }
		make AR="$B/tools/ar" RANLIB="$B/tools/ranlib" DESTDIR="$stage" install >install.log 2>&1 || { tail -n 30 install.log; die "skalibs install failed"; }
	)

	note "mdevd ($1)"
	tar -xzf "$SRC/mdevd-0.1.8.2.tar.gz" -C "$d/mdevd" --strip-components=1
	(
		cd "$d/mdevd"
		./configure --prefix=/usr --with-include="$stage/usr/include" \
			--with-lib="$stage/usr/lib/skalibs" --with-sysdeps="$stage/usr/lib/skalibs/sysdeps" \
			>configure.log 2>&1 || { tail -n 30 configure.log; die "mdevd configure failed"; }
		make -j"$JOBS" >make.log 2>&1 || { tail -n 30 make.log; die "mdevd make failed"; }
		make DESTDIR="$stage" install >install.log 2>&1 || { tail -n 30 install.log; die "mdevd install failed"; }
		# mdevd has no library: its config.h (installed with the headers)
		# records the configure command line, which names the build
		# directory, and no program needs it.
		rm -rf "$stage/usr/include/mdevd"
	)

	note "runit ($1)"
	tar -xzf "$SRC/runit-2.3.1.tar.gz" -C "$d/runit"
	(
		cd "$d/runit/admin/runit-2.3.1"
		package/compile >compile.log 2>&1 || { tail -n 30 compile.log; die "runit compile failed"; }
		if [ "$1" = a ]; then
			package/check >check.log 2>&1 || { tail -n 30 check.log; die "runit check failed"; }
			cp check.log "$OUT/runit-check.log"
		fi
		mkdir -p "$stage/usr/sbin" "$stage/usr/bin" "$stage/usr/share/man/man8" "$stage/usr/share/doc/runit"
		for c in runit runit-init utmpset; do install -m 755 command/$c "$stage/usr/sbin/$c"; done
		for c in runsv runsvdir runsvchdir svlogd sv chpst; do install -m 755 command/$c "$stage/usr/bin/$c"; done
		install -m 644 man/*.8 "$stage/usr/share/man/man8/"
		install -m 644 doc/*.html "$stage/usr/share/doc/runit/"
	)

	# Licenses.
	for p in runit skalibs mdevd; do mkdir -p "$stage/usr/share/licenses/$p"; done
	install -m 644 "$d/runit/admin/runit-2.3.1/package/COPYING" "$stage/usr/share/licenses/runit/COPYING"
	install -m 644 "$d/skalibs/COPYING" "$stage/usr/share/licenses/skalibs/COPYING"
	install -m 644 "$d/mdevd/COPYING" "$stage/usr/share/licenses/mdevd/COPYING"
}

build a
build b

note "reproducibility: two builds in two directories"
(cd "$B/a/stage" && find . -type f -o -type l | LC_ALL=C sort | while IFS= read -r f; do
	if [ -L "$f" ]; then printf 'L %s %s\n' "$f" "$(readlink "$f")"; else printf '%s  %s\n' "$(sha256sum "$f" | cut -d' ' -f1)" "$f"; fi
done) >"$B/a.sums"
(cd "$B/b/stage" && find . -type f -o -type l | LC_ALL=C sort | while IFS= read -r f; do
	if [ -L "$f" ]; then printf 'L %s %s\n' "$f" "$(readlink "$f")"; else printf '%s  %s\n' "$(sha256sum "$f" | cut -d' ' -f1)" "$f"; fi
done) >"$B/b.sums"
if cmp -s "$B/a.sums" "$B/b.sums"; then
	echo "identical: $(wc -l <"$B/a.sums" | tr -d ' ') files"
else
	diff "$B/a.sums" "$B/b.sums" | head -n 30
	die "the two builds differ"
fi

note "linking"
for f in "$B/a/stage/usr/bin/"* "$B/a/stage/usr/sbin/"*; do
	needed=$(readelf -d "$f" 2>/dev/null | sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p' | tr '\n' ' ')
	rp=$(readelf -d "$f" 2>/dev/null | grep -c -E 'RPATH|RUNPATH' || :)
	kind=dynamic
	readelf -l "$f" 2>/dev/null | grep -q INTERP || kind=static
	printf '%-18s %-8s needs: %s rpath entries: %s\n' "${f##*/}" "$kind" "${needed:--}" "$rp"
	for l in $needed; do
		case $l in libc.so.6) ;; *) die "${f##*/} needs $l" ;; esac
	done
	[ "$rp" = 0 ] || die "${f##*/} has an RPATH"
done
# The staging path must not be in any binary.
if grep -r -l -a -F "$B/a" "$B/a/stage" >/dev/null 2>&1; then die "the build directory is in a staged file"; fi
echo "no file of the stage names the build directory"

note "stage"
cp -a "$B/a/stage" "$OUT/stage"
cp "$B/a.sums" "$OUT/stage.sha256"
find "$OUT/stage" -type f -o -type l | sed "s|^$OUT/stage||" | LC_ALL=C sort >"$OUT/stage.files"
wc -l <"$OUT/stage.files"
cat "$OUT/stage.files"
echo "finished"
