#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# musl: the Phase 0 trace recipe.
# shellcheck disable=SC2034,SC1091 # read by pkg-inner.sh, which sources this file
src=stress
. /trace/recipes/musl.sh
# musl has no test suite.
phases="configure build install"
