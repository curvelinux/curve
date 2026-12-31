# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter05/linux-headers.html
# title: 5.4. Linux-6.16.1 API Headers
# pkg: linux-6.16.1.tar.xz

# >> Make sure there are no stale files embedded in the package:
make mrproper

# >> Now extract the user-visible kernel headers from the source. The recommended make target “headers_install” cannot be used, because it requires rsync, 
make headers
find usr/include -type f ! -name '*.h' -delete
cp -rv usr/include $LFS/usr
