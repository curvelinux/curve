#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# libarchive: the Phase 0 trace recipe, plus a check phase.
# shellcheck disable=SC2034,SC1091 # read by pkg-inner.sh, which sources this file
src=stress
. /trace/recipes/libarchive.sh
phases="configure build check install"
check_timeout=900
check() {
	make -j"$JOBS" check
}
