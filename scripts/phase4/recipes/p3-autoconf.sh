#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# autoconf 2.72: the recipe of Phase 3, with TEST_PARALLEL_AUTOTEST set.
#
# The tests 222 to 229 of the autoconf suite (parallel test execution) run only
# when the shell that runs them is bash or zsh or when TEST_PARALLEL_AUTOTEST is
# set: they are skipped with any other /bin/sh.  With oksh as /bin/sh all eight
# pass when the variable is set, so it is set here for every pass, so that the
# same tests run in all of them.
# shellcheck disable=SC2034,SC1091 # read by pkg-inner.sh, which sources this file
. /phase3/recipes/p3-autoconf.sh
check() { TEST_PARALLEL_AUTOTEST=1 make -j"$JOBS" check TESTSUITEFLAGS="-j$JOBS"; }
