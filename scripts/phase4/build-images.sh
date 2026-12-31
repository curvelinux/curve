#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Build the Phase 4 images from localhost/curve/base:phase3.
#
#   build-images.sh CTXDIR DLDIR [shadow|removal]
#
#   shadow    localhost/curve/base:phase4-shadow
#             (oksh is /bin/sh; bash is still installed)
#   removal   localhost/curve/base:phase4
#             (bash removed; built on top of the shadow stage)
#
# Without a stage, both are built.  CTXDIR is created by make-context.sh; if
# it does not exist yet it is created from DLDIR here.  Builds run without
# network access.  Resource limits come from scripts/config.sh.
#
# CURVE_TAG_SUFFIX is appended to the image tags (for example "-dry" gives
# phase4-dry and phase4-shadow-dry); the default is empty.  CURVE_BASE
# replaces the base image (default localhost/curve/base:phase3).
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
# shellcheck source=../config.sh source-path=SCRIPTDIR
. "$repo/scripts/config.sh"

[ $# -ge 2 ] || { echo "usage: build-images.sh CTXDIR DLDIR [shadow|removal]" >&2; exit 2; }
ctx=$1 dl=$2
stages=${3:-"shadow removal"}
suffix=${CURVE_TAG_SUFFIX:-}
base=${CURVE_BASE:-localhost/curve/base:phase3}

[ -d "$ctx/src" ] || "$here/make-context.sh" "$ctx" "$dl"

for stage in $stages; do
	case $stage in
	shadow) tag=localhost/curve/base:phase4-shadow$suffix ;;
	removal) tag=localhost/curve/base:phase4$suffix ;;
	*) echo "unknown stage $stage" >&2; exit 2 ;;
	esac
	curve_podman build --network=none --build-arg "JOBS=$JOBS" --build-arg "BASE=$base" --target "$stage" \
		-t "$tag" -f "$repo/containers/Containerfile.phase4" "$ctx"
done
