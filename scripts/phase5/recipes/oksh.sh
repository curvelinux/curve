#!/bin/sh
# SPDX-License-Identifier: 0BSD
# shellcheck disable=SC2034
src=p5dl
tarball=oksh-7.9.tar.gz
dir=oksh-7.9
phases="prepare configure build check install"

prepare() {
	for p in /phase4/patches/oksh/*.patch; do
		patch -p1 <"$p"
	done
}
configure() {
	./configure --prefix=/opt/curve --disable-curses --cflags="$CFLAGS -Wall"
}
build() {
	make -j"$JOBS"
}
check() {
	[ "$(./oksh -c 'echo $OKSH_VERSION')" = "oksh 7.9" ]
}
install() {
	command install -Dm755 oksh /work/dest/opt/curve/bin/oksh
	ln -sf oksh /work/dest/opt/curve/bin/sh
}
