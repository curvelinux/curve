#!/bin/sh
# SPDX-License-Identifier: 0BSD
# shellcheck disable=SC2034
src=p5dl
tarball=curio.tar.gz
dir=curio
phases="configure build check install"

configure() {
	sh scripts/genconfig.sh -d
}
build() {
	sh scripts/make.sh
}
check() {
	./curio --version | grep -q "curio"
	[ "$(./curio printf 'curio-ok')" = "curio-ok" ]
}
install() {
	command install -Dm755 curio /work/dest/usr/bin/curio
	sh scripts/install-man.sh /work/dest /usr/share/man
}
