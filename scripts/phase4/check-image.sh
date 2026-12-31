#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Checks of oksh as /bin/sh inside an image.  Run in a container of the shadow
# or removal image (see run-pass.sh, which sets PASS and LC_ALL=C.UTF-8, mounts
# scripts/phase4 as /phase4, the scripts of the repository as /repo-scripts and
# a result directory as /out).  Prints sections headed "== ...".  Every "FAIL"
# line is a failed check; the script ends with the number of them and exits
# with that status (0 = none).
# shellcheck disable=SC2016 # the test commands are single-quoted for sh -c
set -u

fails=0
fail() { echo "FAIL: $*"; fails=$((fails + 1)); }
ok() { echo "ok: $*"; }
# t DESCRIPTION CMD...: the command must succeed.
t() {
	d=$1; shift
	if "$@" >/dev/null 2>&1; then ok "$d"; else fail "$d"; fi
}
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
echo "== oksh as /bin/sh (PASS=${PASS:-?})"
[ "$(readlink -f /bin/sh)" = /opt/curve/bin/oksh ] && ok "/bin/sh resolves to /opt/curve/bin/oksh" || fail "/bin/sh resolves to $(readlink -f /bin/sh)"
[ "$(readlink -f /usr/bin/sh)" = /opt/curve/bin/oksh ] && ok "/usr/bin/sh resolves to /opt/curve/bin/oksh" || fail "/usr/bin/sh resolves to $(readlink -f /usr/bin/sh)"
[ -L /usr/bin/sh ] && [ "$(readlink /usr/bin/sh)" = ../../opt/curve/bin/sh ] && ok "/usr/bin/sh -> ../../opt/curve/bin/sh" || fail "/usr/bin/sh is not the expected link"
[ -L /opt/curve/bin/sh ] && [ "$(readlink /opt/curve/bin/sh)" = oksh ] && ok "/opt/curve/bin/sh -> oksh" || fail "/opt/curve/bin/sh is not a link to oksh"
[ -f /opt/curve/bin/oksh ] && [ ! -L /opt/curve/bin/oksh ] && ok "/opt/curve/bin/oksh is a file" || fail "/opt/curve/bin/oksh is not a file"
case $(lookup sh) in /opt/curve/bin/sh) ok "sh in PATH is /opt/curve/bin/sh" ;; *) fail "sh in PATH is $(lookup sh)" ;; esac
# Started as "sh", oksh sets SH_VERSION (and not KSH_VERSION); OKSH_VERSION is always set.
case $(/bin/sh -c 'echo $SH_VERSION') in '@(#)PD KSH'*) ok "SH_VERSION is set: $(/bin/sh -c 'echo $SH_VERSION')" ;; *) fail "SH_VERSION is not set" ;; esac
[ "$(/bin/sh -c 'echo $OKSH_VERSION')" = 'oksh 7.9' ] && ok "OKSH_VERSION is oksh 7.9" || fail "OKSH_VERSION"
[ -z "$(/bin/sh -c 'echo $KSH_VERSION')" ] && ok "KSH_VERSION is not set when started as sh" || fail "KSH_VERSION is set under the name sh"
[ -z "$(/bin/sh -c 'echo $BASH_VERSION$ZSH_VERSION')" ] && ok "no BASH_VERSION, no ZSH_VERSION" || fail "BASH_VERSION or ZSH_VERSION is set"

printf 'oksh: %s bytes, sha256 %s\n' "$(wc -c </opt/curve/bin/oksh | tr -d ' ')" "$(sha256sum /opt/curve/bin/oksh | cut -d' ' -f1)"
echo "libraries: $(ldd /opt/curve/bin/oksh | awk '{print $1}' | grep -v -E 'linux-vdso|ld-linux' | tr '\n' ' ')"
if ldd /opt/curve/bin/oksh | grep -q -E 'libncurses|libtinfo|libreadline|libcurses'; then fail "oksh links curses or readline"; else ok "oksh links no curses and no readline"; fi
if strings -a /opt/curve/bin/oksh | grep -q -E '/bin/bash|bash'; then fail "oksh mentions bash"; else ok "oksh mentions no bash"; fi
if strings -a /opt/curve/bin/oksh | grep -q -i -E 'free software foundation|GNU General'; then fail "oksh contains GNU text"; else ok "oksh contains no GNU text"; fi
case ${PASS:-} in
shadow)
	[ -x /usr/bin/bash ] && [ ! -L /usr/bin/bash ] && ok "shadow: /usr/bin/bash is still installed" || fail "shadow: /usr/bin/bash is missing"
	case $(/usr/bin/bash -c 'echo $BASH_VERSION') in 5.3*) ok "shadow: bash runs ($(/usr/bin/bash -c 'echo $BASH_VERSION'))" ;; *) fail "shadow: bash does not run" ;; esac
	;;
removal)
	for f in /usr/bin/bash /bin/bash /opt/curve/bin/bash; do
		if [ -e "$f" ] || [ -L "$f" ]; then fail "removal: $f exists"; fi
	done
	[ ! -d /usr/lib/bash ] && ok "removal: no /usr/lib/bash" || fail "removal: /usr/lib/bash exists"
	;;
esac
t "no printf builtin: printf is the program of curio" sh -c '[ "$(command -v printf)" = /opt/curve/bin/printf ]'
t "man page of oksh and sh" sh -c 'man -w oksh | grep -q "^/opt/curve/share/man/man1/oksh.1" && man -w sh | grep -q "^/opt/curve/share/man/man1/sh.1"'
t "mandoc renders oksh(1) and sh(1)" sh -c '[ "$(mandoc -T utf8 /opt/curve/share/man/man1/oksh.1 | wc -c)" -gt 1000 ] && [ "$(mandoc -T utf8 /opt/curve/share/man/man1/sh.1 | wc -c)" -gt 1000 ]'
for f in LEGAL NOTICES; do t "/usr/share/licenses/oksh/$f" test -s "/usr/share/licenses/oksh/$f"; done
t "NOTICES has the ISC and the University of California texts" sh -c 'grep -q "Permission to use, copy, modify" /usr/share/licenses/oksh/NOTICES && grep -q "Regents of the University of California" /usr/share/licenses/oksh/NOTICES'
t "LEGAL says public domain" grep -q 'public domain' /usr/share/licenses/oksh/LEGAL

echo
echo "== the test and [ builtins against POSIX (patch 0002)"
sh /phase4/tests/test-builtin.sh >/tmp/tb.out 2>&1
rc=$?
grep -v '^ok:' /tmp/tb.out
if [ "$rc" = 0 ]; then ok "test and [ cases"; else fail "test and [ cases: $rc failed"; fi
rm -f /tmp/tb.out

echo
echo "== POSIX shell cases"
sh /phase4/tests/shell-posix.sh >/tmp/posix.out 2>&1
rc=$?
grep -v '^ok:' /tmp/posix.out
if [ "$rc" = 0 ]; then ok "POSIX shell cases"; else fail "POSIX shell cases: $rc failed"; fi
rm -f /tmp/posix.out

echo
echo "== real and effective ids (patch 0003) and unusual environment names (patch 0004)"
cat >/tmp/ids.py <<'PY'
import os, sys
mode = sys.argv[1]
os.setgroups([])
os.setegid(65534)
os.seteuid(65534)
# /proc/self/status: real, effective, saved ids.  Mode "id" runs the id
# program of curio (it keeps the effective ids: id -u is the effective id,
# id -ur the real one, as POSIX and GNU).
if mode in ("id", "idr"):
    os.execv("/opt/curve/bin/id", ["id", "-ur" if mode == "idr" else "-u"])
args = ["sh"] + (["-p"] if mode == "p" else []) + ["-c", "awk '/^Uid/ { print $3, $2 }' /proc/self/status"]
os.execv("/bin/sh", args)
PY
out=$(python3 -I /tmp/ids.py plain 2>&1)
[ "$out" = "0 0" ] && ok "euid nobody, uid root: sh -c runs as the real user (0 0)" || fail "sh without -p kept the effective ids: $out"
out=$(python3 -I /tmp/ids.py p 2>&1)
[ "$out" = "65534 0" ] && ok "sh -p keeps the effective ids (65534 0)" || fail "sh -p: $out"
out=$(python3 -I /tmp/ids.py id 2>&1)
[ "$out" = "65534" ] && ok "curio id -u with euid nobody, uid root prints the effective id (65534)" || fail "id -u: $out"
out=$(python3 -I /tmp/ids.py idr 2>&1)
[ "$out" = "0" ] && ok "curio id -ur prints the real id (0)" || fail "id -ur: $out"
rm -f /tmp/ids.py
[ "$(id -u)" = 0 ] && [ "$(/bin/sh -c 'id -u')" = 0 ] && ok "equal real and effective ids: unchanged" || fail "plain run"
out=$(env 'a-b=1' 'c.d=2' "$(printf '\304\200key')=wide" /bin/sh -c 'env' | grep -a -c -E '^(a-b=1|c\.d=2)$')
[ "$out" = 2 ] && ok "sh -c passes on the environment entries a-b and c.d" || fail "sh dropped an environment entry ($out of 2 kept)"
t "a #!/bin/sh script passes on the environment entry with a UTF-8 name" sh -c 'f=$(mktemp); printf "#!/bin/sh\nexec env\n" >$f; chmod 755 $f; env "$(printf "\304\200key")=wide" $f | grep -a -q wide; r=$?; rm -f $f; exit $r'
t "a variable set in the script still wins over an imported entry of the same name" sh -c 'env X=1 sh -c "X=2; env" | grep -x X=2'

echo
echo "== line editing on a terminal (patch 0001 builds without curses)"
python3 -I /phase4/tests/pty-edit.py
rc=$?
if [ "$rc" = 0 ]; then ok "line editing"; else fail "line editing: $rc failed"; fi

echo
echo "== programs that start /bin/sh run oksh"
want='oksh 7.9'
chk() { # description command...
	d=$1; shift
	out=$("$@" 2>&1)
	case $out in "$want"*) ok "$d" ;; *) fail "$d (got: $out)" ;; esac
}
chk "env -i /bin/sh" env -i /bin/sh -c 'echo $OKSH_VERSION'
chk "#!/bin/sh script" sh -c 'f=$(mktemp); printf "#!/bin/sh\necho \$OKSH_VERSION\n" >$f; chmod 755 $f; $f; rm -f $f'
chk "#!/usr/bin/env sh script" sh -c 'f=$(mktemp); printf "#!/usr/bin/env sh\necho \$OKSH_VERSION\n" >$f; chmod 755 $f; $f; rm -f $f'
chk "make recipe" sh -c 'printf "all:\n\t@echo \$\$OKSH_VERSION\n" | make -s -f -'
if make -V MAKE_VERSION >/dev/null 2>&1; then
	chk "make != shell" sh -c 'printf "x != echo \$\$OKSH_VERSION\nall:\n\t@echo \$(x)\n" | make -s -f -'
else
	chk "make \$(shell)" sh -c 'printf "x := \$(shell echo \$\$OKSH_VERSION)\nall:\n\t@echo \$(x)\n" | make -s -f -'
fi
chk "python os.system" python3 -I -c 'import os; os.system("echo $OKSH_VERSION")'
chk "python subprocess shell=True" python3 -I -c 'import subprocess; print(subprocess.check_output("echo $OKSH_VERSION", shell=True).decode().strip())'
chk "perl system" perl -e 'system("echo \$OKSH_VERSION")'
chk "perl backticks" perl -e 'print `echo \$OKSH_VERSION`'
chk "perl open pipe" perl -e 'open(my $p, "echo \$OKSH_VERSION |"); print <$p>'
chk "m4 syscmd" sh -c 'echo "syscmd(\`echo \$OKSH_VERSION'"'"')" | m4'
chk "awk system" awk 'BEGIN { system("echo $OKSH_VERSION") }'
chk "awk pipe" awk 'BEGIN { "echo $OKSH_VERSION" | getline x; print x }'
chk "find -exec sh -c" sh -c 'find / -maxdepth 0 -exec sh -c "echo \$OKSH_VERSION" \;'
chk "xargs sh -c" sh -c 'echo x | xargs sh -c "echo \$OKSH_VERSION"'

echo
echo "== shell scripts of the repository parse"
if [ -d /repo-scripts ]; then
	n=0 bad=0
	for f in $(find /repo-scripts -name '*.sh' -type f | sort) $(find /phase4 -name '*.sh' -type f | sort); do
		n=$((n + 1))
		if ! sh -n "$f" 2>/tmp/parse.err; then bad=$((bad + 1)); echo "FAIL: $f: $(head -n 1 /tmp/parse.err)"; fi
	done
	rm -f /tmp/parse.err
	echo "scripts parsed with sh -n: $n, failed: $bad"
	[ "$bad" = 0 ] && ok "every shell script of the repository parses" || fails=$((fails + bad))
	[ "$n" -ge 85 ] || fail "only $n scripts found (expected 85 or more)"
else
	echo "/repo-scripts is not mounted; skipped"
fi

echo
echo "== the shell scripts of glibc"
mkdir -p /out
case ${PASS:-} in
shadow)
	sh /phase4/tests/glibc-scripts.sh compare /out/glibc-scripts.txt
	rc=$?
	if [ "$rc" = 0 ]; then ok "ldd, tzselect, sotruss and xtrace give the same output under oksh and bash"; else fail "glibc scripts differ: $rc"; fi
	for s in ldd tzselect sotruss xtrace; do
		echo "$s: $(head -n 1 /usr/bin/$s)"
		[ "$(head -n 1 /usr/bin/$s)" = '#!/bin/bash' ] || fail "shadow: /usr/bin/$s was changed"
	done
	;;
removal)
	for s in ldd tzselect sotruss xtrace; do
		echo "$s: $(head -n 1 /usr/bin/$s)"
		[ "$(head -n 1 /usr/bin/$s)" = '#!/bin/sh' ] && ok "/usr/bin/$s starts with #!/bin/sh" || fail "/usr/bin/$s: $(head -n 1 /usr/bin/$s)"
		[ "$(stat -c %a /usr/bin/$s)" = 755 ] && ok "/usr/bin/$s has mode 755" || fail "/usr/bin/$s has mode $(stat -c %a /usr/bin/$s)"
	done
	sh /phase4/tests/glibc-scripts.sh direct /out/glibc-scripts.txt
	rc=$?
	if [ "$rc" = 0 ]; then ok "the output of ldd, tzselect, sotruss and xtrace has no line that starts with a dollar sign"; else fail "glibc scripts: $rc cases with a stray dollar sign"; fi
	t "ldd /usr/bin/ls lists libc" sh -c 'ldd /usr/bin/ls | grep -q libc.so.6'
	t "tzselect -c with an answer picks Europe/Paris" sh -c 'printf "1\n1\n" | tzselect -c +4852+00220 2>/dev/null | grep -qx Europe/Paris'
	t "sotruss shows calls of true" sh -c 'sotruss -- /usr/bin/true 2>&1 | grep -q "libc.so.6"'
	;;
esac

echo
echo "== libcurl (core package, ADR 0040)"
t "libcurl.so.4 is in the loader cache" sh -c 'ldconfig -p | grep -q "libcurl.so.4 "'
t "curl reports libcurl 8.23.0" sh -c 'curl --version | head -n 1 | grep -q "^curl 8.23.0"'
t "curl can read a local file over the file protocol" sh -c 'printf "ok\n" >cu.txt && curl -s file://$PWD/cu.txt | grep -qx ok'

echo
echo "== repoc (package builder, ADR 0029)"
t "repoc -V prints 0.1.0" sh -c 'repoc -V | grep -q "^repoc 0.1.0"'
t "repoc-lint, repoc-compare, repoc-add, repoc-remove, repoc-key, repoc-build run" sh -c 'for c in repoc-build repoc-lint repoc-compare repoc-add repoc-remove repoc-key; do $c -V >/dev/null || exit 1; done'
t "/usr/share/repoc/license-policy.conf exists" test -s /usr/share/repoc/license-policy.conf
t "license-policy.conf carries ca-certificates MPL-2.0 exception" grep -q '^exception.*ca-certificates.*MPL-2.0' /usr/share/repoc/license-policy.conf

echo
echo "== CA bundle (Mozilla root list, docs/license-policy.rst)"
t "/etc/ssl/cert.pem holds the 118 roots" sh -c 'test "$(grep -c "BEGIN CERTIFICATE" /etc/ssl/cert.pem)" = 118'

echo
echo "== init, device manager, logging and module stack (W13: ADR 0003, 0017, 0025, 0037, 0038)"
t "/usr/sbin/init -> runit-init" sh -c '[ "$(readlink /usr/sbin/init)" = runit-init ] && [ -x /usr/sbin/runit-init ]'
t "runit programs installed" sh -c 'for c in runit runit-init utmpset runsv runsvdir runsvchdir svlogd sv chpst; do command -v "$c" >/dev/null || exit 1; done'
t "mdevd and mdevd-coldplug installed" sh -c '[ -x /usr/bin/mdevd ] && [ -x /usr/bin/mdevd-coldplug ]'
t "plugd provides libudev.so.1 (libc.so.6 only)" sh -c '[ -f /usr/lib/libudev.so.1 ] && [ ! -L /usr/lib/libudev.so.1 ] && [ "$(readelf -d /usr/lib/libudev.so.1 | sed -n "s/.*(NEEDED).*\[\(.*\)\]/\1/p" | tr "\n" " " | sed "s/ *$//")" = "libc.so.6" ]'
t "findmnt and lsblk run against plugd" sh -c 'findmnt >/dev/null && lsblk >/dev/null'
t "runit-curve stage scripts and configs exist" sh -c 'for f in /etc/runit/1 /etc/runit/2 /etc/runit/3 /etc/runit/ctrlaltdel; do [ -x "$f" ] || exit 1; done; for f in /etc/mdev.conf /etc/syslog.conf /etc/issue; do [ -s "$f" ] || exit 1; done'
t "/var/service and /service links exist" sh -c '[ "$(readlink /var/service)" = /etc/runit/runsvdir/current ] && [ "$(readlink /service)" = /var/service ]'
t "curio init, syslog and module applets resolve in /opt/curve/bin" sh -c 'for a in getty killall5 syslogd klogd modprobe insmod rmmod lsmod modinfo; do [ "$(readlink -f "/opt/curve/bin/$a")" = /opt/curve/bin/curio ] || exit 1; done'
t "license notices installed for runit, mdevd, plugd and runit-curve" sh -c 'for p in runit mdevd plugd runit-curve; do [ -s "/usr/share/licenses/$p/COPYING" ] || exit 1; done'

echo "== summary"
echo "failed checks: $fails"
exit "$fails"
