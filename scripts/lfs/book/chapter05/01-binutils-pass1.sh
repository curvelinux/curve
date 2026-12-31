# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter05/binutils-pass1.html
# title: 5.2. Binutils-2.45 - Pass 1
# pkg: binutils-2.45.tar.xz

# >> The Binutils documentation recommends building Binutils in a dedicated build directory:
mkdir -v build
cd       build

# >> Now prepare Binutils for compilation:
../configure --prefix=$LFS/tools \
             --with-sysroot=$LFS \
             --target=$LFS_TGT   \
             --disable-nls       \
             --enable-gprofng=no \
             --disable-werror    \
             --enable-new-dtags  \
             --enable-default-hash-style=gnu

# >> Continue with compiling the package:
make

# >> Install the package:
make install
