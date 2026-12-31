#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Remove the GNU tar, gzip, diffutils and patch packages, and the GPL helper
# scripts of xz and bzip2, from the image.  Runs in the "removal" stage of
# containers/Containerfile.phase2.  The file lists in /phase2/manifests come
# from gen-manifests.sh: whole packages for tar, gzip, diffutils and patch,
# and the script subsets (xz-scripts.files, bzip2-scripts.files) of the xz and
# bzip2 lists.
#
# Kept on purpose:
#   * xz (programs, liblzma, headers) and bzip2 (program, libbz2, header);
#   * /usr/share/info/dir, which is rebuilt with the Phase 1 install-info;
#   * links in /usr/bin for diff, cmp, patch, tar, gzip, gunzip and zcat,
#     pointing at the replacements.  Test suites and scripts of other
#     software name these tools by absolute path (the Perl Pod::Html tests
#     look for /bin/diff and /usr/bin/diff and fail without one); the links
#     cost nothing.
# Directories that a package owned are removed when they end up empty, except
# the shared ones listed in protected().
set -eu

M=/phase2/manifests

protected() {
	case $1 in
	/|/usr|/usr/bin|/usr/sbin|/usr/lib|/usr/libexec|/usr/include|/usr/share|/etc|/var|/var/cache|/opt|/bin|/sbin|/lib) return 0 ;;
	/usr/share/man|/usr/share/info|/usr/share/doc|/usr/share/locale|/usr/share/aclocal) return 0 ;;
	/usr/share/man/man[0-9n]|/usr/share/man/man[0-9]*|/usr/share/man/mann) return 0 ;;
	/usr/share/locale/*) return 0 ;;
	/usr/share/man/??|/usr/share/man/??_*) return 0 ;;
	esac
	return 1
}

for pkg in tar gzip diffutils patch xz-scripts bzip2-scripts; do
	n=0
	while IFS= read -r p; do
		case $p in "d "*) continue ;; esac
		case $p in /usr/share/info/dir) continue ;; esac
		if [ -e "$p" ] || [ -L "$p" ]; then
			rm -f -- "$p"
			n=$((n + 1))
		fi
	done <"$M/$pkg.files"
	echo "$pkg: removed $n files"
	sed -n 's/^d //p' "$M/$pkg.files" | sort -r | while IFS= read -r d; do
		protected "$d" && continue
		rmdir -- "$d" 2>/dev/null || :
	done
done

# Compatibility links for software that names the tools by absolute path.
for t in diff cmp patch tar gzip gunzip zcat; do
	if [ ! -e "/usr/bin/$t" ] && [ ! -L "/usr/bin/$t" ]; then
		ln -s "../../opt/curve/bin/$t" "/usr/bin/$t"
	fi
done

# Rebuild the Info directory without the removed manuals.
(
	cd /usr/share/info
	rm -f dir
	for f in *.info; do
		[ -f "$f" ] && install-info "$f" dir 2>/dev/null
	done
	:
)

# Re-index the man pages that remain.
makewhatis /usr/share/man /opt/curve/share/man

mkdir -p /var/lib/curve-build
: >/var/lib/curve-build/phase2-gnu-removed
