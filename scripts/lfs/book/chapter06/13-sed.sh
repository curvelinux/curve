# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter06/sed.html
# title: 6.14. Sed-4.9
# pkg: sed-4.9.tar.xz

# >> Prepare Sed for compilation:
./configure --prefix=/usr   \
            --host=$LFS_TGT \
            --build=$(./build-aux/config.guess)

# >> Compile the package:
make

# >> Install the package:
make DESTDIR=$LFS install
