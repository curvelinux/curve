#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Summarise wrapper logs (see mkwrappers.sh) into a tab-separated table:
#
#   tool<TAB>form<TAB>class<TAB>pkg<TAB>count
#
#   tool   command name as it was invoked
#   form   an option form (-i, -E, --owner, -name, VAR=, ...) or a
#          pseudo-form in parentheses:
#            (calls)      number of invocations
#            (script)     sh/bash started on a script file (shebang or
#                         explicit); script:NAME rows give the file's base
#                         name
#            (cmd)        sh/bash -c COMMAND
#            (old-style)  tar/ar leading option cluster without a dash
#            feature:X    heuristic match for a GNU-only construct inside a
#                         sed, grep or awk program argument
#   class  P  option is specified by POSIX.1-2024 for that tool
#          X  extension (GNU, BSD or both), or the tool is not in POSIX
#          -  pseudo-form
#   pkg    log file name up to its first dot (libarchive.build.log gives
#          libarchive)
#   count  number of invocations that used the form
#
# Usage: summarize.sh LOG... | sort
# Option data comes from options.txt next to this script.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
[ $# -ge 1 ] || { echo "usage: summarize.sh LOG..." >&2; exit 2; }

for f in "$@"; do
	pkg=${f##*/}
	pkg=${pkg%%.*}
	awk -v pkg="$pkg" -F '\t' -f "$here/summarize.awk" "$here/options.txt" "$f"
done | awk -F '\t' '
	{ k = $1 FS $2 FS $3 FS $4; c[k] += $5 }
	END { for (k in c) print k FS c[k] }'
