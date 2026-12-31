# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/mpfr.html
# title: 8.22. MPFR-4.2.2
# pkg: mpfr-4.2.2.tar.xz

# >> Prepare MPFR for compilation:
./configure --prefix=/usr        \
            --disable-static     \
            --enable-thread-safe \
            --docdir=/usr/share/doc/mpfr-4.2.2

# >> Compile the package and generate the HTML documentation:
make
make html

# >> Test the results and ensure that all 198 tests passed:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
make check
set -e
fi # TEST

# >> Install the package and its documentation:
make install
make install-html
