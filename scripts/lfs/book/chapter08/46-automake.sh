# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/automake.html
# title: 8.47. Automake-1.18.1
# pkg: automake-1.18.1.tar.xz

# >> Prepare Automake for compilation:
./configure --prefix=/usr --docdir=/usr/share/doc/automake-1.18.1

# >> Compile the package:
make

# >> Using four parallel jobs speeds up the tests, even on systems with less logical cores, due to internal delays in individual tests. To test the results
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
make -j$(($(nproc)>4?$(nproc):4)) check
set -e
fi # TEST

# >> Install the package:
make install
