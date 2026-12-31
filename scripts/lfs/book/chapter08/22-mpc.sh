# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/mpc.html
# title: 8.23. MPC-1.3.1
# pkg: mpc-1.3.1.tar.gz

# >> Prepare MPC for compilation:
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/mpc-1.3.1

# >> Compile the package and generate the HTML documentation:
make
make html

# >> To test the results, issue:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
make check
set -e
fi # TEST

# >> Install the package and its documentation:
make install
make install-html
