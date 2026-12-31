#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Build localhost/curve/kernel-build from localhost/curve/base:phase5.
#
#   build-image.sh CTXDIR DLDIR
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../../.." && pwd)
# shellcheck source=../../config.sh source-path=SCRIPTDIR
. "$repo/scripts/config.sh"

[ $# -eq 2 ] || { echo "usage: build-image.sh CTXDIR DLDIR" >&2; exit 2; }
ctx=$1
dl=$2
base=${CURVE_BASE:-localhost/curve/base:phase5}
tag=${CURVE_KBUILD_TAG:-localhost/curve/kernel-build:latest}

[ -d "$ctx/src" ] || "$here/make-context.sh" "$ctx" "$dl"

renice -n "$CURVE_NICE" "$$" >/dev/null 2>&1 || true
curve_podman build --network=none \
	--build-arg "JOBS=$JOBS" --build-arg "BASE=$base" \
	-t "$tag" -f "$repo/containers/Containerfile.kernel-build" "$ctx"
