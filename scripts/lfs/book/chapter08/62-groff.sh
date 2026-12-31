# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/groff.html
# title: 8.63. Groff-1.23.0
# pkg: groff-1.23.0.tar.gz

# >> Prepare Groff for compilation:
PAGE=A4 ./configure --prefix=/usr

# >> Build the package:
make

# >> To test the results, issue:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
make check
set -e
fi # TEST

# >> Install the package:
make install
