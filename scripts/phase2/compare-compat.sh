#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Summarise the results of run-compat.sh: the number of passed tests per group
# for the GNU baseline and the Phase 2 tools, the tests where they differ, and
# the captured outputs that differ.
#
#   compare-compat.sh OUTDIR
#
# OUTDIR holds gnu/, p2/ and (for the tar tests in a UTF-8 locale) gnu-u8/ and
# p2-u8/.  Prints to standard output; no files are changed.
set -eu

[ $# -eq 1 ] || { echo "usage: compare-compat.sh OUTDIR" >&2; exit 2; }
c=$1

# cnt MODE GROUPFILE REGEX: passed/total of the tests whose name matches
cnt() {
	[ -f "$c/$1/$2/results.tsv" ] || { printf 'n/a'; return; }
	awk -F'\t' -v re="$3" '$1 != "CAP" && $3 ~ re { t++; if ($1 == "PASS") p++ } END { printf "%d/%d", p, t }' "$c/$1/$2/results.tsv"
}

echo "== tests passed (GNU baseline, Phase 2 tools)"
printf '%-34s %10s %10s\n' group gnu p2
printf '%-34s %10s %10s\n' "tar (C locale)" "$(cnt gnu compat-tar .)" "$(cnt p2 compat-tar .)"
printf '%-34s %10s %10s\n' "tar (C.UTF-8, UTF-8 name)" "$(cnt gnu-u8 compat-tar .)" "$(cnt p2-u8 compat-tar .)"
printf '%-34s %10s %10s\n' "gzip and z* scripts" "$(cnt gnu compat-gzip .)" "$(cnt p2 compat-gzip .)"
# diff: the group file also holds the cmp, diff3 and sdiff tests.
dcnt() {
	[ -f "$c/$1/compat-diff/results.tsv" ] || { printf 'n/a'; return; }
	awk -F'\t' '$1 != "CAP" && $3 !~ /^(cmp-|diff3-|sdiff-)/ { t++; if ($1 == "PASS") p++ } END { printf "%d/%d", p, t }' "$c/$1/compat-diff/results.tsv"
}
printf '%-34s %10s %10s\n' "diff" "$(dcnt gnu)" "$(dcnt p2)"
printf '%-34s %10s %10s\n' "cmp" "$(cnt gnu compat-diff '^cmp-')" "$(cnt p2 compat-diff '^cmp-')"
printf '%-34s %10s %10s\n' "diff3" "$(cnt gnu compat-diff '^diff3-')" "$(cnt p2 compat-diff '^diff3-')"
printf '%-34s %10s %10s\n' "sdiff" "$(cnt gnu compat-diff '^sdiff-')" "$(cnt p2 compat-diff '^sdiff-')"
printf '%-34s %10s %10s\n' "patch" "$(cnt gnu compat-patch .)" "$(cnt p2 compat-patch .)"

# differ GROUPFILE MODE1 MODE2 EXPECT1 EXPECT2: tests with these results
differ() {
	awk -F'\t' -v e1="$4" -v e2="$5" '
		NR == FNR { if ($1 != "CAP") a[$3] = $1; next }
		$1 != "CAP" && ($3 in a) && a[$3] == e1 && $1 == e2 { print $3 }' \
		"$c/$2/$1/results.tsv" "$c/$3/$1/results.tsv" 2>/dev/null | sort
}

for g in compat-tar compat-gzip compat-diff compat-patch; do
	echo
	echo "== $g: GNU passes, Phase 2 fails"
	differ $g gnu p2 PASS FAIL | tr '\n' ' '
	echo
	echo "== $g: GNU fails, Phase 2 passes"
	differ $g gnu p2 FAIL PASS | tr '\n' ' '
	echo
	echo "== $g: both fail"
	differ $g gnu p2 FAIL FAIL | tr '\n' ' '
	echo
done

echo
echo "== captured outputs that differ (cap tests; timestamps normalised by the tests where needed)"
for g in compat-tar compat-gzip compat-diff compat-patch; do
	s=0 d=0 names=
	for f in "$c/gnu/$g"/*.txt; do
		[ -f "$f" ] || continue
		n=${f##*/}
		[ "$n" != failures.txt ] || continue
		if cmp -s "$f" "$c/p2/$g/$n"; then s=$((s + 1)); else d=$((d + 1)); names="$names ${n%.txt}"; fi
	done
	echo "$g: same=$s differ=$d$names"
done
