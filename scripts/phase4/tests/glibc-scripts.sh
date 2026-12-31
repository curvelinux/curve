#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Run the four shell scripts of glibc (ldd, tzselect, sotruss, xtrace) as black
# boxes: their options, their messages and what they do to a real program.
# The scripts are not read.
#
#   glibc-scripts.sh compare OUTFILE   shadow image, where bash is still
#       installed: each case runs under bash and under oksh; the outputs must
#       be the same, apart from the one known difference below.
#   glibc-scripts.sh direct OUTFILE    removal image: each case runs the script
#       by its own name, so the shebang decides which shell runs it.
#
# The output of each case, with addresses replaced, is written to OUTFILE
# (blocks "== case NAME").  compare-passes.sh checks that the "oksh" blocks of
# the shadow pass equal the "direct" blocks of the removal pass.
#
# The scripts write their messages as $"..." (bash's translated strings).  oksh
# patch 0005 reads that as "...", so the usage, version and error texts are the
# same under bash and oksh and have no "$" in front.  The "direct" mode checks
# that no line of the output starts with a "$".
#
# Status: the number of unexpected differences (compare), or 0 (direct).
# shellcheck disable=SC2086 # the commands are word-split on purpose
set -u

[ $# -eq 2 ] || { echo "usage: glibc-scripts.sh compare|direct OUTFILE" >&2; exit 2; }
mode=$1 outfile=$2
: >"$outfile"
bad=0

# Addresses and the two lines of tzselect that show the time of the run.
norm() { sed 's/0x[0-9a-f]\{4,\}/0xADDR/g; /^Selected time is now/d; /^Universal Time is now/d'; }

# run SHELLNAME SCRIPT ARGS...: output, with the status on a last line.  The
# standard input is $IN (empty unless a case sets it); every run has a limit
# of 60 seconds.
IN=
run() {
	sh_=$1
	shift
	case $sh_ in
	direct) printf '%s' "$IN" | timeout 60 "$@" 2>&1; echo "status $?" ;;
	*) printf '%s' "$IN" | timeout 60 "$sh_" "$@" 2>&1; echo "status $?" ;;
	esac
}

# case NAME KIND SCRIPT ARGS...: KIND is "work" or "msg" (the output must be the
# same; "msg" is for messages) or "menu" (a select menu: bash and oksh lay the
# entries out differently, so the words of the output are compared as a
# multiset, and the lines after "Based on" exactly).
runcase() {
	name=$1 kind=$2
	shift 2
	if [ "$mode" = direct ]; then
		run direct "$@" | norm >/tmp/gs.direct
		{ echo "== case $name direct"; cat /tmp/gs.direct; } >>"$outfile"
		if grep -q '^\$' /tmp/gs.direct; then
			echo "FAIL: $name: a line starts with a dollar sign"
			grep '^\$' /tmp/gs.direct | head -n 3 | sed 's/^/    /'
			bad=$((bad + 1))
		else
			echo "ran: $name"
		fi
		return
	fi
	run bash "$@" | norm >"/tmp/gs.bash"
	run oksh "$@" | norm >"/tmp/gs.oksh"
	{ echo "== case $name bash"; cat /tmp/gs.bash; echo "== case $name oksh"; cat /tmp/gs.oksh; } >>"$outfile"
	if cmp -s /tmp/gs.bash /tmp/gs.oksh; then
		echo "ok: $name (identical)"
		return
	fi
	if [ "$kind" = menu ]; then
		wa=$(tr -s ' \t\n' '\n' </tmp/gs.bash | sort)
		wb=$(tr -s ' \t\n' '\n' </tmp/gs.oksh | sort)
		ra=$(sed -n '/^Based on/,$p' /tmp/gs.bash)
		rb=$(sed -n '/^Based on/,$p' /tmp/gs.oksh)
		if [ "$wa" = "$wb" ] && [ "$ra" = "$rb" ] && [ -n "$ra" ]; then
			echo "ok: $name (same words and same result; the menu is laid out differently)"
			return
		fi
	fi
	echo "FAIL: $name differs between bash and oksh"
	diff /tmp/gs.bash /tmp/gs.oksh | head -n 10 | sed 's/^/    /'
	bad=$((bad + 1))
}

# bash and oksh by absolute path in "compare"; in "direct" the scripts are run
# by name.
if [ "$mode" = direct ]; then
	L=ldd T=tzselect S=sotruss X=xtrace
else
	L=/usr/bin/ldd T=/usr/bin/tzselect S=/usr/bin/sotruss X=/usr/bin/xtrace
fi

runcase ldd-program work $L /usr/bin/ls
runcase ldd-several work $L /usr/bin/ls /usr/bin/true /usr/lib/libc.so.6
runcase ldd-static-or-script msg $L /usr/bin/ldd
runcase ldd-missing msg $L /nonexistent
runcase ldd-no-argument msg $L
runcase ldd-help msg $L --help
runcase ldd-version msg $L --version
runcase ldd-unknown-option msg $L --no-such-option /usr/bin/ls
IN='1
1
'
runcase tzselect-coordinate menu $T -c +4852+00220
runcase tzselect-coordinate-2 menu $T -c +3554+13945
IN=
runcase tzselect-help msg $T --help
runcase tzselect-version msg $T --version
runcase tzselect-unknown-option msg $T --no-such-option
runcase sotruss-program work $S -- /usr/bin/true
runcase sotruss-no-argument msg $S
runcase sotruss-help msg $S --help
runcase sotruss-version msg $S --version
runcase xtrace-help msg $X --help
runcase xtrace-usage msg $X --usage
runcase xtrace-version msg $X --version
runcase xtrace-no-argument msg $X
runcase xtrace-unknown-option msg $X --no-such-option

echo "unexpected differences: $bad"
exit "$bad"
