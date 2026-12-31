# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/ncurses.html
# title: 8.30. Ncurses-6.5-20250809
# pkg: ncurses-6.5-20250809.tgz

# >> Prepare Ncurses for compilation:
./configure --prefix=/usr           \
            --mandir=/usr/share/man \
            --with-shared           \
            --without-debug         \
            --without-normal        \
            --with-cxx-shared       \
            --enable-pc-files       \
            --with-pkg-config-libdir=/usr/lib/pkgconfig

# >> Compile the package:
make

# >> The installation of this package will overwrite libncursesw.so.6.5 in-place. It may crash the shell process which is using code and data from the libr
make DESTDIR=$PWD/dest install
install -vm755 dest/usr/lib/libncursesw.so.6.5 /usr/lib
rm -v  dest/usr/lib/libncursesw.so.6.5
sed -e 's/^#if.*XOPEN.*$/#if 1/' \
    -i dest/usr/include/curses.h
cp -av dest/* /

# >> Many applications still expect the linker to be able to find non-wide-character Ncurses libraries. Trick such applications into linking with wide-char
for lib in ncurses form panel menu ; do
    ln -sfv lib${lib}w.so /usr/lib/lib${lib}.so
    ln -sfv ${lib}w.pc    /usr/lib/pkgconfig/${lib}.pc
done

# >> Finally, make sure that old applications that look for -lcurses at build time are still buildable:
ln -sfv libncursesw.so /usr/lib/libcurses.so

# >> If desired, install the Ncurses documentation:
cp -v -R doc -T /usr/share/doc/ncurses-6.5-20250809
