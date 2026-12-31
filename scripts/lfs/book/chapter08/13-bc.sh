# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/bc.html
# title: 8.14. Bc-7.0.3
# pkg: bc-7.0.3.tar.xz

# >> Prepare Bc for compilation:
CC='gcc -std=c99' ./configure --prefix=/usr -G -O3 -r

# >> Compile the package:
make

# >> To test bc, run:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
make test
set -e
fi # TEST

# >> Install the package:
make install
