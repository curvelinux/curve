# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/kmod.html
# title: 8.58. Kmod-34.2
# pkg: kmod-34.2.tar.xz

# >> Prepare Kmod for compilation:
mkdir -p build
cd       build

meson setup --prefix=/usr ..    \
            --buildtype=release \
            -D manpages=false

# >> Compile the package:
ninja

# >> Now install the package:
ninja install
