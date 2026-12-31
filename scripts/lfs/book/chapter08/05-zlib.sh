# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/zlib.html
# title: 8.6. Zlib-1.3.1
# pkg: zlib-1.3.1.tar.gz

# >> Prepare Zlib for compilation:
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

# >> Remove a useless static library:
rm -fv /usr/lib/libz.a
