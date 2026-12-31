#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Build the Phase 1 images from localhost/curve/base:phase0.
#
#   build-images.sh CTXDIR MANDOC_DIR [shadow|removal]
#
#   shadow    localhost/curve/base:phase1-shadow
#             (Phase 1 tools first in PATH; GNU tools still installed)
#   removal   localhost/curve/base:phase1
#             (GNU texinfo, gettext tools, groff and man-db removed; built
#             on top of the shadow stage)
#
# Without a stage, both are built.  CTXDIR is created by make-context.sh;
# if it does not exist yet it is created from MANDOC_DIR here.  Builds run
# without network access.  Resource limits come from scripts/config.sh.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
# shellcheck source=../config.sh source-path=SCRIPTDIR
. "$repo/scripts/config.sh"

[ $# -ge 2 ] || { echo "usage: build-images.sh CTXDIR MANDOC_DIR [shadow|removal]" >&2; exit 2; }
ctx=$1 mandoc=$2
stages=${3:-"shadow removal"}

[ -d "$ctx/src" ] || "$here/make-context.sh" "$ctx" "$mandoc"

for stage in $stages; do
	case $stage in
	shadow) tag=localhost/curve/base:phase1-shadow ;;
	removal) tag=localhost/curve/base:phase1 ;;
	*) echo "unknown stage $stage" >&2; exit 2 ;;
	esac
	curve_podman build --network=none --build-arg "JOBS=$JOBS" --target "$stage" \
		-t "$tag" -f "$repo/containers/Containerfile.phase1" "$ctx"
done
