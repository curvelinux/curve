# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/openssl.html
# title: 8.48. OpenSSL-3.5.2
# pkg: openssl-3.5.2.tar.gz

# >> Prepare OpenSSL for compilation:
./config --prefix=/usr         \
         --openssldir=/etc/ssl \
         --libdir=lib          \
         shared                \
         zlib-dynamic

# >> Compile the package:
make

# >> To test the results, issue:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
HARNESS_JOBS=$(nproc) make test
set -e
fi # TEST

# >> Install the package:
sed -i '/INSTALL_LIBS/s/libcrypto.a libssl.a//' Makefile
make MANSUFFIX=ssl install

# >> Add the version to the documentation directory name, to be consistent with other packages:
mv -v /usr/share/doc/openssl /usr/share/doc/openssl-3.5.2

# >> If desired, install some additional documentation:
cp -vfr doc/* /usr/share/doc/openssl-3.5.2
