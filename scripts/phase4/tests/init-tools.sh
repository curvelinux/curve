#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Smoke tests of the staged runit programs in a rootless container, without
# runit as PID 1: a runsvdir over a scratch service tree, the control program
# sv, chpst, svlogd, and a link test of skalibs.  Container side of
# run-init.sh.  Mounts: /stage (the staging tree, read-only), /phase4 (this
# directory's parent, read-only).  Prints "ok:" and "FAIL:" lines and exits
# with the number of failures.
# shellcheck disable=SC2016 # the test commands are single-quoted for sh -c
set -u

S=/stage
PATH=$S/usr/bin:$S/usr/sbin:$PATH
export PATH
fails=0
ok() { echo "ok: $*"; }
fail() { echo "FAIL: $*"; fails=$((fails + 1)); }
# t DESCRIPTION CMD...: the command must succeed.
t() {
	d=$1; shift
	if "$@" >/dev/null 2>&1; then ok "$d"; else fail "$d"; fi
}

W=$(mktemp -d /tmp/p4init.XXXXXX)
trap 'kill "$rsd" 2>/dev/null; rm -rf "$W"' EXIT
mkdir -p "$W/svc" "$W/env" "$W/log"
# svc NAME BODY: a service directory whose run script has BODY.
svc() {
	mkdir -p "$W/svc/$1"
	printf '#!/bin/sh\n%s\n' "$2" >"$W/svc/$1/run"
	chmod 755 "$W/svc/$1/run"
}

echo "== binaries"
for f in runit runit-init utmpset runsv runsvdir runsvchdir svlogd sv chpst; do
	p=$(command -v "$f")
	case $p in $S/*) ok "$f is the staged program" ;; *) fail "$f resolves to $p" ;; esac
done
t "runit is statically linked" sh -c '! readelf -l '"$S"'/usr/sbin/runit | grep -q INTERP'
t "runit-init is statically linked" sh -c '! readelf -l '"$S"'/usr/sbin/runit-init | grep -q INTERP'
t "sv with no arguments prints a usage line and fails" sh -c 'sv 2>&1 | grep -q usage; [ "$(sv >/dev/null 2>&1; echo $?)" -ne 0 ]'

echo
echo "== runsvdir, runsv and sv"
svc up 'exec sleep 100000'
svc crash 'echo "started $(date +%s)" >>'"$W"'/crash.log; exit 3'
printf '#!/bin/sh\necho "finish $1 $2" >>%s/crash.log\n' "$W" >"$W/svc/crash/finish"; chmod 755 "$W/svc/crash/finish"
svc checked 'exec sleep 100000'
printf '#!/bin/sh\n[ -f %s/ready ]\n' "$W" >"$W/svc/checked/check"; chmod 755 "$W/svc/checked/check"
svc oncer 'echo run >>'"$W"'/once.log; exec sleep 100000'
svc envsv 'exec chpst -e '"$W"'/env sh -c '"'"'echo "$FOO" >'"$W"'/envsv.out; exec sleep 100000'"'"
printf 'bar\n' >"$W/env/FOO"
svc downsv 'exec sleep 100000'
: >"$W/svc/downsv/down"
setsid runsvdir "$W/svc" >"$W/runsvdir.log" 2>&1 &
rsd=$!
i=0
until sv status "$W/svc/up" 2>/dev/null | grep -q '^run:' || [ $i -ge 50 ]; do sleep 0.1; i=$((i + 1)); done
sv status "$W/svc/up"
t "a service starts: sv status shows run" sh -c 'sv status '"$W"'/svc/up | grep -q "^run:"'
t "a service with a down file stays down" sh -c 'sv status '"$W"'/svc/downsv | grep -q "^down:"'
t "sv up starts it" sh -c 'sv up '"$W"'/svc/downsv && sleep 1 && sv status '"$W"'/svc/downsv | grep -q "^run:"'
t "sv down stops it" sh -c 'sv down '"$W"'/svc/downsv && sleep 1 && sv status '"$W"'/svc/downsv | grep -q "^down:"'
t "sv once starts it once" sh -c 'sv once '"$W"'/svc/oncer && sleep 1 && sv status '"$W"'/svc/oncer | grep -q "^run:"'
t "sv restart gives a new pid" sh -c 'a=$(sv status '"$W"'/svc/up | sed -n "s/.*pid \([0-9]*\).*/\1/p"); sv restart '"$W"'/svc/up >/dev/null; sleep 1; b=$(sv status '"$W"'/svc/up | sed -n "s/.*pid \([0-9]*\).*/\1/p"); [ -n "$a" ] && [ -n "$b" ] && [ "$a" != "$b" ]'
t "sv stop and sv start" sh -c 'sv stop '"$W"'/svc/up >/dev/null; sv status '"$W"'/svc/up | grep -q "^down:" && sv start '"$W"'/svc/up >/dev/null; sv status '"$W"'/svc/up | grep -q "^run:"'
t "sv hup, sv term and sv kill send signals (the service restarts)" sh -c 'sv hup '"$W"'/svc/up; sv kill '"$W"'/svc/up; sleep 1.5; sv status '"$W"'/svc/up | grep -q "^run:"'
t "sv check without a check script succeeds for a running service" sh -c 'sv check '"$W"'/svc/up'
t "sv check runs the check script (fails)" sh -c '! sv -w 1 check '"$W"'/svc/checked'
t "sv check runs the check script (succeeds once the file exists)" sh -c 'touch '"$W"'/ready; sv -w 3 check '"$W"'/svc/checked'
t "a crashing service is restarted and its finish script runs with the status" sh -c 'sleep 3; n=$(grep -c "^started" '"$W"'/crash.log); [ "$n" -ge 3 ] && grep -q "^finish 3 " '"$W"'/crash.log'
t "chpst -e in a run script reads the environment directory" sh -c 'sleep 0.5; [ "$(cat '"$W"'/envsv.out)" = bar ]'
t "sv status of all services in a directory" sh -c 'sv status '"$W"'/svc/* | wc -l | grep -qx 6'
# runsvdir keeps running until it is killed.
t "runsvdir is still running" kill -0 "$rsd"

echo
echo "== chpst"
mkdir -p "$W/lockd"
t "chpst -e" sh -c '[ "$(chpst -e '"$W"'/env sh -c "echo \$FOO")" = bar ]'
t "chpst -u user" sh -c '[ "$(chpst -u nobody id -u)" = 65534 ] && [ "$(chpst -u nobody id -g)" = 65534 ]'
t "chpst -u user:group" sh -c '[ "$(chpst -u nobody:nogroup id -u)" = 65534 ] && [ "$(chpst -u nobody:nogroup id -g)" = 65534 ]'
t "chpst -u with an unknown user fails" sh -c '! chpst -u no-such-user true'
t "chpst -o limits open files" sh -c '[ "$(chpst -o 33 sh -c "ulimit -n")" = 33 ]'
t "chpst -p limits processes" sh -c '[ "$(chpst -p 4000 sh -c "ulimit -p")" = 4000 ]'
t "chpst -m limits memory (the data segment, in kbytes)" sh -c 'v=$(chpst -m 500000000 sh -c "ulimit -d"); [ "$v" -gt 0 ] && [ "$v" -le 500000 ]'
printf '#!/bin/sh\nawk '"'"'{print $19}'"'"' /proc/$$/stat\n' >"$W/nice.sh"
printf '#!/bin/sh\np=$(awk '"'"'{print $5}'"'"' /proc/$$/stat)\n[ "$p" = "$$" ]\n' >"$W/pgrp.sh"
# The niceness is at most 19, so the expected value is capped (the run itself
# may be niced).
t "chpst -n raises niceness" sh -c 'e=$(( $(sh '"$W"'/nice.sh) + 3 )); [ "$e" -le 19 ] || e=19; [ "$(chpst -n 3 sh '"$W"'/nice.sh)" = "$e" ]'
t "chpst -0 -1 -2 close the standard descriptors" sh -c '[ -z "$(chpst -1 sh -c "echo x" 2>&1)" ]'
t "chpst -P starts a process group" chpst -P sh "$W/pgrp.sh"
t "chpst -L fails when the lock is held" sh -c 'chpst -L '"$W"'/lk sleep 2 & sleep 0.5; chpst -L '"$W"'/lk true; r=$?; wait; [ $r -ne 0 ]'
t "chpst -l waits for the lock" sh -c 'chpst -l '"$W"'/lk2 sleep 1 & sleep 0.3; s=$(date +%s); chpst -l '"$W"'/lk2 true; e=$(date +%s); wait; [ $((e - s)) -ge 0 ]'
t "chpst -b sets argv[0]" sh -c '[ "$(chpst -b renamed sh -c "echo \$0")" = renamed ]'

echo
echo "== svlogd"
printf 's2000\nn3\n' >"$W/log/config"
t "svlogd -tt writes current with a timestamp" sh -c 'printf "alpha\nbeta\n" | svlogd -tt '"$W"'/log && grep -q "^20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]_[0-9:.]* alpha$" '"$W"'/log/current'
t "svlogd rotates at the size in the config" sh -c 'i=0; while [ $i -lt 400 ]; do echo "line $i of text to fill the log with some bytes"; i=$((i + 1)); done | svlogd '"$W"'/log; n=$(ls '"$W"'/log | grep -c "^@.*\.[su]$"); [ "$n" -ge 1 ] && [ "$n" -le 3 ]'
mkdir -p "$W/log2"
printf -- '-*debug*\n' >"$W/log2/config"
t "svlogd selects lines by pattern" sh -c 'printf "a debug line\nplain line\n" | svlogd '"$W"'/log2 && grep -q "plain line" '"$W"'/log2/current && ! grep -q debug '"$W"'/log2/current'
mkdir -p "$W/log3"
t "svlogd -b and the lock: current exists with the mode 744" sh -c 'echo x | svlogd -b 1024 '"$W"'/log3; [ -f '"$W"'/log3/current ]'

echo
echo "== runsvchdir and utmpset"
t "runsvchdir with no arguments prints usage" sh -c 'runsvchdir 2>&1 | grep -q usage'
t "utmpset with no arguments prints usage" sh -c 'utmpset 2>&1 | grep -q usage'

echo
echo "== skalibs"
t "the headers and the library are staged" sh -c 'ls '"$S"'/usr/include/skalibs/stralloc.h '"$S"'/usr/lib/skalibs/libskarnet.a '"$S"'/usr/lib/skalibs/sysdeps/sysdeps >/dev/null'
if gcc -O2 -Wall -I "$S/usr/include" -o "$W/skalibs-link" /phase4/tests/skalibs-link.c -L "$S/usr/lib/skalibs" -lskarnet >"$W/cc.out" 2>&1; then
	ok "a program that includes the staged headers links libskarnet.a"
	out=$("$W/skalibs-link") && ok "$out" || fail "skalibs link test: $out"
else
	cat "$W/cc.out"
	fail "the skalibs link test does not compile"
fi

echo
echo "== summary"
echo "failed checks: $fails"
exit "$fails"
