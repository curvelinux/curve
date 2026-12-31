# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/libtool.html
# title: 8.37. Libtool-2.5.4
# pkg: libtool-2.5.4.tar.xz

# >> Prepare Libtool for compilation:
./configure --prefix=/usr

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

# >> Remove a static library only useful for the test suite:
rm -fv /usr/lib/libltdl.a
