# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter06/grep.html
# title: 6.10. Grep-3.12
# pkg: grep-3.12.tar.xz

# >> Prepare Grep for compilation:
./configure --prefix=/usr   \
            --host=$LFS_TGT \
            --build=$(./build-aux/config.guess)

# >> Compile the package:
make

# >> Install the package:
make DESTDIR=$LFS install
