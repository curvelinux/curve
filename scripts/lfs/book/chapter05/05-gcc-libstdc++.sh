# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter05/gcc-libstdc++.html
# title: 5.6. Libstdc++ from GCC-15.2.0
# pkg: gcc-15.2.0.tar.xz

# >> Create a separate build directory for Libstdc++ and enter it:
mkdir -v build
cd       build

# >> Prepare Libstdc++ for compilation:
../libstdc++-v3/configure      \
    --host=$LFS_TGT            \
    --build=$(../config.guess) \
    --prefix=/usr              \
    --disable-multilib         \
    --disable-nls              \
    --disable-libstdcxx-pch    \
    --with-gxx-include-dir=/tools/$LFS_TGT/include/c++/15.2.0

# >> Compile Libstdc++ by running:
make

# >> Install the library:
make DESTDIR=$LFS install

# >> Remove the libtool archive files because they are harmful for cross-compilation:
rm -v $LFS/usr/lib/lib{stdc++{,exp,fs},supc++}.la
