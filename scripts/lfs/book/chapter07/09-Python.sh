# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter07/Python.html
# title: 7.10. Python-3.13.7
# pkg: Python-3.13.7.tar.xz

# >> Prepare Python for compilation:
./configure --prefix=/usr       \
            --enable-shared     \
            --without-ensurepip \
            --without-static-libpython

# >> Compile the package:
make

# >> Install the package:
make install
