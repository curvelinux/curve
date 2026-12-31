# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/procps-ng.html
# title: 8.78. Procps-ng-4.0.5
# pkg: procps-ng-4.0.5.tar.xz

# >> Prepare Procps-ng for compilation:
./configure --prefix=/usr                           \
            --docdir=/usr/share/doc/procps-ng-4.0.5 \
            --disable-static                        \
            --disable-kill                          \
            --enable-watch8bit

# >> Compile the package:
make

# >> To run the test suite, run:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
chown -R tester .
su tester -c "PATH=$PATH make check"
set -e
fi # TEST

# >> Install the package:
make install
