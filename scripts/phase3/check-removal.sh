#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Show that nothing in the image still refers to the removed GNU components,
# and that the replacements answer under the old names.  Run in a container of
# the removal image (see run-pass.sh), with /phase3 mounted (programs.list and
# manifests).  Every "FAIL" line is a failed check; the script ends with the
# number of them and exits with that status (0 = none).
# shellcheck disable=SC2015 # "ok ... || fail ..." after a test is intended
set -u

P=/phase3
fails=0
# lookup NAME: the first executable file of that name in PATH (not a shell
# builtin, which "command -v" would report for echo, printf, test, ...).
lookup() {
	_ifs=$IFS; IFS=:
	for _d in $PATH; do
		if [ -x "$_d/$1" ] && [ ! -d "$_d/$1" ]; then IFS=$_ifs; echo "$_d/$1"; return 0; fi
	done
	IFS=$_ifs
	echo -
	return 1
}
fail() { echo "FAIL: $*"; fails=$((fails + 1)); }
ok() { echo "ok: $*"; }

echo "== PATH lookups of the programs that have a replacement"
odd=0
while read -r name src dir; do
	case $name in ''|'#'*) continue ;; esac
	[ "$src" != none ] || continue
	p=$(lookup "$name")
	case $p in
	/opt/curve/bin/*) ;;
	*) odd=$((odd + 1)); echo "FAIL: $name resolves to $p"; fails=$((fails + 1)) ;;
	esac
done <"$P/programs.list"
echo "names resolving outside /opt/curve/bin: $odd"

echo
echo "== /usr/bin and /usr/sbin links (D5): every program with a replacement"
bad=0
n=0
while read -r name src dir; do
	case $name in ''|'#'*) continue ;; esac
	[ "$src" != none ] || continue
	n=$((n + 1))
	f=/usr/$dir/$name
	if [ ! -L "$f" ]; then echo "FAIL: $f is not a link"; bad=$((bad + 1)); continue; fi
	case $(readlink -f "$f") in
	/opt/curve/bin/*) ;;
	*) echo "FAIL: $f -> $(readlink -f "$f")"; bad=$((bad + 1)) ;;
	esac
done <"$P/programs.list"
echo "links checked: $n, bad: $bad"
fails=$((fails + bad))
[ -x /usr/bin/env ] && ok "/usr/bin/env exists" || fail "/usr/bin/env is missing"
[ -L /usr/bin/awk ] && [ "$(readlink -f /usr/bin/awk)" = /opt/curve/bin/awk ] && ok "/usr/bin/awk -> /opt/curve/bin/awk" || fail "/usr/bin/awk"
case $(readlink -f /usr/bin/egrep) in /opt/curve/bin/grep) ok "egrep is grep" ;; *) fail "egrep: $(readlink -f /usr/bin/egrep)" ;; esac
case $(readlink -f /usr/bin/fgrep) in /opt/curve/bin/grep) ok "fgrep is grep" ;; *) fail "fgrep: $(readlink -f /usr/bin/fgrep)" ;; esac
# kill is the util-linux program.
if [ -f /usr/bin/kill ] && [ ! -L /usr/bin/kill ]; then ok "/usr/bin/kill is a file (util-linux)"; else fail "/usr/bin/kill"; fi

echo
echo "== programs without a replacement are gone (PATH and /usr)"
while read -r name src dir; do
	case $name in ''|'#'*) continue ;; esac
	[ "$src" = none ] || continue
	p=$(lookup "$name") || p=
	[ -z "$p" ] || fail "$name still resolves to $p"
	for f in /usr/bin/$name /usr/sbin/$name /opt/curve/bin/$name; do
		if [ -e "$f" ] || [ -L "$f" ]; then fail "$f exists"; fi
	done
done <"$P/programs.list"
echo "(end)"

echo
echo "== files of the manifests that are still there (the links of D5 and /usr/share/info/dir are expected)"
left=0
for m in "$P"/manifests/*.files; do
	while IFS= read -r p; do
		case $p in "d "*) continue ;; /usr/share/info/dir) continue ;; esac
		if [ -L "$p" ]; then
			case $(readlink "$p") in ../../opt/curve/bin/*) continue ;; esac
		fi
		if [ -e "$p" ] || [ -L "$p" ]; then echo "FAIL: ${m##*/}: $p"; left=$((left + 1)); fi
	done <"$m"
done
echo "files left: $left"
fails=$((fails + left))

echo
echo "== directories of the packages that are still there (shared directories are expected)"
for m in "$P"/manifests/*.files; do
	sed -n 's/^d //p' "$m"
done | sort -u | while IFS= read -r d; do
	[ -d "$d" ] || continue
	case $d in
	/|/usr|/usr/bin|/usr/sbin|/usr/lib|/usr/libexec|/usr/include|/usr/share|/etc|/var|/var/cache|/var/lib|/opt|/bin|/sbin|/lib) continue ;;
	/usr/lib/pkgconfig|/usr/share/man|/usr/share/info|/usr/share/doc|/usr/share/locale|/usr/share/aclocal) continue ;;
	/usr/share/man/*|/usr/share/locale/*) continue ;;
	esac
	echo "$d ($(find "$d" | wc -l) entries)"
done
echo "(end)"

echo
echo "== libproc2, libstdbuf and the gawk extensions"
for f in /usr/lib/libproc2* /usr/include/libproc2 /usr/lib/pkgconfig/libproc2.pc /usr/libexec/coreutils /usr/lib/gawk \
	/usr/libexec/awk /usr/share/awk /usr/libexec/frcode /usr/include/gawkapi.h; do
	if [ -e "$f" ] || [ -L "$f" ]; then fail "$f exists"; fi
done
if [ -e /opt/curve/lib/libstdbuf.so ]; then ok "/opt/curve/lib/libstdbuf.so"; else fail "libstdbuf.so is missing"; fi

echo
echo "== GNU message catalogs left behind"
c=$(find /usr/share/locale \( -name 'coreutils.mo' -o -name 'findutils.mo' -o -name 'grep.mo' -o -name 'sed.mo' -o -name 'gawk.mo' \
	-o -name 'procps-ng.mo' -o -name 'psmisc.mo' \) 2>/dev/null | head)
if [ -n "$c" ]; then echo "$c"; fail "catalogs left"; fi
echo "(end)"

echo
echo "== dangling symlinks (information; /var/lock points into /run, which is empty in a container)"
find / -xdev -xtype l 2>/dev/null | grep -v '^/proc' | sort
echo "(end)"

echo
echo "== every ELF file of /usr and /opt resolves its libraries; libproc2 has no consumer"
miss=0
nelf=0
users=0
elf=$(printf '\177ELF')
find /usr /opt -xdev -type f \( -perm -u+x -o -name '*.so' -o -name '*.so.*' \) 2>/dev/null | while IFS= read -r f; do
	[ "$(head -c 4 "$f" 2>/dev/null)" = "$elf" ] || continue
	echo "$f"
done >/tmp/elf.list
nelf=$(wc -l </tmp/elf.list | tr -d ' ')
while IFS= read -r f; do
	out=$(ldd "$f" 2>&1) || :
	case $out in
	*"not found"*) echo "missing library: $f"; printf '%s\n' "$out" | grep 'not found'; miss=$((miss + 1)) ;;
	esac
	case $out in
	*libproc2*) echo "links libproc2: $f"; users=$((users + 1)) ;;
	esac
done </tmp/elf.list
echo "ELF files: $nelf, with missing libraries: $miss, linking libproc2: $users"
fails=$((fails + miss + users))

echo
echo "== libraries that /opt/curve links (no libcrypt, libacl, libattr, libcrypto, libstdc++)"
# The programs of Phase 3 (curio, credere's grep, find, xargs, sort, awk, join,
# unexpand, pathchk, stdbuf and libstdbuf.so) must be clean.  The programs of
# earlier phases are listed as NOTE: bsdtar, bsdcpio, bsdcat and bsdunzip link
# libcrypto through libarchive (Phase 2).
phase3=" curio libstdbuf.so $(awk '$0 !~ /^#/ && $2 == "credere" { printf "%s ", $1 }' "$P/programs.list")"
while IFS= read -r f; do
	case $f in /opt/curve/*) ;; *) continue ;; esac
	[ -L "$f" ] && continue
	ldd "$f" 2>/dev/null | awk -v f="$f" '/libcrypt\.|libacl\.|libattr\.|libcrypto\.|libstdc\+\+\./ { print f " links " $1 }'
done </tmp/elf.list >/tmp/forbidden.list
k=0
while IFS= read -r line; do
	f=${line%% *}
	case $phase3 in
	*" ${f##*/} "*) echo "FAIL: $line"; k=$((k + 1)) ;;
	*) echo "NOTE: $line (earlier phase)" ;;
	esac
done </tmp/forbidden.list
echo "forbidden links in the programs of Phase 3: $k"
fails=$((fails + k))
n=$(ldd /usr/lib/libarchive.so.13 2>/dev/null | grep -c -E 'libcrypt\.|libacl\.|libattr\.|libcrypto\.|libstdc\+\+\.')
echo "/usr/lib/libarchive.so.13: forbidden links $n (Phase 2)"
for f in /opt/curve/bin/curio /opt/curve/bin/grep /opt/curve/bin/find /opt/curve/bin/xargs /opt/curve/bin/sort /opt/curve/bin/awk \
	/opt/curve/bin/join /opt/curve/bin/unexpand /opt/curve/bin/pathchk /opt/curve/bin/stdbuf /opt/curve/lib/libstdbuf.so; do
	printf '%s: ' "$f"; ldd "$f" | awk '{print $1}' | grep -v -E 'linux-vdso|ld-linux' | tr '\n' ' '; echo
done
rm -f /tmp/elf.list /tmp/forbidden.list

echo
echo "== text files that name a removed program by absolute path under /usr/libexec, /usr/lib/gawk or /usr/share/awk"
grep -rIl -E '/usr/libexec/(coreutils|awk|frcode)|/usr/lib/gawk|/usr/share/awk|libproc2' /usr/bin /usr/sbin /usr/libexec /etc 2>/dev/null | sort -u
echo "(end)"

echo
echo "== the shell still runs the build tools by absolute path"
tmp=$(mktemp -d)
cd "$tmp" || exit 2
printf '#!/usr/bin/env sh\necho env-ok\n' >s.sh
chmod 755 s.sh
[ "$(./s.sh)" = env-ok ] && ok "#!/usr/bin/env sh" || fail "#!/usr/bin/env sh"
for t in cat cp ln ls mkdir mv rm rmdir sed grep sort tr uname basename dirname install expr find xargs awk; do
	for d in /usr/bin /bin; do
		[ -x "$d/$t" ] || fail "$d/$t is not executable"
	done
done
cd / && rm -rf "$tmp"

echo
echo "== summary"
echo "failed checks: $fails"
exit "$fails"
