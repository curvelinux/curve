#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Write index.tsv for the transitional recipe-only repository rev (ADR 0030):
# one line per recipe listed in packages.list, verified against the <pkg>/PKGBUILD
# directories of the rev clone.
#
#   make-rev-index.sh PACKAGES_LIST REV_DIR > index.tsv
#
# Columns: pkgbase, pkgver, pkgrel, license, path, pkgbuild_sha256.
set -eu

[ $# -eq 2 ] || { echo "usage: make-rev-index.sh PACKAGES_LIST REV_DIR" >&2; exit 2; }
list=$1
revdir=$2

[ -f "$list" ] || { echo "make-rev-index: missing $list" >&2; exit 1; }
[ -d "$revdir" ] || { echo "make-rev-index: missing directory $revdir" >&2; exit 1; }

get_field() {
	sed -n "s/^$1=//p" "$2" | head -n 1 | sed "s/^['\"]//; s/['\"]\$//"
}

printf 'pkgbase\tpkgver\tpkgrel\tlicense\tpath\tpkgbuild_sha256\n'

listed=
while IFS='	' read -r pkg want_ver _disp want_lic; do
	case $pkg in ''|'#'*) continue ;; esac
	pb="$revdir/$pkg/PKGBUILD"
	[ -f "$pb" ] || { echo "make-rev-index: missing $pb" >&2; exit 1; }
	got_name=$(get_field pkgname "$pb")
	got_ver=$(get_field pkgver "$pb")
	got_rel=$(get_field pkgrel "$pb")
	got_lic=$(get_field license "$pb")
	[ "$got_name" = "$pkg" ] || {
		echo "make-rev-index: $pb pkgname='$got_name', expected '$pkg'" >&2
		exit 1
	}
	[ "$got_ver" = "$want_ver" ] || {
		echo "make-rev-index: $pb pkgver='$got_ver', expected '$want_ver'" >&2
		exit 1
	}
	[ "$got_lic" = "$want_lic" ] || {
		echo "make-rev-index: $pb license='$got_lic', expected '$want_lic'" >&2
		exit 1
	}
	sum=$(sha256sum "$pb" | cut -d' ' -f1)
	printf '%s\t%s\t%s\t%s\t%s/PKGBUILD\t%s\n' \
		"$got_name" "$got_ver" "$got_rel" "$got_lic" "$pkg" "$sum"
	listed="$listed $pkg "
done <"$list"

for d in "$revdir"/*/PKGBUILD; do
	[ -f "$d" ] || continue
	sub=${d%/PKGBUILD}
	sub=${sub##*/}
	case $listed in
	*" $sub "*) ;;
	*)
		echo "make-rev-index: unlisted recipe directory $sub in $revdir" >&2
		exit 1
		;;
	esac
done
