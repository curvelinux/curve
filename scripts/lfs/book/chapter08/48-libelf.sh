# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/libelf.html
# title: 8.49. Libelf from Elfutils-0.193
# pkg: elfutils-0.193.tar.bz2

# >> Prepare Libelf for compilation:
./configure --prefix=/usr        \
            --disable-debuginfod \
            --enable-libdebuginfod=dummy

# >> Compile the package:
make

# >> To test the results, issue:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
make check
set -e
fi # TEST

# >> Install only Libelf:
make -C libelf install
install -vm644 config/libelf.pc /usr/lib/pkgconfig
rm /usr/lib/libelf.a
