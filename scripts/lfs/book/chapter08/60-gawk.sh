# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/gawk.html
# title: 8.61. Gawk-5.3.2
# pkg: gawk-5.3.2.tar.xz

# >> First, ensure some unneeded files are not installed:
sed -i 's/extras//' Makefile.in

# >> Prepare Gawk for compilation:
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
rm -f /usr/bin/gawk-5.3.2
make install

# >> The installation process already created awk as a symlink to gawk, create its man page as a symlink as well:
ln -sv gawk.1 /usr/share/man/man1/awk.1

# >> If desired, install the documentation:
install -vDm644 doc/{awkforai.txt,*.{eps,pdf,jpg}} -t /usr/share/doc/gawk-5.3.2
