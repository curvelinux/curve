# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter06/gzip.html
# title: 6.11. Gzip-1.14
# pkg: gzip-1.14.tar.xz

# >> Prepare Gzip for compilation:
./configure --prefix=/usr --host=$LFS_TGT

# >> Compile the package:
make

# >> Install the package:
make DESTDIR=$LFS install
