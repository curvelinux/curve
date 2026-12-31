# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/tar.html
# title: 8.71. Tar-1.35
# pkg: tar-1.35.tar.xz

# >> Prepare Tar for compilation:
FORCE_UNSAFE_CONFIGURE=1  \
./configure --prefix=/usr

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
make -C doc install-html docdir=/usr/share/doc/tar-1.35
