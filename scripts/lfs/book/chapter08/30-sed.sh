# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/sed.html
# title: 8.31. Sed-4.9
# pkg: sed-4.9.tar.xz

# >> Prepare Sed for compilation:
./configure --prefix=/usr

# >> Compile the package and generate the HTML documentation:
make
make html

# >> To test the results, issue:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
chown -R tester .
su tester -c "PATH=$PATH make check"
set -e
fi # TEST

# >> Install the package and its documentation:
make install
install -d -m755           /usr/share/doc/sed-4.9
install -m644 doc/sed.html /usr/share/doc/sed-4.9
