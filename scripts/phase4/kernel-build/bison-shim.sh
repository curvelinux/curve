#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# ADR 0023: bison front end over byacc for curve/kernel-build.  Translates the
# four bison options used by the kernel build (-o FILE, --defines=FILE, -t, -l,
# plus -d/-v) to byacc options and appends an extern YYSTYPE yylval declaration
# when byacc omits it for grammars without %union (scripts/genksyms/parse.y).
set -eu

out=
hdr=
opts=
in=

while [ $# -gt 0 ]; do
	case $1 in
	-o)
		[ $# -ge 2 ] || { echo "bison front end: -o requires an argument" >&2; exit 2; }
		out=$2
		shift
		;;
	-o*)
		out=${1#-o}
		;;
	--defines=*)
		hdr=${1#--defines=}
		;;
	-t|-l|-v|-d)
		opts="$opts $1"
		;;
	-*)
		echo "bison front end: unsupported option: $1" >&2
		exit 2
		;;
	*)
		[ -z "$in" ] || { echo "bison front end: multiple grammar inputs" >&2; exit 2; }
		in=$1
		;;
	esac
	shift
done

[ -n "$in" ] || { echo "bison front end: missing grammar input" >&2; exit 2; }

# shellcheck disable=SC2086 # $opts holds single-letter flags validated above
set -- $opts
[ -n "$out" ] && set -- "$@" -o "$out"
[ -n "$hdr" ] && set -- "$@" -H "$hdr"

/opt/curve/kernel-build/bin/byacc "$@" "$in"

if [ -n "$hdr" ] && [ -f "$hdr" ] && ! grep -q 'yylval' "$hdr"; then
	printf 'extern YYSTYPE yylval;\n' >>"$hdr"
fi
