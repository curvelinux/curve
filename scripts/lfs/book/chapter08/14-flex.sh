# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/flex.html
# title: 8.15. Flex-2.6.4
# pkg: flex-2.6.4.tar.gz

# >> Prepare Flex for compilation:
./configure --prefix=/usr \
            --docdir=/usr/share/doc/flex-2.6.4 \
            --disable-static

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

# >> A few programs do not know about flex yet and try to run its predecessor, lex. To support those programs, create a symbolic link named lex that runs f
ln -sv flex   /usr/bin/lex
ln -sv flex.1 /usr/share/man/man1/lex.1
