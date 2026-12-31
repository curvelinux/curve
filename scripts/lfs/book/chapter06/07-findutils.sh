# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter06/findutils.html
# title: 6.8. Findutils-4.10.0
# pkg: findutils-4.10.0.tar.xz

# >> Prepare Findutils for compilation:
./configure --prefix=/usr                   \
            --localstatedir=/var/lib/locate \
            --host=$LFS_TGT                 \
            --build=$(build-aux/config.guess)

# >> Compile the package:
make

# >> Install the package:
make DESTDIR=$LFS install
