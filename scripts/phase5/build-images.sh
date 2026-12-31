#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Build the Phase 5 images from localhost/curve/base:phase4.
#
#   build-images.sh CTXDIR DLDIR [shadow|removal]
#
#   shadow    localhost/curve/base:phase5-shadow
#   removal   localhost/curve/base:phase5
#
# Builds run without network access and with resource limits from
# scripts/config.sh.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
# shellcheck source=../config.sh source-path=SCRIPTDIR
. "$repo/scripts/config.sh"

[ $# -ge 2 ] || { echo "usage: build-images.sh CTXDIR DLDIR [shadow|removal]" >&2; exit 2; }
ctx=$1 dl=$2
stages=${3:-"shadow removal"}
suffix=${CURVE_TAG_SUFFIX:-}
base=${CURVE_BASE:-localhost/curve/base:phase4}

[ -d "$ctx/src" ] || "$here/make-context.sh" "$ctx" "$dl"

for stage in $stages; do
	case $stage in
	shadow) tag=localhost/curve/base:phase5-shadow$suffix ;;
	removal) tag=localhost/curve/base:phase5$suffix ;;
	*) echo "unknown stage $stage" >&2; exit 2 ;;
	esac
	curve_podman build --network=none --build-arg "JOBS=$JOBS" --build-arg "BASE=$base" --target "$stage" \
		-t "$tag" -f "$repo/containers/Containerfile.phase5" "$ctx"
done
