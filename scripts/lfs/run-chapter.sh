#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Run LFS book page scripts in order, inside a build container.
#
#   run-chapter.sh CHAPTER [CHAPTER...]
#
# Environment:
#   CURVE_BOOK     directory holding chapterNN/*.sh   (default /curve/book)
#   CURVE_SKIP     skip list                          (default /curve/skip-pages)
#   CURVE_SOURCES  writable source tarball directory  (default /sources)
#   CURVE_STATE    directory for completion markers   (default /var/lib/curve-build)
#   RUN_TESTS      1 to run package test suites       (default 0)
#   CURVE_NICE     niceness for page scripts          (default 19)
#
# For a page with a "# pkg:" header the tarball is unpacked in
# $CURVE_SOURCES, the page runs from the unpacked directory (as the book
# assumes), and the directory is removed afterwards.  Completed pages leave
# a marker so an interrupted run can resume from a committed snapshot.
set -eu

book=${CURVE_BOOK:-/curve/book}
skip=${CURVE_SKIP:-/curve/skip-pages}
src=${CURVE_SOURCES:-/sources}
state=${CURVE_STATE:-/var/lib/curve-build}
RUN_TESTS=${RUN_TESTS:-0}
export RUN_TESTS

for ch in "$@"; do
	for page in "$book/$ch"/*.sh; do
		name=$(basename "$page" .sh)
		marker=$state/$ch/$name.done
		if grep -qx "$ch/$name" "$skip" 2>/dev/null; then
			echo "=== skip $ch/$name (container model)"
			continue
		fi
		if [ -e "$marker" ]; then
			echo "=== done $ch/$name (marker present)"
			continue
		fi
		pkg=$(sed -n 's/^# pkg: //p' "$page")
		dir=
		cd "$src"
		if [ -n "$pkg" ]; then
			dir=$(tar -tf "$pkg" | sed -n '1{s|^\./||;s|/.*||;p;}')
			[ -n "$dir" ] || { echo "cannot find top dir of $pkg" >&2; exit 1; }
			rm -rf "$dir"
			# Ownership in tarballs is irrelevant for build trees, and uids
			# beyond the rootless user namespace (e.g. less-679) cannot be set.
			tar --no-same-owner -xf "$pkg"
			cd "$dir"
		fi
		echo "=== start $ch/$name $(date -u +%FT%TZ)"
		start=$(date +%s)
		if ! nice -n "${CURVE_NICE:-19}" bash +h -e "$page"; then
			echo "=== FAILED $ch/$name" >&2
			exit 1
		fi
		cd "$src"
		[ -z "$dir" ] || rm -rf "$dir"
		mkdir -p "$state/$ch"
		echo "$(( $(date +%s) - start ))s" >"$marker"
		echo "=== end $ch/$name ($(cat "$marker"))"
	done
done
