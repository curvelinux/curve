#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Build the Phase 2 images from localhost/curve/base:phase1.
#
#   build-images.sh CTXDIR DLDIR [shadow|removal]
#
#   shadow    localhost/curve/base:phase2-shadow
#             (Phase 2 tools first in PATH; GNU tools still installed)
#   removal   localhost/curve/base:phase2
#             (GNU tar, gzip, diffutils and patch, and the GPL scripts of xz
#             and bzip2, removed; built on top of the shadow stage)
#
# Without a stage, both are built.  CTXDIR is created by make-context.sh; if
# it does not exist yet it is created from DLDIR here.  Builds run without
# network access.  Resource limits come from scripts/config.sh.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
# shellcheck source=../config.sh source-path=SCRIPTDIR
. "$repo/scripts/config.sh"

[ $# -ge 2 ] || { echo "usage: build-images.sh CTXDIR DLDIR [shadow|removal]" >&2; exit 2; }
ctx=$1 dl=$2
stages=${3:-"shadow removal"}

[ -d "$ctx/src" ] || "$here/make-context.sh" "$ctx" "$dl"

for stage in $stages; do
	case $stage in
	shadow) tag=localhost/curve/base:phase2-shadow ;;
	removal) tag=localhost/curve/base:phase2 ;;
	*) echo "unknown stage $stage" >&2; exit 2 ;;
	esac
	curve_podman build --network=none --build-arg "JOBS=$JOBS" --target "$stage" \
		-t "$tag" -f "$repo/containers/Containerfile.phase2" "$ctx"
done
