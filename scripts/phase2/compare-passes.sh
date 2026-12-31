#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Summarise the stress passes written by run-pass.sh.
#
#   compare-passes.sh OUTDIR
#
# OUTDIR holds baseline/, shadow/ and removal/ (a pass that is missing is
# skipped).  Prints to standard output, in sections:
#
#   per package and pass   exit status of each phase, the test result, calls of
#                          the traced tools, hits of the GNU tripwires, and the
#                          number of installed files
#   installed files        packages whose file list differs between passes
#   tool resolution        wrapped names that resolve outside /opt/curve/bin
#   extract-all            the tarball digests of the passes compared
#   lfs-patches            the patched-tree digests of the passes compared
#
# No file is changed.
set -eu

[ $# -eq 1 ] || { echo "usage: compare-passes.sh OUTDIR" >&2; exit 2; }
o=$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

passes=
for p in baseline shadow removal; do
	[ -d "$o/$p" ] && passes="$passes $p"
done

pkgs="flex xz libffi libarchive curl musl p2-flex-dist p2-bzip2-patched p2-coreutils-patched p2-libarchive-distcheck p2-automake-dist p2-lfs-patches p2-extract-all p2-perl"

# phases PKGDIR PKG: "phase=rc ..." in the order of the files' phases
phases() {
	for f in "$1/$2".*.rc; do
		[ -f "$f" ] || continue
		b=${f##*/}
		b=${b#"$2".}
		printf '%s=%s ' "${b%.rc}" "$(cat "$f")"
	done
}

# result PKGDIR PKG: the test result in words
result() {
	d=$1 p=$2
	c=$d/$p.check.out
	case $p in
	flex|xz|libarchive)
		[ -f "$c" ] || { printf 'no check phase'; return; }
		printf '%s PASS, %s FAIL/ERROR' "$(grep -c '^PASS:' "$c" || :)" "$(grep -c -E '^(FAIL|ERROR|XPASS):' "$c" || :)"
		;;
	libffi)
		[ -f "$c" ] || { printf 'no check phase'; return; }
		grep -E '^# of (expected passes|unexpected failures|unexpected successes|unresolved testcases)' "$c" | sed 's/^# of //; s/[[:space:]]\{1,\}/ /g' | paste -sd, - | tr -d '\n'
		;;
	p2-perl)
		[ -f "$c" ] || { printf 'no check phase'; return; }
		grep -E '^(All tests successful|Files=)' "$c" | tail -n 2 | paste -sd' ' - | tr -d '\n'
		printf ' | failed: %s' "$(grep -E '^[^ ]+\.t +\(Wstat' "$c" | awk '{print $1}' | paste -sd, - | tr -d '\n')"
		;;
	p2-bzip2-patched)
		printf 'make test rc=%s' "$(cat "$d/$p.check.rc" 2>/dev/null || echo ?)"
		;;
	p2-flex-dist)
		grep -E 'flex-(orig|dist)\.list' "$d/$p.dist.out" 2>/dev/null | paste -sd' ' - | tr -d '\n'
		;;
	p2-automake-dist)
		grep -h '^distcheck' "$d/$p.distcheck.out" 2>/dev/null | paste -sd, - | tr -d '\n'
		;;
	p2-lfs-patches)
		grep -h -E '^(dry-run|stdin|reverse)' "$d/$p.apply.out" 2>/dev/null | paste -sd, - | tr -d '\n'
		;;
	p2-extract-all)
		[ -f "$d/extract-all.tsv" ] && printf '%s tarballs, %s with a non-zero status' "$(wc -l <"$d/extract-all.tsv")" "$(grep -vc 'rc=0' "$d/extract-all.tsv" || :)"
		;;
	*) printf 'no test suite' ;;
	esac
}

echo "== per package and pass"
for p in $pkgs; do
	for ps in $passes; do
		d=$o/$ps/$p
		[ -d "$d" ] || continue
		printf '%s\t%s\tphases: %s\n' "$p" "$ps" "$(phases "$d" "$p")"
		printf '\t\tresult: %s\n' "$(result "$d" "$p")"
		printf '\t\tcalls: %s\n' "$(awk '{printf "%s %s, ", $2, $1}' "$d/$p.tools.count" 2>/dev/null | sed 's/, $//')"
		th=0 nf=0
		[ ! -f "$d/$p.gnu-tripwire.log" ] || th=$(wc -l <"$d/$p.gnu-tripwire.log")
		[ ! -f "$d/$p.files" ] || nf=$(wc -l <"$d/$p.files")
		printf '\t\ttripwire hits: %s; installed files: %s\n' "$th" "$nf"
	done
done

echo
echo "== installed files that differ between passes (names, PKG.files)"
for p in $pkgs; do
	[ -f "$o/baseline/$p/$p.files" ] || ref=shadow
	ref=${ref:-baseline}
	for ps in $passes; do
		[ "$ps" != "$ref" ] || continue
		[ -f "$o/$ps/$p/$p.files" ] && [ -f "$o/$ref/$p/$p.files" ] || continue
		if cmp -s "$o/$ref/$p/$p.files" "$o/$ps/$p/$p.files"; then
			echo "$p: $ps equals $ref"
		else
			echo "$p: $ps differs from $ref:"
			diff "$o/$ref/$p/$p.files" "$o/$ps/$p/$p.files" | head -n 10 | sed 's/^/    /'
		fi
	done
	unset ref
done
if [ -d "$o/shadow" ] && [ -d "$o/removal" ]; then
	for p in $pkgs; do
		[ -f "$o/shadow/$p/$p.files" ] && [ -f "$o/removal/$p/$p.files" ] || continue
		if cmp -s "$o/shadow/$p/$p.files" "$o/removal/$p/$p.files"; then echo "$p: removal equals shadow"; else echo "$p: removal DIFFERS from shadow"; fi
	done
fi

echo
echo "== where the wrapped Phase 2 names resolve (tool-paths of the flex run of each pass)"
for ps in $passes; do
	f=$o/$ps/flex/flex.tool-paths.txt
	[ -f "$f" ] || continue
	for n in tar bsdtar bsdcpio bsdcat bsdunzip gzip gunzip zcat uncompress zgrep zegrep zfgrep zdiff zcmp zless zmore znew zforce gzexe \
		bzdiff bzcmp bzgrep bzegrep bzfgrep bzmore bzless xzdiff xzcmp xzgrep xzegrep xzfgrep xzmore xzless lzdiff lzcmp lzgrep lzegrep lzfgrep lzmore lzless \
		diff diff3 sdiff cmp patch; do
		awk -F'\t' -v n="$n" '$1 == n { print $1 "\t" $2 }' "$f"
	done >"$tmp/paths"
	echo "-- $ps: $(grep -c '	/opt/curve/bin/' "$tmp/paths" || :) of $(wc -l <"$tmp/paths") names resolve to /opt/curve/bin; others:"
	grep -v '	/opt/curve/bin/' "$tmp/paths" | paste -sd' ' - | sed 's/^/    /' || :
done
last=
for ps in $passes; do last=$ps; done
[ -z "$last" ] || echo "-- kept programs ($last): $(awk -F'\t' '$1 ~ /^(bzip2|bunzip2|bzcat|xz|unxz|xzcat|lzma|unlzma|lzcat)$/ { printf "%s=%s ", $1, $2 }' "$o/$last/flex/flex.tool-paths.txt" 2>/dev/null)"

echo
echo "== extract-all: digests of the passes"
base=
for ps in $passes; do
	f=$o/$ps/p2-extract-all/extract-all.tsv
	[ -f "$f" ] || continue
	if [ -z "$base" ]; then
		base=$ps
		echo "$ps: $(wc -l <"$f") tarballs, non-zero status: $(grep -vc 'rc=0' "$f" || :)"
		continue
	fi
	# compare name, metadata digest, content digest and entry count
	cut -f1,3,4,5 "$o/$base/p2-extract-all/extract-all.tsv" >"$tmp/ea-base"
	cut -f1,3,4,5 "$f" >"$tmp/ea-this"
	n=$(diff "$tmp/ea-base" "$tmp/ea-this" | grep -c '^>' || :)
	echo "$ps: $(wc -l <"$f") tarballs, non-zero status: $(grep -vc 'rc=0' "$f" || :), tarballs whose entries, metadata or content differ from $base: $n"
	grep -v 'rc=0' "$f" | cut -f1,2,6 | sed 's/^/    /' || :
done

echo
echo "== lfs-patches: patched-tree digests"
for ps in $passes; do
	f=$o/$ps/p2-lfs-patches/digests.tsv
	[ -f "$f" ] || continue
	echo "-- $ps"
	cat "$f"
done
