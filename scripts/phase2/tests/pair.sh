# SPDX-License-Identifier: 0BSD
#
# Fixture for diff/patch tests: old/ and new/ trees.  Sourced after lib.sh.
# shellcheck shell=bash
# shellcheck disable=SC2016,SC2034 # test scripts are sourced; test commands are single-quoted on purpose
mkpair() {
	mkdir -p old/sub new/sub old/same new/same old/onlyold new/onlynew
	i=1; : >old/big.txt
	while [ $i -le 120 ]; do printf 'line %03d: the quick brown fox\n' $i >>old/big.txt; i=$((i+1)); done
	# new: change line 5, delete 40-42, insert after 90, append at end
	awk 'NR==5{print "line 005: CHANGED fox"; next} NR>=40&&NR<=42{next} {print} NR==90{print "inserted A"; print "inserted B"} END{print "appended"}' old/big.txt >new/big.txt
	printf 'alpha\nbeta\ngamma\n' >old/a.txt; printf 'alpha\nBETA\ngamma\ndelta\n' >new/a.txt
	printf 'same\n' >old/same/s.txt; cp old/same/s.txt new/same/s.txt
	printf 'x\n' >old/onlyold/o.txt; printf 'y\n' >new/onlynew/n.txt
	printf 'only old\n' >old/oo.txt; printf 'only new\n' >new/on.txt
	printf 'c1\nc2\n' >old/sub/c.txt; printf 'c1\nc2 changed\n' >new/sub/c.txt
	printf '\0\1\2' >old/bin.dat; printf '\0\1\3' >new/bin.dat
	printf 'a\r\nb\r\nc\r\n' >old/crlf.txt; printf 'a\nb\nc\n' >new/crlf.txt
	printf 'a b  c\nd\n' >old/ws.txt; printf 'a  b c\nd\n' >new/ws.txt
	printf 'Hello\nworld\n' >old/case.txt; printf 'hello\nWorld\n' >new/case.txt
	printf 'one\ntwo' >old/noeol.txt; printf 'one\ntwo\n' >new/noeol.txt
	printf 'int main(void)\n{\n  return 0;\n}\nint f(int x)\n{\n  return x+1;\n}\n' >old/func.c
	printf 'int main(void)\n{\n  return 1;\n}\nint f(int x)\n{\n  return x+2;\n}\n' >new/func.c
	printf '/* v1 */\nint x;\n' >old/cmt.h; printf '/* v2 */\nint x;\n' >new/cmt.h
	touch -d '2020-01-01 00:00:00' old/a.txt; touch -d '2021-01-01 00:00:00' new/a.txt
}
norm() { sed -E 's/^(---|\+\+\+|\*\*\*) ([^\t]*)\t.*$/\1 \2/'; }
# apply diff $1 (file) to a fresh copy of old/ with the reference patch and compare with new/
applies() { rm -rf chk.d; cp -a old chk.d; (cd chk.d && $REFPATCH -s -p1 <"../$1") >/dev/null 2>&1; }
