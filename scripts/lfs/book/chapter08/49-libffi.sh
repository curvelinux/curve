# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/libffi.html
# title: 8.50. Libffi-3.5.2
# pkg: libffi-3.5.2.tar.gz

# >> Prepare Libffi for compilation:
./configure --prefix=/usr    \
            --disable-static \
            --with-gcc-arch=native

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
