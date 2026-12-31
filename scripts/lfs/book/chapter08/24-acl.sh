# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/acl.html
# title: 8.25. Acl-2.3.2
# pkg: acl-2.3.2.tar.xz

# >> Prepare Acl for compilation:
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/acl-2.3.2

# >> Compile the package:
make

# >> The Acl tests must be run on a filesystem that supports access controls. To test the results, issue:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
make check
set -e
fi # TEST

# >> Install the package:
make install
