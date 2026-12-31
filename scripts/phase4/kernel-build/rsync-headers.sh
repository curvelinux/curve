#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# ADR 0021: single-purpose rsync implementation for Linux "make headers_install"
# inside curve/kernel-build.  Accepts only:
#
#   rsync -mrl --include=*/ --include=*\.h --exclude=* SRC DEST
#
# Any other option count, flag, filter or trailing-slash form exits with an
# error and copies nothing.
set -eu

reject() {
	echo "rsync (ADR 0021 headers_install script): unsupported invocation: $*" >&2
	exit 2
}

[ $# -eq 6 ] || reject "$@"
[ "$1" = "-mrl" ] || reject "$@"
[ "$2" = "--include=*/" ] || reject "$@"
[ "$3" = '--include=*\.h' ] || reject "$@"
[ "$4" = "--exclude=*" ] || reject "$@"

src=$5
dest=$6

case $src in
""|-*|*/) reject "$@" ;;
esac
case $dest in
""|-*) reject "$@" ;;
esac
[ -d "$src" ] || { echo "rsync (ADR 0021): source directory not found: $src" >&2; exit 1; }

mkdir -p "$dest"
base=$(basename "$src")

find "$src" \( -type f -o -type l \) -name '*.h' | sort | while IFS= read -r f; do
	rel=${f#"$src"/}
	dir="$dest/$base/$(dirname "$rel")"
	out="$dest/$base/$rel"
	mkdir -p "$dir"
	if [ -L "$f" ]; then
		ln -sfn "$(readlink "$f")" "$out"
	else
		rm -f "$out"
		cat "$f" >"$out"
	fi
done
