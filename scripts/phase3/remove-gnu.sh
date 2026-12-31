#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Remove the GNU coreutils, findutils, grep, sed, gawk, procps-ng and psmisc
# packages from the image.  Runs in the "removal" stage of
# containers/Containerfile.phase3.  The file lists in /phase3/manifests come
# from gen-manifests.sh; /phase3/programs.list says which names have a
# replacement.
#
# Order, so that the shell stays usable throughout:
#
#   1. Checks: the tools this script uses are the Phase 3 ones (first in
#      PATH, in /opt/curve/bin); every replacement named in programs.list
#      exists; no program or library outside procps-ng links libproc2.
#   2. The /usr/bin and /usr/sbin entry of every program with a replacement is
#      replaced by a link to /opt/curve/bin, one rename(2) per name.  The GNU
#      program is gone at that moment and the name never stops resolving, so
#      #!/usr/bin/env lines and absolute paths keep working.
#   3. All other files of the seven packages are removed: the programs
#      without a replacement, manual pages, Info files, message catalogs, the
#      gawk extensions and awk library, libproc2 with its headers and
#      pkg-config file, libstdbuf.so and the documents.
#
# Kept on purpose:
#   * /usr/bin/env and the other links of step 2 (D5 of the Phase 3 plan):
#     scripts and test suites name programs by absolute path, and
#     "#!/usr/bin/env" is the first line of the scripts of Perl, Python,
#     curl, autoconf and many more;
#   * kill, which util-linux installs;
#   * /usr/share/info/dir, which is rebuilt with the Phase 1 install-info.
# Directories that a package owned are removed when they end up empty, except
# the shared ones listed in protected().
set -eu

M=/phase3/manifests
L=/phase3/programs.list
pkgs="coreutils findutils grep sed gawk procps-ng psmisc"

protected() {
	case $1 in
	/|/usr|/usr/bin|/usr/sbin|/usr/lib|/usr/libexec|/usr/include|/usr/share|/etc|/var|/var/cache|/var/lib|/opt|/bin|/sbin|/lib) return 0 ;;
	/usr/lib/pkgconfig|/usr/share/pkgconfig) return 0 ;;
	/usr/share/man|/usr/share/info|/usr/share/doc|/usr/share/locale|/usr/share/aclocal) return 0 ;;
	/usr/share/man/man[0-9n]|/usr/share/man/man[0-9]*|/usr/share/man/mann) return 0 ;;
	/usr/share/locale/*) return 0 ;;
	/usr/share/man/??|/usr/share/man/??_*) return 0 ;;
	esac
	return 1
}

# 1. Checks.
for t in rm ln mv rmdir sed sort cat grep find readlink; do
	p=$(command -v "$t" || :)
	case $p in
	/opt/curve/bin/*) ;;
	*) echo "remove-gnu: $t resolves to '${p:--}', not to /opt/curve/bin" >&2; exit 1 ;;
	esac
done
while read -r name src dir; do
	case $name in ''|'#'*) continue ;; esac
	[ "$src" != none ] || continue
	if [ ! -e "/opt/curve/bin/$name" ] && [ ! -L "/opt/curve/bin/$name" ]; then
		echo "remove-gnu: /opt/curve/bin/$name does not exist" >&2
		exit 1
	fi
done <"$L"

# libproc2 must have no consumer outside procps-ng.  The name of a library
# is a string in every file that links it; the files that contain it are
# then checked for a NEEDED entry (the ld.so cache and the man page index
# contain the name too).
grep -v '^d ' "$M/procps-ng.files" | sort >/tmp/procps.files
find / -xdev \( -path /phase3 -o -path /tmp \) -prune -o -type f -size -100M -exec grep -l -a 'libproc2\.so' {} + 2>/dev/null \
	| sort >/tmp/libproc2.cand || :
grep -v -x -F -f /tmp/procps.files /tmp/libproc2.cand >/tmp/libproc2.other || :
users=
while IFS= read -r f; do
	if readelf -d "$f" 2>/dev/null | grep -q 'NEEDED.*libproc2'; then users="$users $f"; fi
done </tmp/libproc2.other
if [ -n "$users" ]; then
	echo "remove-gnu: files outside procps-ng that link libproc2:$users" >&2
	exit 1
fi
echo "libproc2: no file outside procps-ng links it ($(wc -l </tmp/libproc2.other | tr -d ' ') other files mention the name)"
rm -f /tmp/procps.files /tmp/libproc2.cand /tmp/libproc2.other

# 2. Links.
n=0
while read -r name src dir; do
	case $name in ''|'#'*) continue ;; esac
	[ "$src" != none ] || continue
	ln -s "../../opt/curve/bin/$name" "/usr/$dir/.$name.phase3"
	mv -f "/usr/$dir/.$name.phase3" "/usr/$dir/$name"
	n=$((n + 1))
done <"$L"
echo "links in /usr/bin and /usr/sbin: $n"

# 3. The rest of the packages.
for pkg in $pkgs; do
	n=0
	while IFS= read -r p; do
		case $p in "d "*) continue ;; esac
		case $p in /usr/share/info/dir) continue ;; esac
		# The links of step 2 stay.
		if [ -L "$p" ]; then
			case $(readlink "$p") in ../../opt/curve/bin/*) continue ;; esac
		fi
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

# The library cache no longer lists libproc2.
ldconfig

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
: >/var/lib/curve-build/phase3-gnu-removed
