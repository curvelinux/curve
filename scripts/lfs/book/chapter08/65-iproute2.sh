# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/iproute2.html
# title: 8.66. IPRoute2-6.16.0
# pkg: iproute2-6.16.0.tar.xz

# >> The arpd program included in this package will not be built since it depends on Berkeley DB, which is not installed in LFS. However, a directory and a
sed -i /ARPD/d Makefile
rm -fv man/man8/arpd.8

# >> Compile the package:
make NETNS_RUN_DIR=/run/netns

# >> Install the package:
make SBINDIR=/usr/sbin install

# >> If desired, install the documentation:
install -vDm644 COPYING README* -t /usr/share/doc/iproute2-6.16.0
