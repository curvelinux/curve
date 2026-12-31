#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Host-side W13 verification suite on localhost/curve/base:phase4-shadow and
# localhost/curve/base:phase4:
#   1. check-image.sh on phase4-shadow and phase4
#   2. check-removal.sh and check-init-removal.sh on phase4
#   3. tests/runit-curve.sh and tests/plugd-mdevd.sh on phase4
#   4. Live PID-1 runit-init boot, service supervision (sv status syslogd via
#      /service), live /dev/log -> /var/log/{syslog,auth.log} routing, and
#      clean stage-3 shutdown via /usr/sbin/shutdown -h now and SIGINT
#      (ctrlaltdel).
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
# shellcheck source=../config.sh source-path=SCRIPTDIR
. "$repo/scripts/config.sh"

out=${1:?usage: run-w13-checks.sh OUTDIR}
mkdir -p "$out/shadow-img" "$out/removal-img"
out=$(cd "$out" && pwd)

echo "== 1. check-image.sh (shadow)"
curve_podman run --rm --name curve-w13-chk-shadow --network=none \
	-v "$here:/phase4:ro,Z" -v "$repo/scripts:/repo-scripts:ro,Z" -v curve-sources:/src-lfs:ro \
	-v "$out/shadow-img:/out:rw,Z" -e PASS=shadow -e "JOBS=$JOBS" -e LC_ALL=C.UTF-8 \
	localhost/curve/base:phase4-shadow nice -n "$CURVE_NICE" sh /phase4/check-image.sh \
	>"$out/check-image-shadow.log" 2>&1
tail -n 3 "$out/check-image-shadow.log"

echo "== 2. check-image.sh (removal)"
curve_podman run --rm --name curve-w13-chk-removal --network=none \
	-v "$here:/phase4:ro,Z" -v "$repo/scripts:/repo-scripts:ro,Z" -v curve-sources:/src-lfs:ro \
	-v "$out/removal-img:/out:rw,Z" -e PASS=removal -e "JOBS=$JOBS" -e LC_ALL=C.UTF-8 \
	localhost/curve/base:phase4 nice -n "$CURVE_NICE" sh /phase4/check-image.sh \
	>"$out/check-image-removal.log" 2>&1
tail -n 3 "$out/check-image-removal.log"

echo "== 3. check-removal.sh (bash removal)"
curve_podman run --rm --name curve-w13-chk-bashrem --network=none \
	-v "$here:/phase4:ro,Z" -e LC_ALL=C.UTF-8 \
	localhost/curve/base:phase4 nice -n "$CURVE_NICE" sh /phase4/check-removal.sh \
	>"$out/check-removal.log" 2>&1
tail -n 3 "$out/check-removal.log"

echo "== 4. check-init-removal.sh (init/udev/syslog/kmod removal)"
curve_podman run --rm --name curve-w13-chk-initrem --network=none \
	-v "$here:/phase4:ro,Z" -e LC_ALL=C.UTF-8 \
	localhost/curve/base:phase4 nice -n "$CURVE_NICE" sh /phase4/check-init-removal.sh \
	>"$out/check-init-removal.log" 2>&1
tail -n 3 "$out/check-init-removal.log"

echo "== 5. tests/runit-curve.sh and tests/plugd-mdevd.sh"
curve_podman run --rm --name curve-w13-chk-rcurve --network=none \
	-v "$here:/phase4:ro,Z" -e LC_ALL=C.UTF-8 \
	localhost/curve/base:phase4 nice -n "$CURVE_NICE" sh /phase4/tests/runit-curve.sh \
	>"$out/runit-curve.log" 2>&1
tail -n 2 "$out/runit-curve.log"

curve_podman run --rm --name curve-w13-chk-plugd --network=none \
	-v "$here:/phase4:ro,Z" -e LC_ALL=C.UTF-8 \
	localhost/curve/base:phase4 nice -n "$CURVE_NICE" sh /phase4/tests/plugd-mdevd.sh \
	>"$out/plugd-mdevd.log" 2>&1
tail -n 3 "$out/plugd-mdevd.log"

echo "== 6. live PID-1 runit-init container boot, syslogd routing, and shutdown"
podman rm -f curve-w13-pid1 >/dev/null 2>&1 || :
cleanup_pid1() {
	podman rm -f curve-w13-pid1 curve-w13-pid1-cad >/dev/null 2>&1 || :
}
trap cleanup_pid1 EXIT

curve_podman run -d --name curve-w13-pid1 --network=none --cap-add=SYS_BOOT \
	localhost/curve/base:phase4 /usr/sbin/init >/dev/null

i=0
until podman exec curve-w13-pid1 sv status syslogd 2>/dev/null | grep -q '^run: syslogd:' || [ "$i" -ge 50 ]; do
	sleep 0.2
	i=$((i + 1))
done
podman exec curve-w13-pid1 sh -c '
	set -eu
	sv status syslogd | grep -q "^run: syslogd:"
	python3 -c '\''
import socket
s = socket.socket(socket.AF_UNIX, socket.SOCK_DGRAM)
s.sendto(b"<14>w13-live-user-msg", "/dev/log")
s.sendto(b"<38>w13-live-auth-msg", "/dev/log")
s.close()
'\''
	sleep 0.4
	grep -q "w13-live-user-msg" /var/log/syslog
	grep -q "w13-live-user-msg" /var/log/user.log
	! grep -q "w13-live-auth-msg" /var/log/syslog
	grep -q "w13-live-auth-msg" /var/log/auth.log
	echo "ok: PID-1 runit supervised syslogd routed user and auth messages cleanly"
' | tee "$out/pid1-live.log"

podman exec curve-w13-pid1 /usr/sbin/shutdown -h now >>"$out/pid1-live.log" 2>&1 || :
timeout 20 podman wait curve-w13-pid1 >>"$out/pid1-live.log"
podman logs curve-w13-pid1 >>"$out/pid1-live.log" 2>&1 || :
grep -q 'runit\[3\]: shutting down' "$out/pid1-live.log"
podman rm -f curve-w13-pid1 >/dev/null

echo "== 7. live PID-1 ctrlaltdel (SIGINT) reboot path"
curve_podman run -d --name curve-w13-pid1-cad --network=none --cap-add=SYS_BOOT \
	localhost/curve/base:phase4 /usr/sbin/init >/dev/null
i=0
until podman exec curve-w13-pid1-cad sv status syslogd 2>/dev/null | grep -q '^run: syslogd:' || [ "$i" -ge 50 ]; do
	sleep 0.2
	i=$((i + 1))
done
podman kill --signal=INT curve-w13-pid1-cad >/dev/null
timeout 20 podman wait curve-w13-pid1-cad >"$out/pid1-cad.log"
podman logs curve-w13-pid1-cad >>"$out/pid1-cad.log" 2>&1 || :
grep -q 'runit\[3\]: shutting down' "$out/pid1-cad.log"
podman rm -f curve-w13-pid1-cad >/dev/null

echo "ALL W13 IMAGE, REMOVAL, NETLINK AND PID-1 CHECKS PASSED"
