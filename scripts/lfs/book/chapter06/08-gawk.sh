# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter06/gawk.html
# title: 6.9. Gawk-5.3.2
# pkg: gawk-5.3.2.tar.xz

# >> First, ensure some unneeded files are not installed:
sed -i 's/extras//' Makefile.in

# >> Prepare Gawk for compilation:
./configure --prefix=/usr   \
            --host=$LFS_TGT \
            --build=$(build-aux/config.guess)

# >> Compile the package:
make

# >> Install the package:
make DESTDIR=$LFS install
