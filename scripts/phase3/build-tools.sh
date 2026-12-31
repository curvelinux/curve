#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Build the Phase 3 tools from the archives in /src and install them into
# /stage, from where containers/Containerfile.phase3 copies them into the
# image.  Runs in the "build" stage of the Containerfile.  Mounts and files
# (the Containerfile copies them; make-context.sh writes the context):
#
#   /src/curio.tar.gz         git archive of curio at the commit in /phase3/revs
#   /src/credere.tar.gz       git archive of credere at the commit in /phase3/revs
#   /src/byacc-20260126.tgz   built by build-credere.sh
#   /phase3/revs              CURIO_REV=... and CREDERE_REV=... (full commit ids)
#   /phase3/programs.list     the programs of the seven GNU packages and their
#                             sources (see the header of that file)
#
#   curio     make defconfig (the Phase 3 configuration lives in curio), then
#             /opt/curve/bin/curio and one link per name that programs.list
#             gives to curio.  Only those names are linked: other applets of
#             the binary (readelf, strings, file, mount ...) would shadow the
#             programs of other packages.  A name that Phase 1, Phase 2 or
#             credere already provides is an error.  dir and vdir are links
#             too when the curio build has applets of those names; if not,
#             they are two-line scripts that run ls -C -b and ls -l -b.
#   credere   built by build-credere.sh (with -Dsubset=curve).  Of what it
#             installs, only the Phase 3 programs of programs.list (grep, find,
#             xargs, sort, awk, join, unexpand, pathchk, stdbuf), libstdbuf.so
#             and their manual pages go into the image; the Phase 2 programs
#             stay the ones that Phase 2 installed.  egrep and fgrep are links
#             to grep.
#
# ALLOW_MISSING_APPLETS=1 in /phase3/revs (written by make-context.sh when
# CURVE_ALLOW_MISSING_APPLETS=1) lets a dry run continue when the curio commit
# lacks an applet that programs.list names.
#
# The commit that each archive was made from is read from the tar header that
# git archive writes and compared with the id in /phase3/revs.  Environment:
# JOBS (default 8).
set -eu

: "${JOBS:=8}"
PREFIX=/opt/curve
STAGE=/stage
SRC=/src
B=/build
export MAKEFLAGS=
umask 022

# shellcheck source=/dev/null
. /phase3/revs
: "${CURIO_REV:?}" "${CREDERE_REV:?}"
export CREDERE_REV

mkdir -p "$B" "$STAGE$PREFIX/bin" "$STAGE/var/lib/curve-build"

note() { printf '== %s\n' "$*"; }
die() { echo "build-tools: $*" >&2; exit 1; }

# archive_rev FILE: the commit id that git archive wrote into FILE.
archive_rev() {
	gzip -dc "$1" | head -c 4096 | grep -a -o 'comment=[0-9a-f]*' | head -n 1 | cut -d= -f2
}

# programs SOURCE: the names that programs.list gives to SOURCE.
programs() {
	awk -v s="$1" '$0 !~ /^#/ && $2 == s { print $1 }' /phase3/programs.list
}

# ---- credere (also builds byacc, which is not installed)
note credere
sh /phase3/build-credere.sh
# build-credere.sh installed everything of the subset.  Its libraries must be
# the C library and libm only (gzip also links the compression libraries).
sh /phase3/check-credere.sh "$STAGE"

# ---- curio
note curio
got=$(archive_rev "$SRC/curio.tar.gz")
[ "$got" = "$CURIO_REV" ] || die "curio.tar.gz is of commit '$got', expected $CURIO_REV"
echo "curio commit $got, archive sha256 $(sha256sum "$SRC/curio.tar.gz" | cut -d' ' -f1)"
mkdir -p "$B/curio"
tar -xzf "$SRC/curio.tar.gz" -C "$B/curio" --strip-components=1
(
	cd "$B/curio"
	make defconfig
	make -j"$JOBS"
)
curio=$B/curio/curio
applets=$("$curio" | tr ' ' '\n' | grep -v '^$')
# dir and vdir are ls with other defaults.  A curio with applets of those
# names gets links; one without gets two small scripts that call ls.
wrapped=
missing=
for n in $(programs curio); do
	if ! printf '%s\n' "$applets" | grep -qxF -- "$n"; then
		case $n in
		dir|vdir) wrapped="$wrapped $n" ;;
		*)
			[ "${ALLOW_MISSING_APPLETS:-}" = 1 ] || die "curio at $CURIO_REV has no applet $n"
			echo "warning: curio at $CURIO_REV has no applet $n; it is treated as not provided"
			missing="$missing $n" ;;
		esac
	fi
done

# With ALLOW_MISSING_APPLETS=1 in /phase3/revs (dry runs against a curio that
# is not finished), a name without an applet is rewritten to "none" in the
# list that the removal stage uses; no link is made and the GNU program of
# that name is removed without replacement.
for n in $missing; do
	awk -v n="$n" '$0 !~ /^#/ && $1 == n { $2 = "none" } { print }' /phase3/programs.list >/phase3/programs.new
	mv /phase3/programs.new /phase3/programs.list
done

# ---- install
note install
# The Phase 3 programs of credere.  Everything else it installed is dropped.
keep=$B/credere-keep
mkdir -p "$keep$PREFIX/bin" "$keep$PREFIX/lib" "$keep$PREFIX/share/man/man1"
for n in $(programs credere); do
	[ -e "$STAGE$PREFIX/bin/$n" ] || [ -L "$STAGE$PREFIX/bin/$n" ] || [ "$n" = egrep ] || [ "$n" = fgrep ] \
		|| die "credere did not install $n"
	if [ -e "$STAGE$PREFIX/bin/$n" ] || [ -L "$STAGE$PREFIX/bin/$n" ]; then
		cp -P "$STAGE$PREFIX/bin/$n" "$keep$PREFIX/bin/$n"
	fi
	page=$STAGE$PREFIX/share/man/man1/$n.1
	if [ -e "$page" ] || [ -L "$page" ]; then
		cp -P "$page" "$keep$PREFIX/share/man/man1/"
	fi
done
cp -P "$STAGE$PREFIX/lib/libstdbuf.so" "$keep$PREFIX/lib/libstdbuf.so"
# egrep and fgrep: links to grep, whatever credere installed under the names.
for n in egrep fgrep; do
	rm -f "$keep$PREFIX/bin/$n"
	ln -s grep "$keep$PREFIX/bin/$n"
done
rm -rf "${STAGE:?}$PREFIX"
mkdir -p "$STAGE$PREFIX"
cp -a "$keep$PREFIX/." "$STAGE$PREFIX/"
mkdir -p "$STAGE$PREFIX/bin"

install -m 755 "$curio" "$STAGE$PREFIX/bin/curio"
for n in $(programs curio); do
	# Phase 1 installed the curio binary and "which"; Phase 2 and credere
	# installed other names.  None of them may be taken over.
	if [ -e "$PREFIX/bin/$n" ] || [ -L "$PREFIX/bin/$n" ] || [ -e "$STAGE$PREFIX/bin/$n" ] || [ -L "$STAGE$PREFIX/bin/$n" ]; then
		die "$n is already provided by another package: $PREFIX/bin/$n"
	fi
	case " $wrapped " in
	*" $n "*)
		case $n in dir) opts='-C -b' ;; *) opts='-l -b' ;; esac
		printf '#!/bin/sh\n# SPDX-License-Identifier: 0BSD\nexec %s/bin/ls %s "$@"\n' "$PREFIX" "$opts" >"$STAGE$PREFIX/bin/$n"
		chmod 755 "$STAGE$PREFIX/bin/$n"
		echo "$n: script that calls ls $opts (curio has no applet of that name)" ;;
	*) ln -s curio "$STAGE$PREFIX/bin/$n" ;;
	esac
done

# Every name of programs.list that has a source must exist in the stage.
for s in curio credere; do
	for n in $(programs "$s"); do
		[ -e "$STAGE$PREFIX/bin/$n" ] || [ -L "$STAGE$PREFIX/bin/$n" ] || die "$n is missing from the stage"
	done
done

# The curio binary: the C library and libm only (no libcrypt, libacl, ...).
needed=$(readelf -d "$STAGE$PREFIX/bin/curio" | sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p' | tr '\n' ' ')
echo "curio needs: $needed"
for l in $needed; do
	case $l in
	libc.so.6|libm.so.6) ;;
	*) die "curio needs $l" ;;
	esac
done

# ---- curio manual pages (credere's FreeBSD pages are installed above)
note curio manual pages
sh "$B/curio/scripts/install-man.sh" "$STAGE" "$PREFIX/share/man"
[ -s "$STAGE$PREFIX/share/man/man1/ls.1" ] || die "curio did not install its manual pages"
# mandoc's man(1) looks through the manpath in order, so the Curve pages are
# found before the pages of the same name in /usr/share/man (sysctl(8) before
# sysctl(2)).
mkdir -p "$STAGE/etc"
printf '# SPDX-License-Identifier: 0BSD\n# Search order of man(1); see man.conf(5).\nmanpath %s/share/man\nmanpath /usr/share/man\n' "$PREFIX" >"$STAGE/etc/man.conf"

# ---- license notices
# The licenses of curio and credere, and the notices that their BSD-style
# licenses require to be kept with binaries: the Lucent notice of awk
# (ADR 0014) and the Caldera and Larry Wall notices of diff, diff3 and patch
# (ADR 0026), taken from the first comment block of the source file that
# has a Copyright line.
note notices
first_comment() {
	awk '/^\/\*/ { on = 1; buf = "" }
	on { buf = buf $0 "\n" }
	on && /\*\// { on = 0; if (buf ~ /Copyright/) { printf "%s", buf; exit } }' "$1"
}
L=$STAGE/usr/share/licenses
mkdir -p "$L/curio" "$L/credere"
install -m 644 "$B/curio/LICENSE" "$L/curio/LICENSE"
install -m 644 "$B/curio/COPYING" "$L/curio/COPYING"
for f in LICENSE COPYRIGHT COPYING; do
	install -m 644 "$B/cu/$f" "$L/credere/$f"
done
install -m 644 "$B/cu/src.freebsd/awk/LICENSE" "$L/credere/awk.LICENSE"
for f in diffutils/diff/diffreg.c diffutils/diff3/diff3.c patch/patch.c; do
	out=$L/credere/$(basename "$f" .c).notice
	first_comment "$B/cu/src.freebsd/$f" >"$out"
	[ -s "$out" ] || die "no notice in $f"
	chmod 644 "$out"
done
grep -q -i caldera "$L/credere/diffreg.notice" || die "diffreg.c notice lacks the Caldera text"
grep -q -i caldera "$L/credere/diff3.notice" || die "diff3.c notice lacks the Caldera text"
grep -q 'Larry Wall' "$L/credere/patch.notice" || die "patch.c notice lacks the Larry Wall text"

printf 'curio %s\ncredere %s\n' "$CURIO_REV" "$CREDERE_REV" >"$STAGE/var/lib/curve-build/phase3-revs"
: >"$STAGE/var/lib/curve-build/phase3-curio"
: >"$STAGE/var/lib/curve-build/phase3-credere"
note finished
