# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/sysvinit.html
# title: 8.82. SysVinit-3.14
# pkg: sysvinit-3.14.tar.xz

# >> First, apply a patch that removes several programs installed by other packages, clarifies a message, and fixes a compiler warning:
patch -Np1 -i ../sysvinit-3.14-consolidated-1.patch

# >> Compile the package:
make

# >> Install the package:
make install
