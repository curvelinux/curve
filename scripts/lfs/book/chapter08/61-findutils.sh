# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/findutils.html
# title: 8.62. Findutils-4.10.0
# pkg: findutils-4.10.0.tar.xz

# >> Prepare Findutils for compilation:
./configure --prefix=/usr --localstatedir=/var/lib/locate

# >> Compile the package:
make

# >> To test the results, issue:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
chown -R tester .
su tester -c "PATH=$PATH make check"
set -e
fi # TEST

# >> Install the package:
make install
