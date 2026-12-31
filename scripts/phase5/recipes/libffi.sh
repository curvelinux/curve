#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# libffi 3.5.2 under Clang 23 and bmake: suppress Clang 23's new
# -Wunused-but-set-global diagnostic in DejaGnu tests that check for zero
# compiler stderr output.
# shellcheck disable=SC2034,SC1091
. /phase1/recipes/libffi.sh

check() {
	make -j"$JOBS" check RUNTESTFLAGS='--tool_opts=-Wno-unused-but-set-global'
}
