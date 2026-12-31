# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/make.html
# title: 8.69. Make-4.4.1
# pkg: make-4.4.1.tar.gz

# >> Prepare Make for compilation:
./configure --prefix=/usr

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
