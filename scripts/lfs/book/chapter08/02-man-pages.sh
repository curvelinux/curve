# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/man-pages.html
# title: 8.3. Man-pages-6.15
# pkg: man-pages-6.15.tar.xz

# >> Remove two man pages for password hashing functions. Libxcrypt will provide a better version of these man pages:
rm -v man3/crypt*

# >> Install Man-pages by running:
make -R GIT=false prefix=/usr install
