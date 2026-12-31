# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/psmisc.html
# title: 8.32. Psmisc-23.7
# pkg: psmisc-23.7.tar.xz

# >> Prepare Psmisc for compilation:
./configure --prefix=/usr

# >> Compile the package:
make

# >> To run the test suite, run:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
make check
set -e
fi # TEST

# >> Install the package:
make install
