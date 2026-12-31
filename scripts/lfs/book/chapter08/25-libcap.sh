# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/libcap.html
# title: 8.26. Libcap-2.76
# pkg: libcap-2.76.tar.xz

# >> Prevent static libraries from being installed:
sed -i '/install -m.*STA/d' libcap/Makefile

# >> Compile the package:
make prefix=/usr lib=lib

# >> To test the results, issue:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
make test
set -e
fi # TEST

# >> Install the package:
make prefix=/usr lib=lib install
