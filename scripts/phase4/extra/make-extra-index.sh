#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Write the index of the recipe-only repository extra (ADR 0019, ADR 0020):
# one line per recipe, read from the PKGBUILD of each recipe directory given on
# the command line.  Recipes live on GitLab (gitlab.com/curvelinux/extra) while
# signed prebuilt binaries live on Hugging Face (extra-bin).
#
#   make-extra-index.sh RECIPE_DIR... > index.tsv
#
# Columns: pkgbase, pkgver, pkgrel, license, recipe repository (GitLab),
# commit of the recipe checkout, SHA-256 of the PKGBUILD.
set -eu
[ $# -ge 1 ] || { echo "usage: make-extra-index.sh RECIPE_DIR..." >&2; exit 2; }
printf 'pkgbase\tpkgver\tpkgrel\tlicense\trepository\tcommit\tpkgbuild_sha256\n'
for dir in "$@"; do
	pb=$dir/PKGBUILD
	[ -f "$pb" ] || { echo "no PKGBUILD in $dir" >&2; exit 1; }
	get() { sed -n "s/^$1=//p" "$pb" | head -n 1 | sed "s/^['\"]//; s/['\"]\$//"; }
	name=$(get pkgname)
	repo=https://gitlab.com/curvelinux/extra
	commit=$(git -C "$dir" rev-parse HEAD)
	sum=$(sha256sum "$pb" | cut -d' ' -f1)
	printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$(get pkgver)" "$(get pkgrel)" \
		"$(get license)" "$repo" "$commit" "$sum"
done
