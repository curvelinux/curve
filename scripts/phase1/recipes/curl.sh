#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# curl: the Phase 0 trace recipe.
# shellcheck disable=SC2034,SC1091 # read by pkg-inner.sh, which sources this file
src=stress
. /trace/recipes/curl.sh
# The curl test suite starts servers and runs for a long time; it is not run.
phases="configure build install"
