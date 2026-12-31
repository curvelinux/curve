#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# The test and [ builtins against POSIX.  The expected statuses follow the
# rules of the specification of test by number of arguments (0: false; 1: true
# if the argument is not null; 2: "!" negates the second argument, otherwise a
# unary primary applies to it, whatever it is; 3: a binary primary in the
# middle wins, otherwise "!" negates the two-argument test; 4: "!" negates the
# three-argument test), and the usual precedence of -a over -o for more.  The
# two-argument cases whose operand is "<", ">", "=" or another operator name
# failed in oksh 7.9 before patch 0002 (status 2, "missing second argument").
# Every case runs through both "test" and "[".  Prints "ok:" and "FAIL:" lines
# and exits with the number of failures.
#
#   test-builtin.sh [SHELL]       SHELL defaults to /bin/sh
set -u

SH=${1:-/bin/sh}
fails=0
total=0
# t STATUS ARG...: test ARG... and [ ARG... ] exit with STATUS.
t() {
	want=$1
	shift
	for form in test bracket; do
		total=$((total + 1))
		if [ $form = test ]; then
			"$SH" -c 'test "$@"' sh "$@" >/dev/null 2>&1
		else
			"$SH" -c '[ "$@" ]' sh "$@" >/dev/null 2>&1
		fi
		rc=$?
		if [ "$rc" = "$want" ]; then
			echo "ok: $form $*"
		else
			echo "FAIL: $form $* (status $rc, expected $want)"
			fails=$((fails + 1))
		fi
	done
}

# 0 and 1 argument
t 1
t 0 x
t 1 ''
t 0 -n
t 0 -z
t 0 '!'
t 0 =
t 0 '<'
t 0 '>'
t 0 '('
t 0 -a
t 0 -o
t 0 -eq

# 2 arguments: "!" negates, a unary primary applies to its operand
t 1 '!' x
t 0 '!' ''
t 1 '!' '='
t 1 '!' '<'
t 0 -n x
t 1 -n ''
t 0 -z ''
t 1 -z x
t 1 -z '>'
t 0 -n '>'
t 1 -z '<'
t 0 -n '<'
t 1 -z =
t 0 -n =
t 1 -z '!='
t 0 -n '!='
t 1 -z -eq
t 0 -n -eq
t 1 -z -a
t 0 -n -o
t 1 -z '('
t 0 -n ')'
t 0 -d /
t 1 -d '>'
t 1 -e =
t 1 -f /
t 0 -f /etc/passwd
t 0 -s /etc/passwd
t 1 -r /nonexistent

# 3 arguments: a binary primary in the middle wins; "!" negates
t 0 a = a
t 1 a = b
t 0 a != b
t 1 a != a
t 0 a '<' b
t 1 a '>' b
t 0 b '>' a
t 1 b '<' a
t 0 '<' = '<'
t 1 '>' = '='
t 1 -z = x
t 0 -z = -z
t 0 -n = -n
t 0 1 -eq 1
t 1 1 -ne 1
t 0 1 -lt 2
t 0 2 -ge 2
t 0 '!' -z x
t 1 '!' -n x
t 0 '!' -z '>'
t 1 '!' -n '>'
t 0 '!' -z '='
t 0 '(' x ')'
t 1 '(' '' ')'

# 4 arguments
t 1 '!' a = a
t 0 '!' a = b
t 0 '(' -n x ')'
t 1 '(' -z x ')'
t 0 '!' -d /nonexistent

# 5 or more: -a before -o, parentheses
t 0 -n a -a -n b
t 1 -z a -a -n b
t 0 -z a -o -n b
t 1 -z a -o -z b
t 0 a = a -a b = b
t 1 a = a -a b = c
t 0 a = b -o c = c
t 0 '(' a = b -o c = c ')' -a d = d
t 1 '(' a = b -o c = c ')' -a d = e

# Not tested: the operands of -eq and the other integer operators.  oksh
# evaluates them as arithmetic expressions (test a -eq 1 is false, where POSIX
# calls "a" an invalid integer).  No patch changes that.

# "[" without "]" is an error
total=$((total + 1))
"$SH" -c '[ a' >/dev/null 2>&1
rc=$?
if [ "$rc" -gt 1 ]; then echo 'ok: [ a (missing ]) fails with status > 1'; else echo "FAIL: [ a: status $rc"; fails=$((fails + 1)); fi

echo "cases: $total, failed: $fails"
exit "$fails"
