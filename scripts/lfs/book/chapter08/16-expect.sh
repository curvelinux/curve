# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/expect.html
# title: 8.17. Expect-5.45.4
# pkg: expect5.45.4.tar.gz

# >> Expect needs PTYs to work. Verify that the PTYs are working properly inside the chroot environment by performing a simple test:
python3 -c 'from pty import spawn; spawn(["echo", "ok"])'

# >> Now, make some changes to allow the package with gcc-15.1 or later:
patch -Np1 -i ../expect-5.45.4-gcc15-1.patch

# >> Prepare Expect for compilation:
./configure --prefix=/usr           \
            --with-tcl=/usr/lib     \
            --enable-shared         \
            --disable-rpath         \
            --mandir=/usr/share/man \
            --with-tclinclude=/usr/include

# >> Build the package:
make

# >> To test the results, issue:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
make test
set -e
fi # TEST

# >> Install the package:
make install
ln -svf expect5.45.4/libexpect5.45.4.so /usr/lib
