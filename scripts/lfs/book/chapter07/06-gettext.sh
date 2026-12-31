# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter07/gettext.html
# title: 7.7. Gettext-0.26
# pkg: gettext-0.26.tar.xz

# >> Prepare Gettext for compilation:
./configure --disable-shared

# >> Compile the package:
make

# >> Install the msgfmt, msgmerge, and xgettext programs:
cp -v gettext-tools/src/{msgfmt,msgmerge,xgettext} /usr/bin
