#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# flex 2.6.4: make dist-gzip, then compare the file list of the new tarball
# with the original's.
# shellcheck disable=SC2034 # read by pkg-inner.sh, which sources this file
src=lfs
tarball=flex-2.6.4.tar.gz
dir=flex-2.6.4
phases="configure build dist"

configure() {
	./configure --prefix=/usr --disable-static
}
build() {
	make -j"$JOBS"
}
dist() {
	make dist-gzip
	tar -tzf flex-2.6.4.tar.gz | sort >/out/flex-dist.list
	tar -tzf /src-lfs/flex-2.6.4.tar.gz | sort >/out/flex-orig.list
	diff /out/flex-orig.list /out/flex-dist.list >/out/flex-dist.diff || :
	wc -l /out/flex-orig.list /out/flex-dist.list
	head -n 20 /out/flex-dist.diff
}
