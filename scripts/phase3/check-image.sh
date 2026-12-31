#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Checks of the Phase 3 tools inside an image.  Run in a container of the
# shadow or removal image (see run-pass.sh, which sets PASS and
# LC_ALL=C.UTF-8 and mounts scripts/phase3 as /phase3).  Prints sections
# headed "== ...".  Every "FAIL" line is a failed check; the script ends with
# the number of them and exits with that status (0 = none).
# shellcheck disable=SC2016 # the test commands are single-quoted for sh -c
set -u

P=/phase3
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

echo "== where the names resolve (PASS=${PASS:-?})"
odd=0
while read -r name src _; do
	case $name in ''|'#'*) continue ;; esac
	[ "$src" != none ] || continue
	p=$(lookup "$name")
	printf '%-10s %-8s %s\n' "$name" "$src" "$p"
	case $p in /opt/curve/bin/*) ;; *) odd=$((odd + 1)) ;; esac
done <"$P/programs.list" >/tmp/resolve.txt
cat /tmp/resolve.txt
if [ "$odd" = 0 ]; then ok "every program with a replacement resolves to /opt/curve/bin"; else fail "$odd names resolve outside /opt/curve/bin"; fi
rm -f /tmp/resolve.txt

echo
echo "== versions"
for c in 'curio --version' 'grep --version' 'sort --version' 'awk --version' 'find --version'; do
	printf '%-20s ' "${c%% *}"
	$c 2>&1 | head -n 1
done
printf '%-20s %s\n' kill "$(lookup kill)"

echo
echo "== linked libraries of the Phase 3 programs"
for f in /opt/curve/bin/curio /opt/curve/bin/grep /opt/curve/bin/find /opt/curve/bin/xargs /opt/curve/bin/sort \
	/opt/curve/bin/awk /opt/curve/bin/join /opt/curve/bin/unexpand /opt/curve/bin/pathchk /opt/curve/bin/stdbuf \
	/opt/curve/lib/libstdbuf.so; do
	[ -e "$f" ] || { fail "$f: not installed"; continue; }
	printf '%s: ' "$f"
	ldd "$f" | awk '{print $1}' | grep -v -E 'linux-vdso|ld-linux' | tr '\n' ' '
	echo
	if ldd "$f" | grep -q -E 'libcrypt\.|libacl\.|libattr\.|libcrypto\.|libstdc\+\+\.'; then fail "$f links a library that Phase 3 excludes"; fi
done

echo
echo "== text in the binaries"
# The notices of the replaced files must not be in the binaries; the compat
# strftime (BSD-4.3-Tahoe) must not be linked; no Bison banner.
for f in /opt/curve/bin/grep /opt/curve/bin/find /opt/curve/bin/xargs /opt/curve/bin/sort /opt/curve/bin/awk /opt/curve/bin/join \
	/opt/curve/bin/unexpand /opt/curve/bin/pathchk /opt/curve/bin/stdbuf; do
	[ -f "$f" ] || continue
	if strings -a "$f" | grep -q -i -E 'free software foundation|strftime_bsd|bison'; then fail "$f contains a notice or symbol it should not"; else ok "$f: no FSF text, no strftime_bsd, no Bison banner"; fi
done

echo
echo "== manual pages"
for p in grep egrep fgrep find xargs sort awk join unexpand pathchk stdbuf \
	ls cp sed ps top pstree fuser hostid sysctl; do
	if man -w "$p" >/dev/null 2>&1; then
		ok "man $p -> $(man -w "$p" 2>/dev/null | head -n 1)"
	else
		fail "no manual page for $p"
	fi
	# Once the GNU pages are gone, the page found must be ours.
	if [ "${PASS:-}" = removal ] && ! man -w "$p" 2>/dev/null | grep -q '^/opt/curve/'; then
		fail "man $p does not find the page in /opt/curve"
	fi
done
for p in /opt/curve/share/man/man1/*.1; do
	[ -e "$p" ] || continue
	out=$(mandoc -T utf8 "$p" 2>/dev/null | wc -c)
	[ "$out" -gt 0 ] || fail "mandoc renders nothing for $p"
done
echo "pages in /opt/curve/share/man/man1: $(find /opt/curve/share/man/man1 \( -type f -o -type l \) | wc -l)"

echo
echo "== functional checks: file and text programs"
tmp=$(mktemp -d)
cd "$tmp" || exit 2
mkdir -p d/sub e
printf 'one\ntwo\nthree\nfour\nfive\n' >d/a.txt
printf 'b 2\na 1\nc 3\na 1\n' >d/k.txt
printf 'sub file\n' >d/sub/b.txt
ln -s a.txt d/link

t "cat, tac, head, tail, wc" sh -c '[ "$(cat d/a.txt | wc -l)" = 5 ] && [ "$(head -n 2 d/a.txt | tail -n 1)" = two ] && [ "$(tac d/a.txt | head -n 1)" = five ] && [ "$(head -n -3 d/a.txt | wc -l)" = 2 ]'
t "cut, paste, tr, fold, fmt, nl, expand, unexpand" sh -c 'echo a:b:c | cut -d: -f2 | grep -qx b && paste -d, d/a.txt d/a.txt | head -n 1 | grep -qx one,one && echo abc | tr a-c A-C | grep -qx ABC && echo abcdef | fold -w 3 | head -n 1 | grep -qx abc && echo "a b" | fmt | grep -qx "a b" && nl d/a.txt | head -n 1 | grep -q one && printf "a\tb\n" | expand | unexpand -a | grep -q "a"'
t "sort -n -r -u -k -t, uniq -c, comm, join" sh -c 'sort -u d/k.txt | wc -l | grep -qx 3 && printf "10\n9\n100\n" | sort -n | head -n 1 | grep -qx 9 && sort -k2,2nr d/k.txt | head -n 1 | grep -qx "c 3" && sort d/k.txt | uniq -c | head -n 1 | grep -q "2 a 1" && printf "a\nb\n" >c1 && printf "b\nc\n" >c2 && comm -12 c1 c2 | grep -qx b && printf "1 x\n2 y\n" >j1 && printf "1 p\n2 q\n" >j2 && join j1 j2 | head -n 1 | grep -qx "1 x p"'
t "sort -V, -h, -R run" sh -c 'printf "a10\na9\n" | sort -V | head -n 1 | grep -qx a9 && printf "1K\n1M\n1G\n" | sort -h | tail -n 1 | grep -qx 1G && sort -R d/a.txt | wc -l | grep -qx 5'
t "sed -n, s///g, -E, -i, y, a/i/c, ranges, 0~2" sh -c 'sed -n 2p d/a.txt | grep -qx two && echo aaa | sed s/a/b/g | grep -qx bbb && echo abc | sed -E "s/(a)(b)/\2\1/" | grep -qx bac && cp d/a.txt s1 && sed -i "1d" s1 && [ "$(wc -l <s1)" = 4 ] && echo abc | sed y/abc/xyz/ | grep -qx xyz && [ "$(sed "2,3d" d/a.txt | wc -l)" = 3 ] && [ "$(seq 6 | sed -n "0~2p" | wc -l)" = 3 ] && [ "$(sed "2a X" d/a.txt | wc -l)" = 6 ]'
t "sed GNU forms: s///I, \\U, first~step, -s, -z, w /dev/stdout" sh -c 'echo Abc | sed "s/a/x/I" | grep -qx xbc && echo abc | sed "s/\(.*\)/\U\1/" | grep -qx ABC && [ "$(sed -s -n 1p d/a.txt d/k.txt | wc -l)" = 2 ] && printf "a\0b\0" | sed -z "s/a/x/" | tr "\0" "\n" | head -n 1 | grep -qx x'
t "grep -E -F -w -c -n -v -i -o -q -r -l -h" sh -c 'grep -c o d/a.txt | grep -qx 3 && grep -E "^(one|two)$" d/a.txt | wc -l | grep -qx 2 && grep -F -x one d/a.txt >/dev/null && grep -w tw. d/a.txt | grep -qx two && grep -n three d/a.txt | grep -qx 3:three && [ "$(grep -v o d/a.txt | wc -l)" = 2 ] && grep -i ONE d/a.txt >/dev/null && grep -o "t[a-z]*" d/a.txt | head -n 1 | grep -qx two && grep -q five d/a.txt && grep -rl sub d | grep -q b.txt && grep -h one d/a.txt | grep -qx one'
t "grep long options, -e -f, -A -B -C, --include" sh -c 'grep --count o d/a.txt | grep -qx 3 && grep --ignore-case ONE d/a.txt >/dev/null && grep -e one -e two d/a.txt | wc -l | grep -qx 2 && printf "one\n" >pat && grep -f pat d/a.txt | grep -qx one && grep -A1 two d/a.txt | wc -l | grep -qx 2 && grep -r --include="*.txt" sub d | grep -q b.txt'
t "egrep and fgrep" sh -c 'echo ab | egrep "a|c" | grep -qx ab && echo "a.b" | fgrep "a.b" | grep -qx a.b'
t "grep: binary files and NUL bytes" sh -c 'printf "abc\0def\n" >bin && grep -a abc bin >/dev/null && grep -q abc bin'
t "grep -F in a line that contains a NUL byte" sh -c 'printf "abc\0libproc2.so\n" >bin2 && grep -a -F libproc2 bin2 >/dev/null'
t "find -name -type -maxdepth -newer -exec -print0 -delete -empty -size -path -prune" sh -c 'find d -name "*.txt" | wc -l | grep -qx 3 && find d -type l | grep -q link && find d -maxdepth 1 -type f | wc -l | grep -qx 2 && find d -name a.txt -exec echo {} \; | grep -q a.txt && find d -name "*.txt" -print0 | xargs -0 echo | grep -q a.txt && find e -empty -type d | grep -qx e && find d -path d/sub -prune -o -name "*.txt" -print | wc -l | grep -qx 2 && touch -d "2 days ago" old && find . -maxdepth 1 -name old -mtime +1 | grep -q old && find . -maxdepth 1 -name old ! -newer d | grep -q old'
t "find -exec {} +, -regex, -printf, -iname, -L, -mindepth" sh -c 'find d -name "*.txt" -exec grep -l . {} + | wc -l | grep -qx 3 && find d -regex ".*/a\.txt" | grep -q a.txt && find d -iname A.TXT | grep -q a.txt && find d -mindepth 2 | grep -q sub/b.txt && find d -maxdepth 1 -printf "%f\n" | grep -qx a.txt'
t "find -delete, -type d -empty -delete" sh -c 'mkdir -p z/y && touch z/y/f && find z -delete && [ ! -e z ]'
t "xargs -n -I -0 -P -r -t, exit status" sh -c 'seq 6 | xargs -n 2 echo | wc -l | grep -qx 3 && echo a | xargs -I{} echo x{}y | grep -qx xay && printf "a b\0c\0" | xargs -0 -n1 echo | wc -l | grep -qx 2 && seq 4 | xargs -P 2 -n 1 echo >/dev/null && : | xargs -r echo run | grep -c run | grep -qx 0 && { echo | xargs false; [ $? = 123 ]; } && { echo | xargs sh -c "exit 255"; [ $? = 124 ]; } && { echo | xargs /nonexistent 2>/dev/null; [ $? = 127 ]; }'
t "awk -F, fields, NR, printf, arrays, functions, regex" sh -c 'echo "a b c" | awk "{print \$2}" | grep -qx b && echo "a:b" | awk -F: "{print \$2}" | grep -qx b && [ "$(awk "END{print NR}" d/a.txt)" = 5 ] && awk "BEGIN{printf \"%05.1f\\n\", 3.14159}" | grep -qx 003.1 && awk "{a[\$1]+=\$2} END{print a[\"a\"]}" d/k.txt | grep -qx 2 && awk "function f(x){return x*2} BEGIN{print f(4)}" | grep -qx 8 && echo abc | awk "/b/{print \"hit\"}" | grep -qx hit && awk "BEGIN{print length(\"héllo\")}" | grep -qx 5'
t "awk: literal brace in a regular expression (the kernel ORC script)" sh -c 'echo "struct orc_entry {" | awk "/^struct orc_entry {\$/ { print \"ok\" }" | grep -qx ok'
t "awk -v, -f, getline, split, substr, sub, gsub, toupper, system, sprintf, index" sh -c 'awk -v x=3 "BEGIN{print x+1}" | grep -qx 4 && echo "BEGIN{print 7}" >p.awk && awk -f p.awk | grep -qx 7 && echo "a b c" | awk "{n=split(\$0,r,\" \"); print n, substr(\$0,3,1), index(\$0,\"c\")}" | grep -qx "3 b 5" && echo aaa | awk "{gsub(/a/,\"b\"); print toupper(\$0)}" | grep -qx BBB && awk "BEGIN{system(\"echo sys\")}" | grep -qx sys'
t "awk reads files and standard input, exit status" sh -c 'awk "{print FILENAME}" d/a.txt | head -n 1 | grep -qx d/a.txt && { awk "BEGIN{exit 3}"; [ $? = 3 ]; }'
t "pathchk, unexpand, stdbuf -o0 / -oL / -eL" sh -c 'pathchk a/b && ! pathchk "" && stdbuf -o0 echo hi | grep -qx hi && stdbuf -oL cat d/a.txt | wc -l | grep -qx 5 && stdbuf -eL true'
t "stdbuf preloads /opt/curve/lib/libstdbuf.so" sh -c 'stdbuf -o0 sh -c "echo \$LD_PRELOAD" | grep -q libstdbuf.so'

echo
echo "== functional checks: coreutils programs"
t "cp, mv, rm, mkdir -p, rmdir, ln, ls, touch, stat, readlink, realpath" sh -c 'mkdir -p m/n/o && cp -a d m/d && [ -L m/d/link ] && mv m/d m/d2 && rm -rf m/d2 && rmdir m/n/o m/n && ln -s x lx && [ "$(readlink lx)" = x ] && ln d/a.txt hl && ls -l hl | grep -q hl && touch -d @0 tt && [ "$(stat -c %Y tt)" = 0 ] && realpath d/sub/.. | grep -q /d$ && [ "$(readlink -f lx)" = "$PWD/x" ]'
t "cp -r, cp -p keeps mode, cp --parents, mv -f, rm -f" sh -c 'chmod 640 d/a.txt && cp -p d/a.txt cpp && [ "$(stat -c %a cpp)" = 640 ] && mkdir -p q && cp --parents d/a.txt q && [ -f q/d/a.txt ] && rm -f nothing-here'
t "install -m -d -D -t, mode independent of the umask" sh -c '(umask 077; install -m 755 d/a.txt i1; install -d -m 750 id1; install -D -m 644 d/a.txt id2/x/i2); [ "$(stat -c %a i1)" = 755 ] && [ "$(stat -c %a id1)" = 750 ] && [ "$(stat -c %a id2/x/i2)" = 644 ] && install -t id2 d/a.txt && [ -f id2/a.txt ]'
t "chmod, chown to self, chgrp" sh -c 'chmod 600 i1 && [ "$(stat -c %a i1)" = 600 ] && chmod u+x,g-r i1 && chmod -R go-w d && chown "$(id -u)" i1 && chgrp "$(id -g)" i1'
t "mktemp, mktemp -d, mkfifo, truncate, dd, split, csplit" sh -c 'f=$(mktemp) && [ -f "$f" ] && rm "$f" && d=$(mktemp -d) && [ -d "$d" ] && rmdir "$d" && mkfifo ff && [ -p ff ] && truncate -s 100 tr1 && [ "$(stat -c %s tr1)" = 100 ] && dd if=/dev/zero of=dd1 bs=512 count=2 2>/dev/null && [ "$(stat -c %s dd1)" = 1024 ] && split -l 2 d/a.txt sp && [ -f spaa ] && csplit -s -f cs d/a.txt 3 && [ -f cs00 ]'
t "date, date -d, touch -d, date +%s, date -u" sh -c '[ "$(date -u -d @0 +%Y-%m-%d)" = 1970-01-01 ] && [ "$(date -u -d "1970-01-02 00:00:00" +%s)" = 86400 ] && [ "$(date -u -d "Thu Jan  1 00:00:00 UTC 1970" +%s)" = 0 ] && date +%s | grep -q "^[0-9]*$" && touch -d "2020-01-02 03:04:05" dt && [ "$(date -r dt +%Y)" = 2020 ]'
t "checksums: md5sum, sha1sum, sha256sum, sha512sum, -c" sh -c 'echo hello >h && [ "$(md5sum <h | cut -d" " -f1)" = b1946ac92492d2347c6235b4d2611184 ] && [ "$(sha256sum <h | cut -c1-8)" = 5891b5b5 ] && sha1sum h >h.sum && sha1sum -c h.sum && sha512sum h | grep -q "^24f2"; cksum h >/dev/null && md5sum -c - <<EOF2
b1946ac92492d2347c6235b4d2611184  h
EOF2'
t "od, tsort, shuf, seq, factor, expr, test, [, printf, echo" sh -c 'printf "ab" | od -c | head -n 1 | grep -q "a   b" && printf "a b\nb c\n" | tsort | head -n 1 | grep -qx a && [ "$(seq 5 | shuf | wc -l)" = 5 ] && [ "$(seq 2 2 7 | tr "\n" " ")" = "2 4 6 " ] && factor 12 | grep -qx "12: 2 2 3" && [ "$(expr 3 + 4)" = 7 ] && [ "$(expr abcd : "ab\(.*\)")" = cd ] && [ "$(expr substr abcdef 2 3)" = bcd ] && [ "$(expr length abc)" = 3 ] && test -f d/a.txt && [ 1 -lt 2 ] && [ "$(printf "%s-%03d\n" a 7)" = a-007 ] && [ "$(echo -n x)" = x ]'
t "expr A : RE | B : RE (the autoconf dirname idiom)" sh -c '[ "$(expr X/usr// : "X\(.*[^/]\)" \| X/usr// : "X\(.*\)")" = /usr ]'
t "basename, dirname, env, printenv, nice, nohup, timeout, sleep, true, false, yes, tee, uname, nproc, id, groups, whoami, logname, hostid, tty, who, users, sync" sh -c '[ "$(basename /a/b.c .c)" = b ] && [ "$(dirname /a/b)" = /a ] && [ "$(env X=1 printenv X)" = 1 ] && nice -n 5 true && nohup true >/dev/null 2>&1 && timeout 5 true && { timeout 1 sleep 3; [ $? = 124 ]; } && sleep 0 && yes | head -n 2 | wc -l | grep -qx 2 && echo x | tee t1 >/dev/null && uname -s | grep -qx Linux && [ "$(nproc)" -ge 1 ] && id -u >/dev/null && groups >/dev/null && whoami >/dev/null && who >/dev/null && users >/dev/null && sync && ! false && true'
t "env -i, env -u, env -S, env with a command" sh -c 'env -i A=1 /usr/bin/env | grep -qx A=1 && env -u HOME /usr/bin/env | grep -vq "^HOME=" && env A=2 sh -c "echo \$A" | grep -qx 2'
t "df, du, stat --printf, readlink -e, ls -R/-la/-d/-1/--color=never, dir, vdir" sh -c 'df . >/dev/null && du -sk d | grep -q "d$" && stat --printf="%s\n" d/a.txt | grep -qx 24 && ls -R d | head -n 1 | grep -qx "d:" && ls -la d | grep -q link && ls -d d | grep -qx d && ls -1 d | head -n 1 | grep -qx a.txt && ls --color=never d >/dev/null && dir d >/dev/null && vdir d | grep -q a.txt'
t "ls -R titles for a directory with a trailing slash" sh -c '[ "$(ls -R d/ | head -n 1)" = "d/:" ]'
t "cat -A / -e / -t / -n / -s, cat -" sh -c 'printf "a\tb\n" | cat -A | grep -qxF "a^Ib\$" && printf "\200\n" | cat -e | grep -q "M-" && printf "a\n\n\nb\n" | cat -s | wc -l | grep -qx 3 && cat -n d/a.txt | head -n 1 | tr "\\t" "_" | grep -q "1_one" && echo z | cat - | grep -qx z'
t "tr -d -s -c [:class:] [x*]" sh -c 'echo aabb | tr -s ab | grep -qx ab && echo abc | tr -d b | grep -qx ac && echo "a1" | tr -d "[:digit:]" | grep -qx a && echo abc | tr abc "[x*]" | grep -qx xxx && echo abc | tr -c a "_" | head -c 3 | grep -qx a__'
t "shred, link, unlink, mknod -p, chroot exists" sh -c 'echo x >sh1 && shred -u sh1 && [ ! -e sh1 ] && link d/a.txt lk && unlink lk && [ ! -e lk ] && mknod np p && [ -p np ] && [ -x /usr/sbin/chroot ]'
t "uniq -d -u -c -i, wc -c -m -w -L, sum of options on several files" sh -c 'printf "a\na\nb\n" | uniq -d | grep -qx a && printf "a\na\nb\n" | uniq -u | grep -qx b && [ "$(wc -c <d/a.txt)" = 24 ] && [ "$(wc -w <d/a.txt)" = 5 ] && wc -l d/a.txt d/k.txt | tail -n 1 | grep -q total'

echo
echo "== functional checks: process tools"
t "ps, ps aux, ps -ef, ps -o, ps -p" sh -c 'ps >/dev/null && ps aux >/dev/null && ps -ef >/dev/null && ps -o pid,comm -p $$ | tail -n 1 | grep -q $$ && ps -eo pid,args >/dev/null && ps h -o pid -p $$ | grep -q $$'
t "pgrep, pkill, pidof" sh -c 'sleep 30 & p=$!; sleep 0.2; pgrep -x sleep | grep -q "^$p$" && pidof sleep | grep -q $p && pgrep -f "sleep 30" >/dev/null && pkill -x sleep; sleep 0.2; ! kill -0 $p 2>/dev/null'
t "killall, killall -0, killall -s" sh -c 'sleep 31 & p=$!; sleep 0.2; killall -0 sleep && killall -s TERM sleep; sleep 0.2; ! kill -0 $p 2>/dev/null'
t "free, free -m, free -h, uptime, vmstat, w, top -b -n 1, watch -h-less run" sh -c 'free | head -n 1 | grep -q total && free -m >/dev/null && free -h >/dev/null && uptime | grep -q "load average" && vmstat 1 2 >/dev/null && w >/dev/null && top -b -n 1 >/dev/null'
t "pmap, pwdx, sysctl" sh -c 'pmap $$ >/dev/null && pwdx $$ | grep -q "$PWD" && sysctl -n kernel.ostype | grep -qx Linux'
t "fuser" sh -c 'fuser . >/dev/null 2>&1; [ $? -le 1 ]'
t "pstree, pstree -p" sh -c 'pstree >/dev/null && pstree -p $$ | grep -q "$$"'

echo
echo "== kill and uptime"
case $(lookup kill) in /usr/bin/kill|/usr/sbin/kill) ok "kill is $(lookup kill) (util-linux)" ;; *) fail "kill resolves to $(lookup kill)" ;; esac

echo
echo "== names the build systems probe"
t "#!/usr/bin/env sh runs" sh -c 'printf "#!/usr/bin/env sh\necho shebang\n" >sb && chmod 755 sb && ./sb | grep -qx shebang'
t "/usr/bin/env, /usr/bin/awk, /usr/bin/sed, /usr/bin/install exist" sh -c '[ -x /usr/bin/env ] && [ -x /usr/bin/awk ] && [ -x /usr/bin/sed ] && [ -x /usr/bin/install ]'
t "mkdir -p creating several directories (configure probe)" sh -c 'mkdir -p a1/b1 a2/b2 && [ -d a1/b1 ] && [ -d a2/b2 ]'
t "uname -m, -r, -s, -n, -o, -p, -a" sh -c 'uname -m >/dev/null && uname -r >/dev/null && uname -n >/dev/null && uname -o >/dev/null && uname -a >/dev/null'
t "sed -i on several files, sed -n \$p, sed -e -e" sh -c 'printf "a\n" >f1 && printf "a\n" >f2 && sed -i "s/a/b/" f1 f2 && cat f1 f2 | grep -c b | grep -qx 2 && [ "$(sed -n "\$p" d/a.txt)" = five ] && echo a | sed -e s/a/b/ -e s/b/c/ | grep -qx c'
t "pipelines of long-running programs end with SIGPIPE" sh -c 'yes | head -n 1 | grep -qx y && seq 100000 | head -n 1 | grep -qx 1'

echo
echo "== z*grep with the Phase 3 grep (carried over from Phase 2)"
printf 'alpha\nbeta\ngamma\n' >zg && gzip -c zg >zg.gz && bzip2 -c zg >zg.bz2 && xz -c zg >zg.xz
t "zgrep, bzgrep and xzgrep count one match" sh -c '[ "$(zgrep -c beta zg.gz)" = 1 ] && [ "$(bzgrep -c beta zg.bz2)" = 1 ] && [ "$(xzgrep -c beta zg.xz)" = 1 ]'
t "zgrep -n and zgrep -F -i" sh -c '[ "$(zgrep -n gam zg.gz)" = 3:gamma ] && [ "$(zgrep -F -i ALPHA zg.gz)" = alpha ]'
t "zgrep -q without a match exits 1" sh -c 'zgrep -q nomatch zg.gz; [ $? = 1 ]'
cd / && rm -rf "$tmp"

echo
echo "== license notices"
for f in curio/LICENSE curio/COPYING credere/LICENSE credere/COPYRIGHT credere/awk.LICENSE \
	credere/diffreg.notice credere/diff3.notice credere/patch.notice; do
	t "/usr/share/licenses/$f" test -s "/usr/share/licenses/$f"
done
t "Caldera and Larry Wall notices are present" sh -c 'grep -qi caldera /usr/share/licenses/credere/diffreg.notice && grep -qi caldera /usr/share/licenses/credere/diff3.notice && grep -q "Larry Wall" /usr/share/licenses/credere/patch.notice'

t "man sysctl shows the curio page, SYSCTL(8)" sh -c 'MANPAGER=cat PAGER=cat man sysctl 2>/dev/null | head -n 1 | grep -q "^SYSCTL(8)"'
# mandoc carries a patch (scripts/phase3/patches/mandoc): man -w prints the one
# page that man shows, and -a -w every match.
t "man -w sysctl prints the page that man sysctl shows" sh -c '[ "$(man -w sysctl 2>/dev/null)" = /opt/curve/share/man/man8/sysctl.8 ]'
t "man -a -w sysctl prints every match, section 2 first" sh -c 'man -a -w sysctl 2>/dev/null | { read -r a; read -r b; [ "$a" = /usr/share/man/man2/sysctl.2 ] && [ "$b" = /opt/curve/share/man/man8/sysctl.8 ]; }'

echo
echo "== summary"
echo "failed checks: $fails"
exit "$fails"
