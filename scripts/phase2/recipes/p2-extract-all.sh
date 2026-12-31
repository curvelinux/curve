#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Extract every source tarball of the LFS 12.4 set with the tar on the PATH
# and record, for each, the exit status, the number of entries, a digest of
# the metadata (name, type, mode, link target, size and link count of every
# entry; no times) and a digest of the content.  Run with GNU tar in the
# baseline pass and with bsdtar in the other two; the digests are compared
# between the passes (scripts/phase2/compare-passes.sh).
# shellcheck disable=SC2034 # read by pkg-inner.sh, which sources this file
src=lfs
tarball=flex-2.6.4.tar.gz
dir=flex-2.6.4
phases="extract"
check_timeout=3000

extract() {
	mkdir -p /work/ea
	cd /work/ea || return 1
	: >/out/extract-all.tsv
	for f in /src-lfs/*.tar.* /src-lfs/*.tgz; do
		[ -f "$f" ] || continue
		b=${f##*/}
		rm -rf x
		mkdir x
		rc=0
		tar -xf "$f" -C x 2>x.err || rc=$?
		n=$(find x | wc -l)
		meta=$(cd x && find . -printf '%P\t%y\t%m\t%l\t%s\t%n\n' | LC_ALL=C sort | sha256sum | cut -c1-16)
		cont=$(cd x && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum | sha256sum | cut -c1-16)
		printf '%s\trc=%s\tentries=%s\tmeta=%s\tcontent=%s\terr_lines=%s\n' "$b" "$rc" "$n" "$meta" "$cont" "$(wc -l <x.err)" >>/out/extract-all.tsv
		[ ! -s x.err ] || head -n 3 x.err >"/out/extract-all.$b.err"
	done
	rm -rf x
	wc -l /out/extract-all.tsv
	grep -vc 'rc=0' /out/extract-all.tsv || :
}
