#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Classify the source files of a tree by the license text in their first 80
# lines.  Only the header of each file is looked at; the classification is
# a first pass that a person checks (the class names end in "?" where the
# match is by wording).
#
#   license-scan.sh DIR [SUBDIR...]
#
# Prints CLASS<TAB>path for each file, then a count per class.  The classes
# that matter for Curve: GPL?, LGPL? (copyleft markers), Caldera, LarryWall,
# Ylonen, FSF? (notices of ADR 0026), NONE (no recognised notice).
set -eu

[ $# -ge 1 ] || { echo "usage: license-scan.sh DIR [SUBDIR...]" >&2; exit 2; }
dir=$1
shift
[ $# -gt 0 ] || set -- .
cd "$dir"
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

for sub in "$@"; do
	find "$sub" -type f \( -name '*.c' -o -name '*.h' -o -name '*.y' -o -name '*.l' -o -name '*.sh' \
		-o -name '*.in' -o -name '*.1' -o -name '*.5' -o -name '*.8' -o -name '*.3' -o -name 'Makefile*' \
		-o -name '*.m4' -o -name '*.am' -o -name '*.ac' -o -name '*.build' -o -name '*.txt' \) |
		sort | while IFS= read -r f; do
		h=$(head -n 80 "$f" 2>/dev/null | tr '[:upper:]' '[:lower:]')
		c=
		case $h in *"gnu lesser general"*|*lgpl*) c='LGPL?' ;; esac
		[ -n "$c" ] || case $h in *"gnu general public"*|*"gnu affero"*|*"gpl-"*|*"under the terms of the gpl"*) c='GPL?' ;; esac
		[ -n "$c" ] || case $h in *"caldera international"*) c=Caldera ;; esac
		[ -n "$c" ] || case $h in *"larry wall"*) c=LarryWall ;; esac
		[ -n "$c" ] || case $h in *"tatu ylonen"*) c=Ylonen ;; esac
		[ -n "$c" ] || case $h in *"free software foundation"*) c='FSF?' ;; esac
		[ -n "$c" ] || case $h in *"spdx-license-identifier: 0bsd"*) c=0BSD ;; esac
		[ -n "$c" ] || case $h in *"spdx-license-identifier: "*)
			c=$(printf '%s' "$h" | sed -n 's/.*spdx-license-identifier: *\([^*]*\).*/SPDX:\1/p' | head -n 1 | tr -d '\r' | sed 's/ *$//' | tr '[:lower:]' '[:upper:]') ;; esac
		[ -n "$c" ] || case $h in *"apache license"*|*"apache-2"*) c='Apache?' ;; esac
		[ -n "$c" ] || case $h in *"redistribution and use in source and binary forms"*)
			case $h in *"neither the name"*|*"3. "*"name of"*) c='BSD-3?' ;; *) c='BSD-2?' ;; esac ;; esac
		[ -n "$c" ] || case $h in *"public domain"*|*"unlicense"*|*"cc0"*) c='PD?' ;; esac
		[ -n "$c" ] || case $h in *"permission to use, copy, modify, and/or distribute"*|*"permission to use, copy, modify, and distribute"*) c='ISC?' ;; esac
		[ -n "$c" ] || case $h in *"permission is hereby granted, free of charge"*) c='MIT?' ;; esac
		[ -n "$c" ] || case $h in *"this software is provided 'as-is'"*|*"altered source versions must be plainly marked"*|*"zlib license"*) c='Zlib?' ;; esac
		[ -n "$c" ] || c=NONE
		printf '%s\t%s\n' "$c" "$f"
	done
done | tee "$tmp"
echo "== count per class"
cut -f1 "$tmp" | sort | uniq -c | sort -rn
