#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Show what the patches in scripts/phase2/patches change: build the FreeBSD
# tools without the patches, then run bug-repros.sh with both sets.
#
#   run-bug-repros.sh CTXDIR IMAGE OUTFILE
#
# CTXDIR is the build context made by make-context.sh.  IMAGE is a Phase 2
# image (phase2-shadow).  The unpatched tools are built in a disposable
# container (curve-phase2-unpatched) from the same archive and the same
# meson file as build-tools.sh, without the patch series; they are kept in
# OUTFILE.d/ and mounted read-only for the run.  Resource limits come
# from scripts/config.sh.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
# shellcheck source=../config.sh source-path=SCRIPTDIR
. "$repo/scripts/config.sh"

[ $# -eq 3 ] || { echo "usage: run-bug-repros.sh CTXDIR IMAGE OUTFILE" >&2; exit 2; }
ctx=$(cd "$1" && pwd)
image=$2
mkdir -p "$(dirname "$3")"
outfile=$(cd "$(dirname "$3")" && pwd)/$(basename "$3")
stage=$outfile.d
mkdir -p "$stage"

if [ ! -x "$stage/bin/diff" ]; then
	# shellcheck disable=SC2016 # expanded by the container shell
	curve_podman run --rm --name curve-phase2-unpatched --network=none \
		-v "$ctx/src:/src:ro,Z" -v "$ctx/phase2:/phase2:ro,Z" -v "$stage:/stage:rw,Z" \
		-e "JOBS=$JOBS" \
		localhost/curve/base:phase1 nice -n "$CURVE_NICE" sh -c '
set -eu
mkdir -p /build/cu && cd /build/cu
tar -xf /src/chimerautils-v15.1.2.tar.gz --strip-components=1
cp /phase2/chimerautils-meson.build meson.build
meson setup build --prefix=/opt/curve --buildtype=plain -Dlibedit=disabled -Dopenssl=disabled -Dinstall-lib=false
ninja -C build -j"$JOBS"
DESTDIR=/build/dest meson install -C build
cp -a /build/dest/opt/curve/bin /stage/bin
cp src.freebsd/grep/zgrep.sh /stage/bin/zgrep
' >"$outfile.build.log" 2>&1
fi
curve_podman run --rm --name curve-phase2-repros --network=none \
	-v "$here:/phase2:ro,Z" -v "$stage/bin:/before/bin:ro,Z" \
	"$image" sh /phase2/bug-repros.sh >"$outfile" 2>&1
