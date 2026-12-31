# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/gperf.html
# title: 8.39. Gperf-3.3
# pkg: gperf-3.3.tar.gz

# >> Prepare Gperf for compilation:
./configure --prefix=/usr --docdir=/usr/share/doc/gperf-3.3

# >> Compile the package:
make

# >> To test the results, issue:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
make check
set -e
fi # TEST

# >> Install the package:
make install
