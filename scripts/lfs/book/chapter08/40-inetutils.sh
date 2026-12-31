# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/inetutils.html
# title: 8.41. Inetutils-2.6
# pkg: inetutils-2.6.tar.xz

# >> First, make the package build with gcc-14.1 or later:
sed -i 's/def HAVE_TERMCAP_TGETENT/ 1/' telnet/telnet.c

# >> Prepare Inetutils for compilation:
./configure --prefix=/usr        \
            --bindir=/usr/bin    \
            --localstatedir=/var \
            --disable-logger     \
            --disable-whois      \
            --disable-rcp        \
            --disable-rexec      \
            --disable-rlogin     \
            --disable-rsh        \
            --disable-servers

# >> Compile the package:
make

# >> To test the results, issue:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
make check
set -e
fi # TEST

# >> Install the package:
make install

# >> Move a program to the proper location:
mv -v /usr/{,s}bin/ifconfig
