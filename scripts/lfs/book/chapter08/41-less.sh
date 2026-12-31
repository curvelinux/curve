# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/less.html
# title: 8.42. Less-679
# pkg: less-679.tar.gz

# >> Prepare Less for compilation:
./configure --prefix=/usr --sysconfdir=/etc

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
