#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Cases of POSIX shell behaviour that Curve's scripts, the recipes and the
# configure scripts of the packages rely on.  Each case runs a script with
# "sh -c" (the shell under test is /bin/sh) and compares its standard output
# with the expectation, which was written from the POSIX Shell Command
# Language, not from the output of any shell.  Prints "ok:" and "FAIL:" lines
# and exits with the number of failures.
#
#   shell-posix.sh [SHELL]       SHELL defaults to /bin/sh
# shellcheck disable=SC2016 # the cases are single-quoted for sh -c
set -u

SH=${1:-/bin/sh}
fails=0
total=0
# c DESCRIPTION SCRIPT EXPECTED: SCRIPT (a string) prints EXPECTED.
c() {
	total=$((total + 1))
	out=$("$SH" -c "$2" 2>&1)
	if [ "$out" = "$3" ]; then
		echo "ok: $1"
	else
		echo "FAIL: $1"
		echo "    script:   $2"
		echo "    expected: $3"
		echo "    got:      $out"
		fails=$((fails + 1))
	fi
}
# s DESCRIPTION SCRIPT EXPECTED_STATUS: SCRIPT exits with that status.
s() {
	total=$((total + 1))
	"$SH" -c "$2" >/dev/null 2>&1
	rc=$?
	if [ "$rc" = "$3" ]; then
		echo "ok: $1"
	else
		echo "FAIL: $1 (status $rc, expected $3)"
		fails=$((fails + 1))
	fi
}

# Parameter expansion
c 'expansion: ${v:-w} and ${v-w}' 'u=; unset n; echo "${u:-a}${u-b}${n:-c}${n-d}"' 'acd'
c 'expansion: ${v:=w} assigns' 'unset v; : ${v:=x}; echo $v' 'x'
c 'expansion: ${v:+w}' 'v=1; u=; echo "${v:+a}${u:+b}${n:+c}"' 'a'
c 'expansion: ${v#p} ${v##p} ${v%s} ${v%%s}' 'v=a.b.c; echo "${v#*.} ${v##*.} ${v%.*} ${v%%.*}"' 'b.c c a.b a'
c 'expansion: ${#v}' 'v=hello; echo ${#v}' '5'
c 'expansion: ${10} needs braces' 'set a b c d e f g h i j k; echo "${10} ${11}"' 'j k'
c 'expansion: $@ and $* quoted, IFS' 'set "a b" c; IFS=:; echo "$*"; IFS=" "; for x in "$@"; do echo "[$x]"; done' 'a b:c
[a b]
[c]'
c 'expansion: "$@" with no arguments is empty' 'set --; set -- "$@" x; echo $#' '1'
c 'expansion: unquoted splitting on IFS' 'v="a  b"; set -- $v; echo $#' '2'
c 'expansion: IFS=, keeps empty fields' 'IFS=,; v="a,,b"; set -- $v; echo $#' '3'
c 'expansion: pathname expansion and set -f' 'cd /; set -f; echo /u*; set +f; echo /usr' '/u*
/usr'
c 'expansion: tilde' 'HOME=/h; echo ~ ~/x' '/h /h/x'
c 'expansion: no field splitting in assignment' 'v="a  b"; w=$v; echo "$w"' 'a  b'
c 'expansion: single quotes keep special characters' "printf '%s\\n' '\$HOME \"q\" \\n'" '$HOME "q" \n'

# Arithmetic
c 'arithmetic: operators' 'echo $((7 / 2)) $((7 % 3)) $((2 * 3 + 1)) $((1 << 4)) $((5 & 3)) $((5 | 3)) $((5 ^ 3)) $((-3 + 1))' '3 1 7 16 1 7 6 -2'
c 'arithmetic: comparison, logic, ternary' 'echo $((1 < 2)) $((2 < 1)) $((1 && 0)) $((1 || 0)) $((!0)) $((1 ? 5 : 6))' '1 0 0 1 1 5'
c 'arithmetic: variables, assignment, ++ is not required' 'x=3; echo $((x * 2)) $((x = 5)) $x' '6 5 5'
c 'arithmetic: hexadecimal and octal constants' 'echo $((0x10)) $((010))' '16 8'

# Command substitution, quoting
c 'command substitution: $() nested' 'echo "$(echo "$(echo a)b")c"' 'abc'
c 'command substitution: backquotes' 'echo `echo a``echo b`' 'ab'
c 'command substitution: trailing newlines are removed' 'v=$(printf "a\n\n\n"); echo "[$v]"' '[a]'
c 'quoting: line continuation' 'echo a\
b' 'ab'
c 'quoting: single quotes keep everything' "echo 'a\"b\$c'" 'a"b$c'
c 'quoting: backslash in double quotes' 'printf "%s\n" "a\$b\\c\"d"' 'a$b\c"d'

# Here-documents
c 'here-document: expansion' 'v=1; cat <<EOF
a $v $(echo 2)
EOF' 'a 1 2'
c 'here-document: quoted delimiter' 'v=1; cat <<"EOF"
a $v
EOF' 'a $v'
c 'here-document: <<- strips tabs' 'cat <<-EOF
	a
		b
	EOF' 'a
b'

# Control
c 'case: patterns, alternatives, default' 'for w in abc x.o q; do case $w in a*|b*) echo A;; *.o) echo O;; *) echo D;; esac; done' 'A
O
D'
c 'case: [] and ? and quoted pattern' 'case "a*" in "a*") echo q;; esac; case b in [a-c]) echo r;; esac; case ab in ?) echo no;; ??) echo yes;; esac' 'q
r
yes'
c 'for: default list is "$@"' 'set -- a b; for x do echo $x; done' 'a
b'
c 'while, until, break, continue' 'i=0; while :; do i=$((i+1)); [ $i -lt 3 ] && continue; break; done; echo $i; until [ $i -ge 5 ]; do i=$((i+1)); done; echo $i' '3
5'
c 'break 2' 'for a in 1 2; do for b in x y; do echo $a$b; break 2; done; done' '1x'
c 'if, elif, else' 'if false; then echo 1; elif true; then echo 2; else echo 3; fi' '2'
c 'lists: && || and !' 'true && echo a; false || echo b; ! false && echo c; false && echo d || echo e' 'a
b
c
e'
c 'pipeline: status of the last command, ! negation' 'false | true; echo $?; true | false; echo $?; ! true | false; echo $?' '0
1
0'
c 'group and subshell' 'v=1; (v=2; echo $v); echo $v; { v=3; }; echo $v' '2
1
3'
c 'function: arguments, return, recursion' 'f() { if [ $1 -le 1 ]; then echo 1; else echo $(( $1 * $(f $(($1 - 1))) )); fi; }; f 5' '120'
c 'function: positional parameters are restored' 'f() { set -- x; echo $1; }; set -- a; f; echo $1' 'x
a'
c 'function: return status and $?' 'f() { return 3; }; f; echo $?' '3'
c 'function: redirection on definition' 'f() { echo out; } >&2; f 2>&1' 'out'
c 'eval' 'v="echo \"a b\""; eval $v; x=1; eval "y=\$x"; echo $y' 'a b
1'
c 'dot command' 'echo "v=7" >/tmp/p4-dot.$$; . /tmp/p4-dot.$$; echo $v; rm -f /tmp/p4-dot.$$' '7'
c 'exec with redirections only' 'exec 3>&1; echo a >&3; exec 3>&-; echo b' 'a
b'
c 'redirection: 2>&1 order' '(echo e >&2; echo o) 2>&1 >/dev/null' 'e'
c 'redirection: <> read-write and file descriptors' 'echo abc >/tmp/p4-rw.$$; exec 4<>/tmp/p4-rw.$$; read -r x <&4; echo $x; exec 4>&-; rm -f /tmp/p4-rw.$$' 'abc'
c 'read: IFS and -r' 'printf "%s\n" "a b  c\\d" | { read -r x y; echo "$x|$y"; }' 'a|b  c\d'
c 'read: backslash continuation without -r' 'printf "%s\n%s\n" "a\\" b | { read x; echo $x; }' 'ab'
c 'read: reads the last line without a newline' 'printf "a" | { read x; echo "$x"; }' 'a'
c 'getopts' 'set -- -a -b arg x; while getopts ab: o; do echo "$o=$OPTARG"; done; shift $((OPTIND-1)); echo "$1"' 'a=
b=arg
x'
c 'getopts: unknown option sets ?' 'set -- -z; getopts a o 2>/dev/null; echo $o' '?'
c 'shift' 'set a b c; shift; echo $1 $#; shift 2; echo $#' 'b 2
0'
s 'shift: too many is an error (non-interactive shell exits)' 'set a; shift 2; echo no' '1'
c 'set --' 'set -- a b; set --; echo $#' '0'
c '$-, $$ and $?' 'echo $? >/dev/null; [ -n "$$" ] && echo pid; case $- in *e*) echo e;; *) echo noe;; esac' 'pid
noe'
c '$! and wait' 'true & p=$!; wait $p; echo $?; (exit 4) & wait $!; echo $?' '0
4'
c 'wait without arguments' 'sleep 0 & sleep 0 & wait; echo done' 'done'
c 'trap: EXIT runs on exit' 'trap "echo bye" EXIT; echo hi' 'hi
bye'
c 'trap: EXIT runs in the status of exit' '(trap "echo t" EXIT; exit 3); echo $?' 't
3'
c 'trap: signal handler' 'trap "echo got" TERM; kill -TERM $$; echo after' 'got
after'
c 'trap: ignore with an empty string' 'trap "" TERM; kill -TERM $$; echo alive' 'alive'
c 'trap: reset with -' 'trap "echo x" EXIT; trap - EXIT; echo end' 'end'
c 'set -e: failure exits, conditions do not' 'set -e; if false; then :; fi; false || true; echo ok; false; echo no' 'ok'
c 'set -e: not triggered in a && list' 'set -e; false && true; echo ok' 'ok'
c 'set -u: unset variable is an error' 'set -u; echo ${x-d}; (echo $x) 2>/dev/null; [ $? -ne 0 ] && echo err' 'd
err'
c 'set -x writes to standard error' 'set -x; echo a' '+ echo a
a'
c 'readonly and unset' 'readonly r=1; (r=2) 2>/dev/null; echo $r; v=1; unset v; echo "[${v-unset}]"' '1
[unset]'
c 'export and the environment of a command' 'export A=1; B=2; sh -c "echo \$A \${B-none}"; C=3 sh -c "echo \$C"; echo "${C-none}"' '1 none
3
none'
c 'variable assignment before a function is visible in it' 'f() { echo $V; }; V=1 f' '1'
c 'command -v finds a function, a builtin and a program' 'f() { :; }; command -v f; command -v cd; command -v ls >/dev/null && echo found' 'f
cd
found'
c 'command -v for a missing name fails' 'command -v no-such-program-here >/dev/null; echo $?' '1'
c 'command skips functions' 'echo() { printf "F\n"; }; command echo x' 'x'
c 'type is not required, command -V is: the shell has cd' 'cd /tmp && pwd -P' '/tmp'
c 'cd and pwd: -P resolves links' 'mkdir -p /tmp/p4-d.$$/t; ln -s t /tmp/p4-d.$$/l; cd /tmp/p4-d.$$/l; pwd -P | sed "s|.*/||"; rm -rf /tmp/p4-d.$$' 't'
c 'umask' 'umask 027; case $(umask) in 027|0027) echo ok;; esac' 'ok'
c 'ulimit -n prints a number' 'ulimit -n | grep -q "^[0-9][0-9]*$" && echo ok' 'ok'
c 'kill -l lists names' 'kill -l | grep -q TERM && echo ok' 'ok'
c 'printf is the external program' 'command -v printf' '/opt/curve/bin/printf'
c 'test and [ builtins' 'test 1 -lt 2 && [ a = a ] && [ -d / ] && echo ok' 'ok'
c 'echo -n and escapes are not relied on: printf is used' 'printf "%s %s\n" a b' 'a b'
c 'exit status of a command not found' 'no-such-program-here 2>/dev/null; echo $?' '127'
c 'exit status of a file that cannot be executed' 'echo x >/tmp/p4-nx.$$; /tmp/p4-nx.$$ 2>/dev/null; echo $?; rm -f /tmp/p4-nx.$$' '126'
c 'exit with a value over 255 wraps' '(exit 257); echo $?' '1'
c 'alias is expanded in later commands only' 'alias say="echo A"; eval say' 'A'
c 'here-document in a function inside command substitution' 'f() { cat <<E
in f
E
}; echo "$(f)"' 'in f'
c 'long pipelines and SIGPIPE' 'yes | head -n 3 | wc -l' '3'
c 'case in a command substitution, pattern with both parentheses' 'echo $(case a in (a) echo yes;; esac)' 'yes'
c 'comments after a command and in a list' 'echo a # b
# c
echo d' 'a
d'
c 'empty then-branch needs a command: colon works' 'if :; then :; fi; echo ok' 'ok'
c 'name=value with an empty value and set' 'v=; set | grep -q "^v=" && echo set' 'set'
c 'LINENO is a number in a script file' 'printf "echo \$LINENO\n" >/tmp/p4-ln.$$; sh /tmp/p4-ln.$$; rm -f /tmp/p4-ln.$$' '1'
c 'PWD is set and OLDPWD follows cd' 'cd /tmp; cd /; echo "$PWD $OLDPWD"' '/ /tmp'
c 'IFS whitespace and non-whitespace mix' 'IFS=": "; v="a: b"; set -- $v; echo $#' '2'
c 'for with an empty expansion runs zero times' 'n=0; for x in $e; do n=1; done; echo $n' '0'
c 'nested double quotes in a command substitution' 'echo "$(echo "a b")"' 'a b'
c 'a trap on EXIT sees the exit status' 'trap "echo \$?" EXIT; exit 5' '5'

# Translated strings $"..." (bash; not in POSIX, where the result is
# unspecified).  The glibc scripts ldd, sotruss and xtrace write their messages
# this way.  With no message catalog the string is the same as "...": oksh
# patch 0005.  The expectations were taken from bash run as a black box.
c 'translated string: $"text" is "text"' 'echo $"hello world"' 'hello world'
c 'translated string: parameter expansion inside' 'x=world; echo $"hello $x"' 'hello world'
c 'translated string: command substitution inside' 'echo $"n=$(echo 3)"' 'n=3'
c 'translated string: backslash-dollar and backslash-quote' 'echo $"a\$b \"c\""' 'a$b "c"'
c 'translated string: a single word, spaces kept' 'set -- $"a  b" c; echo $#' '2'
c 'translated string: next to other quoting' 'echo $"a"b'"'"'c'"'"'$"d"' 'abcd'
c 'translated string: in an assignment' 'v=$"val"; echo "$v"' 'val'
c 'translated string: in a case word' 'case $"a" in a) echo yes;; esac' 'yes'
c 'translated string: in a for list' 'for i in $"a" $"b"; do printf %s "$i"; done' 'ab'
c 'translated string: as an argument of printf' 'printf "%s|" $"one" $"two"' 'one|two|'
c 'translated string: inside a command substitution' 'echo "$(echo $"in")"' 'in'
c 'translated string: inside backquotes' 'echo `echo $"bq"`' 'bq'
c 'translated string: in the default of ${v:-...}' 'unset y; echo ${y:-$"dflt"}' 'dflt'
c 'translated string: in the default of "${v:-...}"' 'unset y; echo "${y:-$"dflt"}"' 'dflt'
c 'translated string: in a here-document stays literal' 'cat <<E
x $"hd"
E' 'x $"hd"'
c 'translated string: dollar at the end of a double-quoted string' 'echo "a$"' 'a$'
c 'translated string: dollar, then a double-quoted string, inside quotes' 'echo "a$"b' 'a$b'
c 'translated string: escaped dollar stays' 'echo \$"a"' '$a'
c 'translated string: in single quotes stays' "echo '\$\"a\"'" '$"a"'
c 'translated string: dollar and a space then a string' 'echo $ "a"' '$ a'
c 'translated string: $$ then a string' 'echo $$"a" | grep -c "^[0-9][0-9]*a$"' '1'
c 'translated string: the empty string' 'set -- $""; echo $#' '1'
c 'translated string: a dollar at the end of the word' 'echo a$' 'a$'

# Known limitation of oksh 7.9 (not counted): the closing parenthesis of a case
# pattern inside $( ) ends the command substitution early.  Scripts for Curve
# write the pattern as (a).
out=$("$SH" -c 'echo $(case a in a) echo yes;; esac)' 2>&1)
if [ "$out" = yes ]; then echo "known: case pattern a) inside \$( ) works"; else echo "known: case pattern a) inside \$( ) is a syntax error; write (a)"; fi

echo "cases: $total, failed: $fails"
exit "$fails"
