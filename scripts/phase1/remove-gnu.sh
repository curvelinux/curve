#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Remove the GNU texinfo, gettext tools, groff and man-db from the image.
# Runs in the "removal" stage of containers/Containerfile.phase1.  The file
# lists in /phase1/manifests come from gen-manifests.sh.
#
# Kept on purpose:
#   * gettext's libraries and headers (/usr/lib/lib*, preloadable_libintl.so,
#     /usr/include/*): other software may link against them.  glibc's own
#     libintl is untouched.
#   * /usr/share/info/dir, which is rebuilt with the Phase 1 install-info.
# Directories that a package owned are removed when they end up empty, except
# the shared ones listed in protected().
set -eu

M=/phase1/manifests

keep() {
	case $1 in
	/usr/share/info/dir) return 0 ;;
	esac
	if [ "$2" = gettext ]; then
		case $1 in
		/usr/lib/lib*|/usr/lib/preloadable_libintl.so|/usr/include/*) return 0 ;;
		esac
	fi
	return 1
}

protected() {
	case $1 in
	/|/usr|/usr/bin|/usr/sbin|/usr/lib|/usr/libexec|/usr/include|/usr/share|/etc|/var|/var/cache|/opt|/bin|/sbin|/lib) return 0 ;;
	/usr/share/man|/usr/share/info|/usr/share/doc|/usr/share/locale|/usr/share/aclocal) return 0 ;;
	/usr/share/man/man[0-9n]|/usr/share/man/man[0-9]*|/usr/share/man/mann) return 0 ;;
	esac
	return 1
}

for pkg in texinfo gettext groff man-db; do
	n=0
	while IFS= read -r p; do
		case $p in "d "*) continue ;; esac
		keep "$p" "$pkg" && continue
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

# The man-db cache directory, if one was created.
rmdir /var/cache/man 2>/dev/null || :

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
: >/var/lib/curve-build/phase1-gnu-removed
