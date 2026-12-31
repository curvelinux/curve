# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/expat.html
# title: 8.40. Expat-2.7.1
# pkg: expat-2.7.1.tar.xz

# >> Prepare Expat for compilation:
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/expat-2.7.1

# >> Compile the package:
make

# >> To test the results, issue:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
make check
set -e
fi # TEST

# >> Install the package:
make install

# >> If desired, install the documentation:
install -v -m644 doc/*.{html,css} /usr/share/doc/expat-2.7.1
