#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Build runit, skalibs and mdevd from the pinned archives into a staging tree
# and test them in rootless Podman.  Nothing is installed in an image and none
# of this is wired as PID 1 of anything but a test container: the init work
# of Phase 4 (W13) comes later.
#
#   run-init.sh OUTDIR DLDIR [IMAGE]
#
# DLDIR holds the three archives of sources.list.  IMAGE defaults to
# localhost/curve/base:phase4.  Results go to OUTDIR/init/:
#
#   stage/            the staging tree (see build-init.sh for the layout)
#   stage.sha256      the digest of every staged file
#   build.log         build-init.sh (twice: the two builds must be identical)
#   runit-check.log   the upstream test of runit ("make check")
#   tools.log         tests/init-tools.sh: runsvdir, sv, chpst, svlogd, skalibs
#   mdevd.log         tests/mdevd-netlink.sh: mdevd -O 4 in a network namespace
#   pid1.log          runit-init as PID 1 of a container (stage 1, 2 and 3)
#   status.txt        exit status of each step
#
# Containers are named curve-p4-init-*; each is removed by name when done.
# Resource limits come from scripts/config.sh.  Exit status: the number of
# failed steps.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
# shellcheck source=../config.sh source-path=SCRIPTDIR
. "$repo/scripts/config.sh"

[ $# -ge 2 ] || { echo "usage: run-init.sh OUTDIR DLDIR [IMAGE]" >&2; exit 2; }
out=$1/init
dl=$2
image=${3:-localhost/curve/base:phase4}
mkdir -p "$out"
out=$(cd "$out" && pwd)
dl=$(cd "$dl" && pwd)
: >"$out/status.txt"
failed=0
rm -rf "$out/stage"

step() { # NAME EXIT
	printf '%s exit %s\n' "$1" "$2" >>"$out/status.txt"
	[ "$2" = 0 ] || failed=$((failed + 1))
}

# 1. Build, twice, in two directories.
rc=0
curve_podman run --rm --name curve-p4-init-build --network=none \
	-v "$here:/phase4:ro,Z" -v "$dl:/src:ro,Z" -v "$out:/out:rw,Z" -e "JOBS=$JOBS" \
	"$image" nice -n "$CURVE_NICE" sh /phase4/build-init.sh >"$out/build.log" 2>&1 || rc=$?
step build "$rc"
[ "$rc" = 0 ] || exit "$failed"

# 2. Programs of runit, svlogd, chpst and the skalibs link test.
rc=0
curve_podman run --rm --name curve-p4-init-tools --network=none \
	-v "$here:/phase4:ro,Z" -v "$out/stage:/stage:ro,Z" \
	"$image" sh /phase4/tests/init-tools.sh >"$out/tools.log" 2>&1 || rc=$?
step tools "$rc"

# 3. mdevd in new user and network namespaces.
rc=0
curve_podman run --rm --name curve-p4-init-mdevd --network=none \
	-v "$here:/phase4:ro,Z" -v "$out/stage:/stage:ro,Z" \
	"$image" sh /phase4/tests/mdevd-netlink.sh >"$out/mdevd.log" 2>&1 || rc=$?
step mdevd "$rc"

# 4. runit-init as PID 1 of a container.  /sbin/runit is bind-mounted over
# nothing: the image has no runit.  The test tree (stage 1, 2 and 3 and five
# services) is a copy, because runit writes into /etc/runit.
tree=$out/pid1-tree
rm -rf "$tree"
mkdir -p "$tree"
cp -R "$here/tests/init-tree/etc" "$tree/etc"
name=curve-p4-init-pid1
podman rm -f "$name" >/dev/null 2>&1 || :
rc=0
(
	set +e
	curve_podman run -d --name "$name" --network=none --cap-add=SYS_BOOT \
		-v "$tree/etc/runit:/etc/runit:rw,Z" -v "$tree/etc/sv:/etc/sv:rw,Z" \
		-v "$out/stage/usr/sbin/runit:/usr/sbin/runit:ro,Z" -v "$out/stage/usr/sbin/runit-init:/opt/runit/runit-init:ro,Z" \
		-v "$out/stage/usr/bin:/opt/runit/bin:ro,Z" \
		-e PATH=/opt/runit/bin:/opt/curve/bin:/usr/bin:/usr/sbin \
		--entrypoint /opt/runit/runit-init "$image" >/dev/null
	sleep 7
	ex() { podman exec "$name" "$@"; }
	fails=0
	ok() { echo "ok: $*"; }
	fail() { echo "FAIL: $*"; fails=$((fails + 1)); }
	echo "== pid 1 and the process tree"
	ex sh -c 'tr "\0" " " </proc/1/cmdline; echo; ps -ef'
	[ "$(ex sh -c 'tr "\0" " " </proc/1/cmdline')" = "runit " ] && ok "PID 1 is runit" || fail "PID 1 is not runit"
	echo "== stage 1"
	ex cat /run/runit/stage1.log
	ex sh -c 'grep -q "sh=/opt/curve/bin/oksh" /run/runit/stage1.log' && ok "stage 1 ran under oksh" || fail "stage 1 did not run under oksh"
	echo "== sv status"
	ex sh -c 'sv status /etc/service/*'
	ex sh -c 'sv status /etc/service/logd | grep -q "^run:"' && ok "logd runs" || fail "logd does not run"
	ex sh -c 'sv status /etc/service/ticker | grep -q "^run:.*run: log:"' && ok "ticker and its log service run" || fail "ticker"
	echo "== crasher"
	ex sh -c 'cat /run/crasher.log | head -n 6'
	[ "$(ex sh -c 'grep -c "^crasher started" /run/crasher.log')" -ge 3 ] && ok "crasher was restarted" || fail "crasher was not restarted"
	ex sh -c 'grep -q "^crasher finish status=1" /run/crasher.log' && ok "its finish script ran with status 1" || fail "finish script"
	echo "== dropper (chpst -u nobody:nogroup)"
	ex cat /run/dropper.id
	ex sh -c 'grep -q "uid=65534" /run/dropper.id' && ok "the service dropped to uid 65534" || fail "dropper"
	echo "== svlogd of ticker"
	ex sh -c 'tail -n 3 /var/log/ticker/current'
	ex sh -c 'grep -q "^20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]_[0-9:.]* tick" /var/log/ticker/current' && ok "svlogd wrote timestamped lines" || fail "svlogd"
	echo "== sv down, up, restart, check"
	ex sv down /etc/service/logd; sleep 1
	ex sh -c 'sv status /etc/service/logd | grep -q "^down:"' && ok "sv down" || fail "sv down"
	ex sv up /etc/service/logd; sleep 1
	ex sh -c 'sv status /etc/service/logd | grep -q "^run:"' && ok "sv up" || fail "sv up"
	ex sv restart /etc/service/logd >/dev/null && ok "sv restart" || fail "sv restart"
	ex sv check /etc/service/logd >/dev/null && ok "sv check" || fail "sv check"
	echo "== shutdown: runit-init 0"
	ex /opt/runit/runit-init 0 || :
	sleep 7
	podman ps -a --filter name="$name" --format '{{.Names}} {{.Status}}'
	podman logs "$name" 2>&1 | tail -n 8
	state=$(podman inspect "$name" --format '{{.State.Status}} {{.State.ExitCode}}')
	echo "state: $state"
	case $state in "exited "*) ok "the container exited after runit-init 0 (power off with SYS_BOOT)" ;; *) fail "the container did not exit: $state" ;; esac
	podman cp "$name:/run/runit/stage3.log" - 2>/dev/null | tr -d '\0' | strings | head -n 4
	podman cp "$name:/run/runit/stage3.log" - 2>/dev/null | strings | grep -q "stage3 done" && ok "stage 3 ran to the end" || fail "stage 3 did not finish"
	echo "== summary"
	echo "failed checks: $fails"
	exit "$fails"
) >"$out/pid1.log" 2>&1 || rc=$?
podman rm -f "$name" >/dev/null 2>&1 || :
step pid1 "$rc"
echo "failed steps: $failed" >>"$out/status.txt"
exit "$failed"
