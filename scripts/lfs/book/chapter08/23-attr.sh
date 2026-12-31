# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/attr.html
# title: 8.24. Attr-2.5.2
# pkg: attr-2.5.2.tar.gz

# >> Prepare Attr for compilation:
./configure --prefix=/usr     \
            --disable-static  \
            --sysconfdir=/etc \
            --docdir=/usr/share/doc/attr-2.5.2

# >> Compile the package:
make

# >> The tests must be run on a filesystem that supports extended attributes such as the ext2, ext3, or ext4 filesystems. To test the results, issue:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
make check
set -e
fi # TEST

# >> Install the package:
make install
