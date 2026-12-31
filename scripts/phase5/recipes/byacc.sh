#!/bin/sh
# SPDX-License-Identifier: 0BSD
# shellcheck disable=SC2034
src=p5dl
tarball=byacc-20260126.tgz
dir=byacc-20260126
phases="configure build check install"

configure() {
	./configure --prefix=/usr
}
build() {
	make -j"$JOBS"
}
check() {
	if [ "$(id -u)" -eq 0 ]; then
		_chk=$(mktemp -d /tmp/byacc-chk.XXXXXX)
		cp -a . "$_chk/"
		chown -R 65534:65534 "$_chk"
		chmod 755 "$_chk"
		rc=0
		su -s /bin/sh nobody -c "cd '$_chk' && make check" || rc=$?
		rm -rf "$_chk"
		return "$rc"
	fi
	make check
}
install() {
	make DESTDIR=/work/dest install
	ln -sf yacc /work/dest/usr/bin/byacc
}
