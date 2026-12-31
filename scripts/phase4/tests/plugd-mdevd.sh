#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# End-to-end container test of installed /usr/bin/mdevd (-O 4 -D 3 -f
# /etc/mdev.conf) rebroadcasting kernel uevents to an installed plugd
# (/usr/lib/libudev.so.1) udev_monitor("udev") client in a user and network
# namespace (ADR 0017, ADR 0025).
set -eu

fails=0
ok() { echo "ok: $*"; }
fail() { echo "FAIL: $*"; fails=$((fails + 1)); }

W=$(mktemp -d /tmp/plugd-mdevd.XXXXXX)
trap 'rm -rf "$W"' EXIT

cat >"$W/mon.c" <<'EOF'
#include <libudev.h>
#include <poll.h>
#include <stdio.h>
#include <string.h>
#include <time.h>

int main(void)
{
	struct udev *u = udev_new();
	if (!u) return 1;
	struct udev_monitor *m = udev_monitor_new_from_netlink(u, "udev");
	if (!m) return 2;
	if (udev_monitor_enable_receiving(m) < 0) return 3;
	puts("READY");
	fflush(stdout);

	int got_add = 0, got_rem = 0;
	int fd = udev_monitor_get_fd(m);
	time_t deadline = time(NULL) + 8;
	while (time(NULL) < deadline && (!got_add || !got_rem)) {
		struct pollfd pfd = { .fd = fd, .events = POLLIN };
		if (poll(&pfd, 1, 500) <= 0)
			continue;
		struct udev_device *d = udev_monitor_receive_device(m);
		if (!d)
			continue;
		const char *act = udev_device_get_action(d);
		const char *sys = udev_device_get_sysname(d);
		if (act && sys) {
			printf("%s %s\n", act, sys);
			fflush(stdout);
			if (strcmp(sys, "dummy0") == 0) {
				if (strcmp(act, "add") == 0) got_add = 1;
				if (strcmp(act, "remove") == 0) got_rem = 1;
			}
		}
		udev_device_unref(d);
	}
	udev_monitor_unref(m);
	udev_unref(u);
	return (got_add && got_rem) ? 0 : 4;
}
EOF

# shellcheck disable=SC2046
if gcc -O2 -Wall $(pkg-config --cflags libudev) -o "$W/mon" "$W/mon.c" $(pkg-config --libs libudev); then
	ok "compiled plugd udev_monitor client via pkg-config libudev"
else
	fail "failed to compile plugd udev_monitor client"
	exit 1
fi

# shellcheck disable=SC2016
if unshare -U -r -n sh -c '
	set -eu
	W=$1
	ip link set lo up
	mdevd -v 2 -O 4 -D 3 -f /etc/mdev.conf 3>"$W/mdevd.ready" >"$W/mdevd.log" 2>&1 &
	mpid=$!
	i=0
	while [ ! -s "$W/mdevd.ready" ] && [ "$i" -lt 50 ]; do sleep 0.1; i=$((i + 1)); done
	[ -s "$W/mdevd.ready" ]
	"$W/mon" >"$W/mon.out" &
	cpid=$!
	i=0
	while ! grep -q "^READY$" "$W/mon.out" 2>/dev/null && [ "$i" -lt 50 ]; do sleep 0.1; i=$((i + 1)); done
	ip link add dummy0 type dummy
	sleep 0.4
	ip link del dummy0
	rc=0
	wait "$cpid" || rc=$?
	kill -TERM "$mpid" 2>/dev/null || :
	wait "$mpid" 2>/dev/null || :
	exit "$rc"
' sh "$W"; then
	ok "plugd received add dummy0 and remove dummy0 from mdevd -O 4"
else
	cat "$W/mon.out" "$W/mdevd.log" 2>/dev/null || :
	fail "plugd did not receive dummy0 events from mdevd -O 4"
fi

cat "$W/mon.out"
echo "failed checks: $fails"
exit "$fails"
