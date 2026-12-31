#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Remove bash from the image.  Runs in the "removal" stage of
# containers/Containerfile.phase4, with oksh as /bin/sh.  The file list in
# /phase4/manifests/bash.files comes from gen-manifests.sh;
# /phase4/manifests/bash-dependents.list names the other files that cannot run
# without bash.
#
# Order, so that the shell stays usable throughout:
#
#   1. Checks: /bin/sh is oksh, the tools this script uses are the Phase 3
#      ones, and the four glibc scripts start with "#!/bin/bash".
#   2. The shebang of the glibc scripts ldd, tzselect, sotruss and xtrace
#      becomes "#!/bin/sh" (only that line; the scripts run under oksh, which
#      scripts/phase4/check-image.sh shows against bash while bash is still
#      installed).
#   3. The files of the bash package are removed: the program, bashbug, the
#      loadable builtins in /usr/lib/bash, the headers, the manual pages, the
#      Info manual, the message catalogs and the documents.
#   4. The files of bash-dependents.list are removed: programs of other
#      packages whose interpreter is /bin/bash and that have no runtime user.
#   5. Every login shell /bin/bash in /etc/passwd (and its backup) and the
#      default shell of useradd become /bin/sh.
#
# Directories that the package owned are removed when they end up empty,
# except the shared ones listed in protected().  Data files that other
# packages install for bash (completions, syntax files of vim) are not part of
# the bash package and stay.
set -eu

M=/phase4/manifests
glibc_scripts="ldd tzselect sotruss xtrace"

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
[ "$(readlink -f /bin/sh)" = /opt/curve/bin/oksh ] || { echo "remove-bash: /bin/sh is not oksh" >&2; exit 1; }
for t in rm ln mv rmdir sed sort cat grep find readlink head stat; do
	p=$(command -v "$t" || :)
	case $p in
	/opt/curve/bin/*) ;;
	*) echo "remove-bash: $t resolves to '${p:--}', not to /opt/curve/bin" >&2; exit 1 ;;
	esac
done
for s in $glibc_scripts; do
	[ "$(head -n 1 "/usr/bin/$s")" = '#!/bin/bash' ] || { echo "remove-bash: /usr/bin/$s does not start with #!/bin/bash" >&2; exit 1; }
done

# 2. The glibc scripts.
for s in $glibc_scripts; do
	f=/usr/bin/$s
	mode=$(stat -c %a "$f")
	sed -i '1s|^#!/bin/bash$|#!/bin/sh|' "$f"
	[ "$(head -n 1 "$f")" = '#!/bin/sh' ] || { echo "remove-bash: shebang of $f not changed" >&2; exit 1; }
	[ "$(stat -c %a "$f")" = "$mode" ] || { echo "remove-bash: mode of $f changed" >&2; exit 1; }
done
echo "shebang changed: $glibc_scripts"

# 3. The bash package.
n=0
while IFS= read -r p; do
	case $p in "d "*) continue ;; esac
	# The Info directory is shared; it is rebuilt below.
	case $p in /usr/share/info/dir) continue ;; esac
	if [ -e "$p" ] || [ -L "$p" ]; then
		rm -f -- "$p"
		n=$((n + 1))
	fi
done <"$M/bash.files"
echo "bash: removed $n files"
sed -n 's/^d //p' "$M/bash.files" | sort -r | while IFS= read -r d; do
	protected "$d" && continue
	rmdir -- "$d" 2>/dev/null || :
done

# 4. Other packages' files that need bash.
n=0
while IFS= read -r p; do
	case $p in ''|'#'*) continue ;; esac
	if [ -e "$p" ] || [ -L "$p" ]; then
		rm -f -- "$p"
		n=$((n + 1))
	fi
done <"$M/bash-dependents.list"
echo "bash-dependents: removed $n files"

# 5. The shell of root and the default shell of useradd.
for f in /etc/passwd /etc/passwd-; do
	[ -f "$f" ] || continue
	sed -i 's|:/bin/bash$|:/bin/sh|' "$f"
done
sed -i 's|^SHELL=/bin/bash$|SHELL=/bin/sh|' /etc/default/useradd

# The Info directory loses the bash manual; the man page index its pages.
(
	cd /usr/share/info
	rm -f dir
	for f in *.info; do
		[ -f "$f" ] && install-info "$f" dir 2>/dev/null
	done
	:
)
makewhatis /usr/share/man /opt/curve/share/man

mkdir -p /var/lib/curve-build
: >/var/lib/curve-build/phase4-bash-removed
