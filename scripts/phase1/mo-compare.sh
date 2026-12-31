#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Compare the catalogs msgc's msgfmt writes with GNU msgfmt's, for every .po
# file in a set of LFS source tarballs.  Needs both tools, so it runs only in
# the shadow image.  Mounts: /src-lfs (volume curve-sources, read-only) and
# /out (read-write).
#
# Variants:  plain      msgfmt -o OUT FILE.po
#            checked    msgfmt -c --statistics -o OUT FILE.po
#            nopot      GNU msgfmt -o OUT FILE.po against msgc's msgfmt on a
#                       copy of FILE.po without its POT-Creation-Date header
#                       line (GNU msgfmt leaves that line out of the catalog)
#
# Results: /out/mo-compare.tsv (one line per file and variant:
# package, file, variant, GNU exit, msgc exit, "same" or "DIFF" for the
# catalog bytes, "same" or "DIFF" for stderr) and /out/mo-compare.summary.
set -eu

gnu=/usr/bin/msgfmt
new=/opt/curve/bin/msgfmt
w=/work/po
mkdir -p "$w" /tmp/mo
tsv=/out/mo-compare.tsv
: >"$tsv"

packages="xz-5.8.1.tar.xz flex-2.6.4.tar.gz coreutils-9.7.tar.xz util-linux-2.41.1.tar.xz
tar-1.35.tar.xz sed-4.9.tar.xz grep-3.12.tar.xz findutils-4.10.0.tar.xz diffutils-3.12.tar.xz
gawk-5.3.2.tar.xz make-4.4.1.tar.gz shadow-4.18.0.tar.xz kbd-2.8.0.tar.xz
e2fsprogs-1.47.3.tar.gz procps-ng-4.0.5.tar.xz psmisc-23.7.tar.xz bison-3.8.2.tar.xz
man-db-2.13.1.tar.xz texinfo-7.2.tar.xz gettext-0.26.tar.xz binutils-2.45.tar.xz
gcc-15.2.0.tar.xz inetutils-2.6.tar.xz gdbm-1.26.tar.gz libpipeline-1.5.8.tar.gz
bash-5.3.tar.gz grub-2.12.tar.xz patch-2.8.tar.xz less-679.tar.gz"

for t in $packages; do
	name=${t%%.tar*}
	mkdir -p "$w/$name"
	tar -xf "/src-lfs/$t" -C "$w/$name" --wildcards '*.po' 2>/dev/null || :
done

find "$w" -name '*.po' | sort | while IFS= read -r f; do
	rel=${f#"$w"/}
	pkg=${rel%%/*}
	for variant in plain checked; do
		case $variant in
		plain) set -- ;;
		checked) set -- -c --statistics ;;
		esac
		rm -f /tmp/mo/g.mo /tmp/mo/n.mo
		grc=0 nrc=0
		"$gnu" "$@" -o /tmp/mo/g.mo "$f" 2>/tmp/mo/g.err || grc=$?
		"$new" "$@" -o /tmp/mo/n.mo "$f" 2>/tmp/mo/n.err || nrc=$?
		if [ -e /tmp/mo/g.mo ] || [ -e /tmp/mo/n.mo ]; then
			if cmp -s /tmp/mo/g.mo /tmp/mo/n.mo; then bytes=same; else bytes=DIFF; fi
		else
			bytes=none
		fi
		# Messages name the input file the same way; compare them as is.
		if cmp -s /tmp/mo/g.err /tmp/mo/n.err; then errs=same; else errs=DIFF; fi
		printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$pkg" "${rel#*/}" "$variant" "$grc" "$nrc" "$bytes" "$errs" >>"$tsv"
		if [ "$variant" = plain ]; then
			cp /tmp/mo/g.mo /tmp/mo/gplain.mo 2>/dev/null || rm -f /tmp/mo/gplain.mo
			grc_plain=$grc
		fi
	done
	# nopot variant
	sed '/^"POT-Creation-Date:/d' "$f" >/tmp/mo/nopot.po
	rm -f /tmp/mo/n.mo
	nrc=0
	"$new" -o /tmp/mo/n.mo /tmp/mo/nopot.po 2>/dev/null || nrc=$?
	if [ -e /tmp/mo/gplain.mo ] || [ -e /tmp/mo/n.mo ]; then
		if cmp -s /tmp/mo/gplain.mo /tmp/mo/n.mo; then bytes=same; else bytes=DIFF; fi
	else
		bytes=none
	fi
	# A catalog that still differs and uses <PRI...> format macros: GNU
	# msgfmt expands the macros, msgc keeps them literally.
	if [ "$bytes" = DIFF ] && grep -q '<PRI' "$f"; then bytes=DIFF-PRI; fi
	printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$pkg" "${rel#*/}" nopot "$grc_plain" "$nrc" "$bytes" same >>"$tsv"
done

{
	for v in plain checked nopot; do
		echo "variant $v:"
		awk -F'\t' -v v="$v" '$3 == v {
			n++
			if ($6 == "same") same++
			else if ($6 == "DIFF") diff++
			else if ($6 == "DIFF-PRI") pri++
			else none++
			if ($4 != $5) rc++
			if ($7 == "DIFF") errs++
			if ($4 != 0) gfail++
			if ($5 != 0) nfail++
		}
		END {
			printf "  files %d, byte-identical %d, different %d, different with <PRI macros %d, no output %d\n", n, same, diff, pri, none
			printf "  exit status differs %d, stderr differs %d, GNU failed %d, msgc failed %d\n", rc, errs, gfail, nfail
		}' "$tsv"
	done
	echo "files by package (plain variant):"
	awk -F'\t' '$3 == "plain" { n[$1]++; if ($6 == "DIFF") d[$1]++ } END { for (p in n) printf "  %s %d files, %d different\n", p, n[p], d[p] }' "$tsv" | sort
} >/out/mo-compare.summary
cat /out/mo-compare.summary
