# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/pkgmgt.html
# title: 8.2. Package Management

# >> If a package containing a shared library is updated, and the name of the library doesn't change, but a severe issue (especially, a security vulnerabil
grep -l 'libfoo.*deleted' /proc/*/maps | tr -cd 0-9\\n | xargs -r ps u

# >> The installation script needs to be fooled, so the package thinks it is installed in /usr though in reality it is installed in the /usr/pkg hierarchy.
./configure --prefix=/usr/pkg/libfoo/1.1
make
make install

# >> The installation will work, but the dependent packages may not link to libfoo as you would expect. If you compile a package that links against libfoo,
./configure --prefix=/usr
make
make DESTDIR=/usr/pkg/libfoo/1.1 install
