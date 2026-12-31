#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Apply the seven LFS 12.4 patches to the tarballs they belong to with
# patch -Np1 -i, and record a digest of each patched tree (names and SHA-256
# of every file except *.orig and *.rej).  The digests of the passes are
# compared with the baseline, where GNU patch applies them.  Also: dry run,
# patch read from standard input, and the reverse of a patch.
# shellcheck disable=SC2034 # read by pkg-inner.sh, which sources this file
src=lfs
tarball=bzip2-1.0.8.tar.gz
dir=bzip2-1.0.8
phases="apply"

digest() {
	(cd "$1" && find . -type f ! -name '*.orig' ! -name '*.rej' | LC_ALL=C sort | xargs sha256sum | sha256sum | cut -c1-16)
}
one() {
	tb=$1
	shift
	rm -rf /work/pt
	mkdir /work/pt
	tar -xf "/src-lfs/$tb" -C /work/pt --strip-components=1
	(
		cd /work/pt || exit 1
		rc=0
		for p in "$@"; do
			patch -Np1 -i "/src-lfs/$p" >"/out/$p.log" 2>&1 || rc=$?
		done
		echo "$rc" >/work/pt.rc
	)
	printf '%s\t%s\trc=%s\torig_files=%s\n' "$tb" "$(digest /work/pt)" "$(cat /work/pt.rc)" \
		"$(find /work/pt -name '*.orig' | wc -l)" >>/out/digests.tsv
}
apply() {
	: >/out/digests.tsv
	one bzip2-1.0.8.tar.gz bzip2-1.0.8-install_docs-1.patch
	one coreutils-9.7.tar.xz coreutils-9.7-i18n-1.patch coreutils-9.7-upstream_fix-1.patch
	one expect5.45.4.tar.gz expect-5.45.4-gcc15-1.patch
	one glibc-2.42.tar.xz glibc-2.42-fhs-1.patch
	one kbd-2.8.0.tar.xz kbd-2.8.0-backspace-1.patch
	one sysvinit-3.14.tar.xz sysvinit-3.14-consolidated-1.patch
	# Dry run, standard input, and the reverse of a patch.
	rm -rf /work/pt
	mkdir /work/pt
	tar -xf /src-lfs/coreutils-9.7.tar.xz -C /work/pt --strip-components=1
	cd /work/pt || return 1
	p=/src-lfs/coreutils-9.7-i18n-1.patch
	pristine=$(digest .)
	patch -p1 --dry-run <"$p" >/out/dryrun.log 2>&1
	echo "dry-run rc=$? tree-unchanged=$([ "$(digest .)" = "$pristine" ] && echo yes || echo no)" >>/out/summary.txt
	patch -p1 <"$p" >/dev/null 2>&1
	echo "stdin rc=$? tree-changed=$([ "$(digest .)" != "$pristine" ] && echo yes || echo no)" >>/out/summary.txt
	patch -R -p1 <"$p" >/out/reverse.log 2>&1
	echo "reverse rc=$? tree-restored=$([ "$(digest .)" = "$pristine" ] && echo yes || echo no)" >>/out/summary.txt
	cat /out/summary.txt
	cat /out/digests.tsv
}
