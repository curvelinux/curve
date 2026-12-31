#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Trace the build of one package inside a disposable rootless Podman
# container (host side).  Resource limits come from scripts/config.sh.
#
#   trace-container.sh [-a] [-I IMAGE] [-S SHDIR] -n NAME -r RECIPE -d SRCDIR -o OUTDIR
#
#   -n NAME    package label; the container is named curve-gnuflags-NAME and
#              logs are written to OUTDIR/NAME.PHASE.log
#   -r RECIPE  recipe file (see recipes/): sets tarball= and dir= and defines
#              the phases it runs
#   -d SRCDIR  directory holding the (already verified) source tarball;
#              mounted read-only at /src
#   -o OUTDIR  directory for logs; mounted read-write at /out
#   -a         discovery mode: wrap every program in the standard directories
#              (see mkwrappers.sh -a) to find tools missing from tools.list
#   -I IMAGE   image (default localhost/curve/base:phase0)
#   -S SHDIR   directory holding an oksh source tarball (oksh-*.tar.gz); it
#              is built in the container and installed as /bin/sh before
#              tracing, so POSIX-incompatible scripts fail instead of
#              running under bash in POSIX mode
#
# Tarballs are untrusted: they are extracted and built only inside the
# container and nothing from them is executed on the host.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
# shellcheck source=../config.sh source-path=SCRIPTDIR
. "$repo/scripts/config.sh"

image=localhost/curve/base:phase0
name='' recipe='' src='' out='' shdir='' discover=''
while getopts aI:S:n:r:d:o: opt; do
	case $opt in
	a) discover=1 ;;
	I) image=$OPTARG ;;
	S) shdir=$OPTARG ;;
	n) name=$OPTARG ;;
	r) recipe=$OPTARG ;;
	d) src=$OPTARG ;;
	o) out=$OPTARG ;;
	*) exit 2 ;;
	esac
done
[ -n "$name" ] && [ -n "$recipe" ] && [ -n "$src" ] && [ -n "$out" ] || {
	echo "usage: trace-container.sh [-a] [-I IMAGE] [-S SHDIR] -n NAME -r RECIPE -d SRCDIR -o OUTDIR" >&2
	exit 2
}
mkdir -p "$out"
recipe=$(cd "$(dirname "$recipe")" && pwd)/$(basename "$recipe")
src=$(cd "$src" && pwd)
out=$(cd "$out" && pwd)

mounts="-v $here:/trace:ro,Z -v $recipe:/recipe.sh:ro,Z -v $src:/src:ro,Z -v $out:/out:rw,Z"
[ -z "$shdir" ] || mounts="$mounts -v $(cd "$shdir" && pwd):/shsrc:ro,Z"

# shellcheck disable=SC2086 # $mounts is deliberately word-split
curve_podman run --rm --name "curve-gnuflags-$name" $mounts \
	-e "TRACE_NAME=$name" -e "JOBS=$JOBS" -e "TRACE_ALTSH=${shdir:+1}" -e "TRACE_DISCOVER=$discover" \
	"$image" nice -n "$CURVE_NICE" /bin/sh /trace/inner.sh
