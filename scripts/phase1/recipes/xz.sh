#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# xz 5.8.1 with NLS on and without the GPL helper scripts.  The .po files
# are touched so that msgfmt must run.
# shellcheck disable=SC2034 # read by pkg-inner.sh, which sources this file
src=lfs
tarball=xz-5.8.1.tar.xz
dir=xz-5.8.1
phases="prepare configure build check install"

prepare() {
	# The tarball ships compiled catalogs; remove them so that make has to
	# run msgfmt, and touch the sources as well.
	find . -name '*.gmo' -exec rm -f {} +
	find . -name '*.po' -exec touch {} +
	find . -name '*.texi' -exec touch {} +
}
configure() {
	./configure --prefix=/usr --docdir=/usr/share/doc/xz-5.8.1 \
		--disable-static --enable-nls --disable-scripts
}
build() {
	make -j"$JOBS"
	# The package Makefiles compile the catalogs only on request.
	make -C po update-gmo
}
check() {
	make -j"$JOBS" check
}
install() {
	make install DESTDIR=/work/dest
}
