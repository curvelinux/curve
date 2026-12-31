# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/bash.html
# title: 8.36. Bash-5.3
# pkg: bash-5.3.tar.gz

# >> Prepare Bash for compilation:
./configure --prefix=/usr             \
            --without-bash-malloc     \
            --with-installed-readline \
            --docdir=/usr/share/doc/bash-5.3

# >> Compile the package:
make

# >> To prepare the tests, ensure that the tester user can write to the sources tree:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
chown -R tester .
set -e
fi # TEST

# >> The test suite of this package is designed to be run as a non-root user who owns the terminal connected to standard input. To satisfy the requirement,
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
LC_ALL=C.UTF-8 su -s /usr/bin/expect tester << "EOF"
set timeout -1
spawn make tests
expect eof
lassign [wait] _ _ _ value
exit $value
EOF
set -e
fi # TEST

# >> Install the package:
make install

# >> Run the newly compiled bash program (replacing the one that is currently being executed):
# [curve] interactive/example command skipped:
#   exec /usr/bin/bash --login
