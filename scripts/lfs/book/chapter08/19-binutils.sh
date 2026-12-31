# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/binutils.html
# title: 8.20. Binutils-2.45
# pkg: binutils-2.45.tar.xz

# >> The Binutils documentation recommends building Binutils in a dedicated build directory:
mkdir -v build
cd       build

# >> Prepare Binutils for compilation:
../configure --prefix=/usr       \
             --sysconfdir=/etc   \
             --enable-ld=default \
             --enable-plugins    \
             --enable-shared     \
             --disable-werror    \
             --enable-64-bit-bfd \
             --enable-new-dtags  \
             --with-system-zlib  \
             --enable-default-hash-style=gnu

# >> Compile the package:
make tooldir=/usr

# >> Test the results:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
make -k check
set -e
fi # TEST

# >> For a list of failed tests, run:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
grep '^FAIL:' $(find -name '*.log')
set -e
fi # TEST

# >> Install the package:
make tooldir=/usr install

# >> Remove useless static libraries and other files:
rm -rfv /usr/lib/lib{bfd,ctf,ctf-nobfd,gprofng,opcodes,sframe}.a \
        /usr/share/doc/gprofng/
