#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Smoke test of the staged mdevd in a rootless container: in a new user and
# network namespace, mdevd listens for kernel events and, with -O 4, writes them
# to netlink group 4 (what libudev-zero clients read).  A dummy network
# interface is added and removed; both events must arrive on group 1 (kernel)
# and on group 4 (mdevd).  Coldplug, device nodes and hotplug of real hardware
# cannot be tested without a VM (sysfs is read-only and mknod is refused).
# Container side of run-init.sh.  Mounts: /stage (read-only), /phase4 (read-only).
# Prints "ok:" and "FAIL:" lines and exits with the number of failures.
# shellcheck disable=SC2016 # the commands run in a nested shell
set -u

S=/stage
PATH=$S/usr/bin:$S/usr/sbin:$PATH
export PATH
fails=0
ok() { echo "ok: $*"; }
fail() { echo "FAIL: $*"; fails=$((fails + 1)); }

W=$(mktemp -d /tmp/p4mdevd.XXXXXX)
trap 'rm -rf "$W"' EXIT
gcc -O2 -Wall -o "$W/ueventmon" /phase4/tests/ueventmon.c || { fail "ueventmon does not compile"; exit 1; }
printf 'net/.*  root:root 660\n' >"$W/mdev.conf"

echo "== mdevd"
[ "$(command -v mdevd)" = "$S/usr/bin/mdevd" ] && ok "mdevd is the staged program" || fail "mdevd resolves to $(command -v mdevd)"
out=$(mdevd -h 2>&1 || :)
case $out in *usage*mdevd*) ok "mdevd -h prints a usage line" ;; *) fail "mdevd -h: $out" ;; esac

# The nested shell: new user namespace (root there), new network namespace.
# shellcheck disable=SC2016
unshare -U -r -n sh -c '
	W=$1
	ip link set lo up
	mdevd -v 2 -O 4 -D 3 -f "$W/mdev.conf" 3>"$W/ready" >"$W/mdevd.log" 2>&1 &
	mpid=$!
	i=0
	while [ ! -s "$W/ready" ] && [ $i -lt 50 ]; do sleep 0.1; i=$((i + 1)); done
	"$W/ueventmon" 4 5 >"$W/mon4" &
	"$W/ueventmon" 1 5 >"$W/mon1" &
	i=0
	while [ "$(grep -c ready "$W/mon4" "$W/mon1" | grep -c ":1")" -lt 2 ] && [ $i -lt 50 ]; do sleep 0.1; i=$((i + 1)); done
	ip link add dummy0 type dummy
	sleep 0.5
	ip link set dummy0 up
	sleep 0.5
	ip link del dummy0
	sleep 3
	kill $mpid 2>/dev/null
	wait
' sh "$W" 2>"$W/ns.err"
rc=$?
[ "$rc" = 0 ] && ok "the nested namespaces started" || { cat "$W/ns.err"; fail "unshare -U -r -n failed ($rc)"; }

[ -s "$W/ready" ] && ok "mdevd -D 3 wrote the readiness notification ($(wc -c <"$W/ready" | tr -d ' ') byte)" || fail "mdevd -D 3 wrote nothing"
for g in 1 4; do
	for ev in 'add /devices/virtual/net/dummy0$' 'remove /devices/virtual/net/dummy0$'; do
		if grep -q -E "^$ev" "$W/mon$g"; then ok "group $g: ${ev%\$}"; else fail "group $g: no event ${ev%\$}"; fi
	done
done
echo "-- group 4:"
cat "$W/mon4"
echo "-- mdevd log:"
cat "$W/mdevd.log"

echo
echo "== mdevd-coldplug (cannot work here: sysfs is read-only in a rootless container)"
out=$(timeout 10 mdevd-coldplug 2>&1)
rc=$?
echo "mdevd-coldplug: status $rc: $(echo "$out" | head -n 2)"
# Not a check: coldplug writes "add" to the uevent files under /sys, which are read-only here.

echo
echo "== summary"
echo "failed checks: $fails"
exit "$fails"
