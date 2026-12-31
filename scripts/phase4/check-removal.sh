#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Show that nothing in the image still refers to bash and that the shell
# scripts of the image have an interpreter.  Run in a container of the removal
# image (see run-pass.sh), with /phase4 mounted (manifests, tests).  Every
# "FAIL" line is a failed check; the script ends with the number of them and
# exits with that status (0 = none).
# shellcheck disable=SC2015 # "ok ... || fail ..." after a test is intended
set -u

P=/phase4
fails=0
fail() { echo "FAIL: $*"; fails=$((fails + 1)); }
ok() { echo "ok: $*"; }
# lookup NAME: the first executable file of that name in PATH.
lookup() {
	_ifs=$IFS; IFS=:
	for _d in $PATH; do
		if [ -x "$_d/$1" ] && [ ! -d "$_d/$1" ]; then IFS=$_ifs; echo "$_d/$1"; return 0; fi
	done
	IFS=$_ifs
	echo -
	return 1
}

echo "== /bin/sh is oksh and bash is gone"
[ "$(readlink -f /bin/sh)" = /opt/curve/bin/oksh ] && ok "/bin/sh -> $(readlink -f /bin/sh)" || fail "/bin/sh resolves to $(readlink -f /bin/sh)"
for n in bash rbash bashbug; do
	p=$(lookup "$n") || p=
	[ -z "$p" ] && ok "$n is not in PATH" || fail "$n resolves to $p"
	for d in /usr/bin /usr/sbin /bin /sbin /opt/curve/bin /usr/local/bin; do
		if [ -e "$d/$n" ] || [ -L "$d/$n" ]; then fail "$d/$n exists"; fi
	done
done
echo "files and directories with bash in their name, outside the data of other packages:"
find / -xdev \( -path /proc -o -path /sys -o -path /dev -o -path /tmp -o -path /phase4 -o -path /phase3 -o -path /repo-scripts -o -path /out \) -prune -o \
	\( -name bash -o -name 'bash.*' -o -name 'bash-*' -o -name 'bash_*' -o -name 'bashbug*' -o -name 'rbash*' -o -name 'libbash*' -o -name '*.bash' \) \
	-print 2>/dev/null | sort >/tmp/bashnames
# Data that other packages install for bash or in other languages: the
# completion directories (util-linux and others), the vim syntax files, the
# Bashkir keyboard map, the example of getopt(1) in util-linux, and the build
# markers of the LFS pages (history: bash was built in Phase 0).
grep -v -E '^/(etc/bash_completion\.d|usr/share/bash-completion)(/|$)|^/usr/share/vim/vim[0-9]+/.*/bash\.vim$|^/usr/share/keymaps/.*/bashkir\.map\.gz$|^/usr/share/doc/util-linux-[0-9.]+/getopt-example\.bash$|^/var/lib/curve-build/chapter0[68]/[0-9]+-bash\.done$' \
	/tmp/bashnames >/tmp/bashnames.other
if [ -s /tmp/bashnames.other ]; then cat /tmp/bashnames.other; fail "files named bash remain"; else ok "no file or directory is named bash (data of other packages excepted: $(wc -l </tmp/bashnames | tr -d ' ') names, $(wc -l </tmp/bashnames.other | tr -d ' ') other)"; fi
rm -f /tmp/bashnames /tmp/bashnames.other

echo
echo "== the files of the bash package"
left=0
while IFS= read -r p; do
	case $p in "d "*) continue ;; /usr/share/info/dir) continue ;; esac
	if [ -e "$p" ] || [ -L "$p" ]; then echo "FAIL: $p"; left=$((left + 1)); fi
done <"$P/manifests/bash.files"
echo "files of bash.files left: $left"
fails=$((fails + left))
for d in /usr/lib/bash /usr/include/bash /usr/share/doc/bash-5.3; do
	[ ! -e "$d" ] && ok "$d is gone" || fail "$d exists"
done
[ ! -e /usr/share/info/bash.info ] && ok "bash.info is gone; the Info directory has no bash entry: $(grep -c -i 'bash' /usr/share/info/dir 2>/dev/null || :) lines" || fail "bash.info exists"
t=$(grep -c -i bash /usr/share/info/dir 2>/dev/null || :)
[ "${t:-0}" = 0 ] || fail "/usr/share/info/dir mentions bash"
echo "directories of bash.files that are still there (shared directories are expected):"
sed -n 's/^d //p' "$P/manifests/bash.files" | sort -u | while IFS= read -r d; do
	[ -d "$d" ] || continue
	case $d in
	/|/usr|/usr/bin|/usr/sbin|/usr/lib|/usr/libexec|/usr/include|/usr/share|/etc|/var|/var/cache|/var/lib|/opt|/bin|/sbin|/lib) continue ;;
	/usr/lib/pkgconfig|/usr/share/man|/usr/share/info|/usr/share/doc|/usr/share/locale|/usr/share/aclocal) continue ;;
	/usr/share/man/*|/usr/share/locale/*) continue ;;
	esac
	echo "$d ($(find "$d" | wc -l) entries)"
done
echo "(end)"
n=0
while IFS= read -r p; do
	case $p in ''|'#'*) continue ;; esac
	if [ -e "$p" ] || [ -L "$p" ]; then echo "FAIL: $p"; n=$((n + 1)); fi
done <"$P/manifests/bash-dependents.list"
echo "files of bash-dependents.list left: $n"
fails=$((fails + n))
# The e2scrub programs and their udev rule go together.
for f in /usr/sbin/e2scrub /usr/sbin/e2scrub_all /usr/lib/udev/rules.d/96-e2scrub.rules /usr/share/man/man8/e2scrub.8 /usr/share/man/man8/e2scrub_all.8; do
	[ ! -e "$f" ] && [ ! -L "$f" ] && ok "$f is gone" || fail "$f exists"
done
grep -q -x -F /usr/lib/udev/rules.d/96-e2scrub.rules "$P/manifests/bash-dependents.list" && ok "96-e2scrub.rules is in bash-dependents.list" || fail "96-e2scrub.rules is not in bash-dependents.list"
if grep -r -l -F e2scrub /usr/lib/udev /etc/udev 2>/dev/null | grep -q .; then
	grep -r -l -F e2scrub /usr/lib/udev /etc/udev
	fail "a udev file still names e2scrub"
else
	ok "no udev file names e2scrub"
fi
whatis bash 2>/dev/null | grep -q . && fail "the man page index lists bash" || ok "no man page of bash"

echo
echo "== the interpreter of every script exists"
python3 -I /phase4/tests/shebang-scan.py --allow "$P/manifests/shebang-allow.list" /
rc=$?
if [ "$rc" = 0 ]; then ok "every #! line names an interpreter that exists and is not bash"; else fail "$rc scripts with a missing interpreter or with bash"; fi

echo
echo "== the shell scripts of glibc"
for s in ldd tzselect sotruss xtrace; do
	[ "$(head -n 1 "/usr/bin/$s")" = '#!/bin/sh' ] && ok "/usr/bin/$s: #!/bin/sh" || fail "/usr/bin/$s: $(head -n 1 "/usr/bin/$s")"
	[ "$(stat -c %a "/usr/bin/$s")" = 755 ] && ok "/usr/bin/$s: mode 755" || fail "/usr/bin/$s: mode $(stat -c %a "/usr/bin/$s")"
done
[ "$(readlink -f /bin/ldd)" = /usr/bin/ldd ] && ok "/bin/ldd is /usr/bin/ldd" || fail "/bin/ldd"

echo
echo "== accounts and defaults"
[ "$(sed -n 's/^root:.*:\([^:]*\)$/\1/p' /etc/passwd)" = /bin/sh ] && ok "root's shell is /bin/sh" || fail "root's shell is $(sed -n 's/^root:.*:\([^:]*\)$/\1/p' /etc/passwd)"
[ "$(sed -n 's/^root:.*:\([^:]*\)$/\1/p' /etc/passwd-)" = /bin/sh ] && ok "root's shell in /etc/passwd- is /bin/sh" || fail "root's shell in /etc/passwd-"
[ "$(sed -n 's/^SHELL=//p' /etc/default/useradd)" = /bin/sh ] && ok "useradd default shell is /bin/sh" || fail "useradd default shell is $(sed -n 's/^SHELL=//p' /etc/default/useradd)"
if grep -r -I -l -F -e /bin/bash -e /usr/bin/bash /etc 2>/dev/null | grep -q .; then
	grep -r -I -l -F -e /bin/bash -e /usr/bin/bash /etc
	fail "/etc names /bin/bash"
else
	ok "no text file in /etc names /bin/bash"
fi
# Every login shell in /etc/passwd exists, or is a program that refuses a login.
while IFS=: read -r user _ _ _ _ _ sh; do
	[ -x "$sh" ] && ok "shell of $user: $sh" || fail "shell of $user ($sh) does not exist"
done </etc/passwd
[ -x /bin/sh ] && ok "/bin/sh is executable"

echo
echo "== text files that name bash (information; absolute paths fail)"
grep -r -I -l -w -E 'bash' /usr/bin /usr/sbin /usr/libexec /usr/lib/udev /usr/lib/python3.13/*.py /usr/share/libtool /usr/share/aclocal /usr/share/automake-1.18 /etc 2>/dev/null \
	| sort >/tmp/bashtext || :
echo "files: $(wc -l </tmp/bashtext | tr -d ' ')"
sed 's/^/    /' /tmp/bashtext | head -n 60
absn=0
while IFS= read -r f; do
	if grep -q -E '(/bin/bash|/usr/bin/bash)' "$f" 2>/dev/null; then
		if grep -q -x -F "$f" "$P/manifests/bash-text-allow.list"; then
			echo "    names /bin/bash (allowed, see bash-text-allow.list): $f"
		else
			echo "    names /bin/bash: $f"; absn=$((absn + 1))
		fi
	fi
done </tmp/bashtext
echo "files that name /bin/bash or /usr/bin/bash: $absn"
[ "$absn" = 0 ] || fail "$absn scripts or configuration files name /bin/bash"
rm -f /tmp/bashtext

echo
echo "== programs that contain the string /bin/bash (information)"
for f in /usr/bin/setarch /usr/bin/udevadm /usr/bin/capsh /usr/sbin/useradd /usr/sbin/usermod /usr/bin/su /usr/bin/login /usr/bin/script /usr/bin/scriptlive /usr/bin/nsenter /usr/bin/unshare; do
	[ -f "$f" ] || continue
	if grep -q -a -F '/bin/bash' "$f" 2>/dev/null; then echo "    $f"; fi
done
echo "(end)"

echo
echo "== libraries that bash used remain for their other users"
for f in /usr/lib/libreadline.so.8 /usr/lib/libhistory.so.8 /usr/lib/libncursesw.so.6; do
	[ -e "$f" ] && ok "$f is still installed" || fail "$f is missing"
done
for f in /usr/bin/bc /usr/bin/ftp /usr/bin/gdbmtool /usr/sbin/fdisk /usr/sbin/sfdisk; do
	[ -x "$f" ] || continue
	if ldd "$f" 2>&1 | grep -q 'not found'; then fail "$f: library missing"; else ok "$f resolves its libraries"; fi
done

echo
echo "== every ELF file of /usr and /opt resolves its libraries"
miss=0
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
done </tmp/elf.list
echo "ELF files: $nelf, with missing libraries: $miss"
fails=$((fails + miss))
rm -f /tmp/elf.list

echo
echo "== dangling symlinks (information)"
find / -xdev -xtype l 2>/dev/null | grep -v '^/proc' | sort
echo "(end)"

echo
echo "== summary"
echo "failed checks: $fails"
exit "$fails"
