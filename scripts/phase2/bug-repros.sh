#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Reproducers for the differences that the Curve patch series fixes
# (scripts/phase2/patches).  Each case is run with the unpatched FreeBSD
# tools (mounted at /before/bin; their libraries are the system's) and with
# the tools of the image under test.  Container side of run-bug-repros.sh.
#
# Output: one block per case, "before: ..." and "after: ...".
set -u

B=/before/bin
A=/opt/curve/bin
w=$(mktemp -d)
cd "$w" || exit 2

# run LABEL BINDIR SCRIPT: run SCRIPT (sh) in a clean directory with BINDIR
# first on PATH; prints its output (newlines shown as "|") on one line.
run() {
	label=$1 bin=$2 script=$3
	rm -rf "$w/c"
	mkdir "$w/c"
	out=$(cd "$w/c" && PATH=$bin:$PATH sh -c "$script" 2>&1 </dev/null | head -c 400 | tr '\n' '|')
	printf '  %-7s %s\n' "$label:" "$out"
}
# case_ TITLE SCRIPT: run SCRIPT with the unpatched and with the patched tools.
case_() {
	echo "== $1"
	run before "$B" "$2"
	run after "$A" "$2"
}

case_ "R1 patch without -b leaves no .orig file (expect: f g p)" \
	'printf "a\nb\n" >f; printf "a\nB\n" >g; diff -u f g >p; patch -s f <p; ls | tr "\n" " "'
case_ "R2 patch removes a deleted file and the directory it empties (expect: pc)" \
	'mkdir -p pa/x pb; echo gone >pa/x/f; diff -ruN pa pb >p; cp -r pa pc; (cd pc && patch -s -p1 <../p); find pc | sort | tr "\n" " "'
case_ "R3 patch -R of a creation removes the file (expect: pc)" \
	'mkdir -p pa pb; echo new >pb/f; diff -ruN pa pb >p; cp -r pb pc; (cd pc && patch -s -R -p1 <../p); find pc | sort | tr "\n" " "'
case_ "R4 patch -R of a deletion creates the file again (expect: rc=0, pc pc/f)" \
	'mkdir -p pa pb; echo old >pa/f; diff -ruN pa pb >p; cp -r pb pc; (cd pc && patch -s -R -p1 <../p; echo "rc=$?"); find pc | sort | tr "\n" " "'
case_ "R5 a context diff that deletes a file (ctime-form epoch) removes it (expect: pc)" \
	'mkdir -p pa pb; echo old >pa/f; diff -rcN pa pb >p; cp -r pa pc; (cd pc && patch -s -p1 <../p); find pc | sort | tr "\n" " "'
case_ "R6 patch does not write a name with .. (expect: old)" \
	'mkdir top other; echo old >other/x; printf -- "--- ../other/x\n+++ ../other/x\n@@ -1 +1 @@\n-old\n+new\n" >p; (cd top && patch -s -p0 -t <../p); cat other/x'
case_ "R7 patch accepts --binary (expect: rc=0)" \
	'printf "a\nb\n" >f; printf "a\nB\n" >g; diff -u f g >p; patch --binary -s f <p; echo "rc=$?"'
case_ "R8 cmp -n stops at the limit (expect: rc=0)" \
	'printf abcdef >a; printf abcdefgh >b; cmp -n 6 a b; echo "rc=$?"'
case_ "R9 backups need -b (expect: f f1 f1.~1~ f2 g p)" \
	'printf "a\nb\n" >f; printf "a\nB\n" >g; diff -u f g >p; cp f f1; patch -s -b -V t f1 <p; cp f f2; patch -s -V t f2 <p; ls | tr "\n" " "'

echo "== R10 absolute tool paths in diff3, sdiff, zgrep and gzexe (the strings that name a tool)"
for f in diff3 sdiff zgrep gzexe; do
	for label in before after; do
		if [ "$label" = before ]; then d=$B; else d=$A; fi
		p=$d/$f
		[ -f "$p" ] || { echo "  $label: $f missing"; continue; }
		printf '  %-7s %-6s %s\n' "$label:" "$f" "$(strings -a "$p" | grep -o -E '(/usr/bin|/bin|/opt/curve/bin)/(diff|zcat|gzip|basename|mktemp|tail|chmod|rm|echo)([ "]|$)' | sort -u | tr '\n' ' ')"
	done
done
cd / && rm -rf "$w"
