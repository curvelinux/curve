# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/readline.html
# title: 8.12. Readline-8.3
# pkg: readline-8.3.tar.gz

# >> Reinstalling Readline will cause the old libraries to be moved to <libraryname>.old. While this is normally not a problem, in some cases it can trigge
sed -i '/MV.*old/d' Makefile.in
sed -i '/{OLDSUFF}/c:' support/shlib-install

# >> Prevent hard coding library search paths (rpath) into the shared libraries. This package does not need rpath for an installation into the standard loc
sed -i 's/-Wl,-rpath,[^ ]*//' support/shobj-conf

# >> Prepare Readline for compilation:
./configure --prefix=/usr    \
            --disable-static \
            --with-curses    \
            --docdir=/usr/share/doc/readline-8.3

# >> Compile the package:
make SHLIB_LIBS="-lncursesw"

# >> Install the package:
make install

# >> If desired, install the documentation:
install -v -m644 doc/*.{ps,pdf,html,dvi} /usr/share/doc/readline-8.3
