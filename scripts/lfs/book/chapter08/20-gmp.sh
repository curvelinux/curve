# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/gmp.html
# title: 8.21. GMP-6.3.0
# pkg: gmp-6.3.0.tar.xz

# >> First, make an adjustment for compatibility with gcc-15 and later:
sed -i '/long long t1;/,+1s/()/(...)/' configure

# >> Prepare GMP for compilation:
./configure --prefix=/usr    \
            --enable-cxx     \
            --disable-static \
            --docdir=/usr/share/doc/gmp-6.3.0

# >> Compile the package and generate the HTML documentation:
make
make html

# >> Test the results:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
make check 2>&1 | tee gmp-check-log
set -e
fi # TEST

# >> Ensure that at least 199 tests in the test suite passed. Check the results by issuing the following command:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
awk '/# PASS:/{total+=$3} ; END{print total}' gmp-check-log
set -e
fi # TEST

# >> Install the package and its documentation:
make install
make install-html
