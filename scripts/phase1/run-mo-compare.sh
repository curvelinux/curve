#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Run mo-compare.sh in a container of the shadow image.
#
#   run-mo-compare.sh OUTDIR
#
# Results: OUTDIR/mo-compare.tsv and OUTDIR/mo-compare.summary.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
# shellcheck source=../config.sh source-path=SCRIPTDIR
. "$repo/scripts/config.sh"

[ $# -eq 1 ] || { echo "usage: run-mo-compare.sh OUTDIR" >&2; exit 2; }
mkdir -p "$1"
out=$(cd "$1" && pwd)

curve_podman run --rm --name curve-phase1-mo-compare --network=none \
	-v "$here:/phase1:ro,Z" -v curve-sources:/src-lfs:ro -v "$out:/out:rw,Z" \
	localhost/curve/base:phase1-shadow nice -n "$CURVE_NICE" sh /phase1/mo-compare.sh
