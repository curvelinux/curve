#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# curl from the release tarball, against the image's OpenSSL.  Features
# that need libraries missing from the image are disabled.
# shellcheck disable=SC2034 # read by inner.sh, which sources this file
tarball=curl-8.23.0.tar.xz
dir=curl-8.23.0
phases="configure build install"

configure() {
	./configure --prefix=/usr --with-openssl --without-libpsl \
		--without-nghttp2 --without-brotli --without-zstd \
		--without-libidn2 --disable-ldap --disable-ldaps --disable-static
}
build() {
	make -j"$JOBS"
}
install() {
	make install DESTDIR=/work/dest
}
