# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/gdbm.html
# title: 8.38. GDBM-1.26
# pkg: gdbm-1.26.tar.gz

# >> Prepare GDBM for compilation:
./configure --prefix=/usr    \
            --disable-static \
            --enable-libgdbm-compat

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
