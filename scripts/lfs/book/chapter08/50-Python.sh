# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/Python.html
# title: 8.51. Python-3.13.7
# pkg: Python-3.13.7.tar.xz

# >> Prepare Python for compilation:
./configure --prefix=/usr          \
            --enable-shared        \
            --with-system-expat    \
            --enable-optimizations \
            --without-static-libpython

# >> Compile the package:
make

# >> Some tests are known to occasionally hang indefinitely. So to test the results, run the test suite but set a 2-minute time limit for each test case:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
make test TESTOPTS="--timeout 120"
set -e
fi # TEST

# >> Install the package:
make install

# >> After we boot the LFS system and set up a network connection, a different warning will be issued, telling the user to update pip3 from a pre-built whe
cat > /etc/pip.conf << EOF
[global]
root-user-action = ignore
disable-pip-version-check = true
EOF

# >> If desired, install the preformatted documentation:
install -v -dm755 /usr/share/doc/python-3.13.7/html

tar --strip-components=1  \
    --no-same-owner       \
    --no-same-permissions \
    -C /usr/share/doc/python-3.13.7/html \
    -xvf ../python-3.13.7-docs-html.tar.bz2
