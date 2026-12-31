# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/kbd.html
# title: 8.67. Kbd-2.8.0
# pkg: kbd-2.8.0.tar.xz

# >> The behavior of the backspace and delete keys is not consistent across the keymaps in the Kbd package. The following patch fixes this issue for i386 k
patch -Np1 -i ../kbd-2.8.0-backspace-1.patch

# >> Remove the redundant resizecons program (it requires the defunct svgalib to provide the video mode files - for normal use setfont sizes the console ap
sed -i '/RESIZECONS_PROGS=/s/yes/no/' configure
sed -i 's/resizecons.8 //' docs/man/man8/Makefile.in

# >> Prepare Kbd for compilation:
./configure --prefix=/usr --disable-vlock

# >> Compile the package:
make

# >> Install the package:
make install

# >> If desired, install the documentation:
cp -R -v docs/doc -T /usr/share/doc/kbd-2.8.0
