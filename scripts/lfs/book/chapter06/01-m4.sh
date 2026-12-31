# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter06/m4.html
# title: 6.2. M4-1.4.20
# pkg: m4-1.4.20.tar.xz

# >> Prepare M4 for compilation:
./configure --prefix=/usr   \
            --host=$LFS_TGT \
            --build=$(build-aux/config.guess)

# >> Compile the package:
make

# >> Install the package:
make DESTDIR=$LFS install
