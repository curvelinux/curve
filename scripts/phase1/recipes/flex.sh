#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# flex 2.6.4 with NLS on.  The bundled gettext.h is replaced by msgc's, and
# the .texi and .po files are touched so that makeinfo, install-info,
# msgfmt and msgmerge-style steps must run.
# shellcheck disable=SC2034 # read by pkg-inner.sh, which sources this file
src=lfs
tarball=flex-2.6.4.tar.gz
dir=flex-2.6.4
phases="prepare configure build check install"

prepare() {
	find . -name gettext.h | while IFS= read -r f; do
		echo "replacing $f with msgc's gettext.h"
		cp /opt/curve/share/msgc/gettext.h "$f"
		sha256sum "$f"
	done
	find . -name '*.texi' -exec touch {} +
	# The tarball ships compiled catalogs; remove them so that make has to
	# run msgfmt, and touch the sources as well.
	find . -name '*.gmo' -exec rm -f {} +
	find . -name '*.po' -exec touch {} +
}
configure() {
	./configure --prefix=/usr --docdir=/usr/share/doc/flex-2.6.4 \
		--disable-static --enable-nls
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
