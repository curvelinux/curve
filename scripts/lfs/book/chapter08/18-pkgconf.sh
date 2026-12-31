# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/pkgconf.html
# title: 8.19. Pkgconf-2.5.1
# pkg: pkgconf-2.5.1.tar.xz

# >> Prepare Pkgconf for compilation:
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/pkgconf-2.5.1

# >> Compile the package:
make

# >> Install the package:
make install

# >> To maintain compatibility with the original Pkg-config create two symlinks:
ln -sv pkgconf   /usr/bin/pkg-config
ln -sv pkgconf.1 /usr/share/man/man1/pkg-config.1
