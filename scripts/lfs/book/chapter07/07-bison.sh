# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter07/bison.html
# title: 7.8. Bison-3.8.2
# pkg: bison-3.8.2.tar.xz

# >> Prepare Bison for compilation:
./configure --prefix=/usr \
            --docdir=/usr/share/doc/bison-3.8.2

# >> Compile the package:
make

# >> Install the package:
make install
