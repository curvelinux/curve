#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Container verification of runit-curve: install layout, oksh -n syntax on all
# scripts, mandoc -Tlint on manual pages, /etc/mdev.conf user and group check
# against /etc/passwd and /etc/group, and black-box tests of halt, poweroff,
# reboot and shutdown using bind-mounted stubs in a mount namespace.
set -eu

RCDIR=${1:-/phase4/runit-curve}
fails=0
ok() { echo "ok: $*"; }
fail() { echo "FAIL: $*"; fails=$((fails + 1)); }

W=$(mktemp -d /tmp/rcurve.XXXXXX)
chmod 755 "$W"
trap 'rm -rf "$W"' EXIT

DEST=$W/dest
sh "$RCDIR/install.sh" "$DEST"

echo "== layout and symlinks"
for p in \
	usr/sbin/halt usr/sbin/poweroff usr/sbin/reboot usr/sbin/shutdown \
	etc/mdev.conf etc/syslog.conf etc/issue \
	etc/runit/1 etc/runit/2 etc/runit/3 etc/runit/ctrlaltdel \
	etc/sv/mdevd/run etc/sv/mdevd/check etc/sv/mdevd/log/run \
	etc/sv/syslogd/run etc/sv/klogd/run \
	etc/sv/getty-tty1/run etc/sv/getty-tty1/finish \
	etc/sv/getty-tty6/run etc/sv/getty-ttyS0/run \
	usr/share/licenses/runit-curve/COPYING; do
	[ -f "$DEST/$p" ] && ok "$p present" || fail "$p missing"
done
[ "$(readlink "$DEST/usr/sbin/init")" = "runit-init" ] && ok "init -> runit-init" || fail "init symlink"
[ "$(readlink "$DEST/var/service")" = "/etc/runit/runsvdir/current" ] && ok "/var/service link" || fail "/var/service link"
[ "$(readlink "$DEST/service")" = "/var/service" ] && ok "/service link" || fail "/service link"
[ "$(readlink "$DEST/etc/runit/runsvdir/current")" = "default" ] && ok "runsvdir/current -> default" || fail "runsvdir/current"

echo "== oksh -n syntax"
for f in \
	"$RCDIR/install.sh" \
	"$DEST"/usr/sbin/halt "$DEST"/usr/sbin/poweroff "$DEST"/usr/sbin/reboot "$DEST"/usr/sbin/shutdown \
	"$DEST"/etc/runit/1 "$DEST"/etc/runit/2 "$DEST"/etc/runit/3 "$DEST"/etc/runit/ctrlaltdel \
	"$DEST"/etc/sv/*/run "$DEST"/etc/sv/mdevd/check "$DEST"/etc/sv/mdevd/log/run \
	"$DEST"/etc/sv/getty-*/finish; do
	if /bin/sh -n "$f"; then
		ok "sh -n ${f#"$DEST"}"
	else
		fail "sh -n ${f#"$DEST"}"
	fi
done

echo "== mandoc -Tlint"
for m in "$DEST"/usr/share/man/man8/*.8; do
	if mandoc -Tlint -Wwarning "$m"; then
		ok "mandoc -Tlint ${m##*/}"
	else
		fail "mandoc -Tlint ${m##*/}"
	fi
done

echo "== mdev.conf users and groups"
awk '$0 !~ /^[[:space:]]*(#|$)/ { print $2 }' "$DEST/etc/mdev.conf" | sort -u | while IFS=: read -r u g; do
	if grep -q "^${u}:" /etc/passwd && grep -q "^${g}:" /etc/group; then
		echo "ok: mdev.conf owner $u:$g exists"
	else
		echo "FAIL: mdev.conf owner $u:$g missing"
		exit 1
	fi
done || fails=$((fails + 1))

echo "== shutdown and reboot wrappers"
python3 - "$DEST/usr/sbin" <<'PY' || fails=$((fails + 1))
import os
import subprocess
import sys

sbindir = sys.argv[1]
for cmd in ("halt", "poweroff", "reboot", "shutdown"):
    p = subprocess.run(
        ["/bin/sh", os.path.join(sbindir, cmd)],
        preexec_fn=lambda: (os.setgid(65534), os.setuid(65534)),
        capture_output=True,
        text=True,
    )
    if p.returncode != 1 or "superuser" not in p.stderr:
        print(f"FAIL: non-root {cmd}: rc={p.returncode} stderr={p.stderr!r}")
        sys.exit(1)
    print(f"ok: non-root {cmd} rejected with rc=1")
PY

cat >"$W/stub-runit-init" <<EOF
#!/bin/sh
printf 'runit-init %s\n' "\$*" >>"$W/calls.log"
EOF
chmod 755 "$W/stub-runit-init"
cp /opt/curve/bin/curio "$W/real-curio"
cat >"$W/stub-curio.c" <<'EOF'
#include <stdio.h>
#include <string.h>
#include <unistd.h>

int main(int argc, char **argv)
{
	const char *base = strrchr(argv[0], '/');
	base = base ? base + 1 : argv[0];
	if (strcmp(base, "curio") == 0 && argc >= 2 &&
	    (strcmp(argv[1], "halt") == 0 ||
	     strcmp(argv[1], "poweroff") == 0 ||
	     strcmp(argv[1], "reboot") == 0)) {
		FILE *fp = fopen( CALLS_LOG , "a");
		if (fp) {
			fprintf(fp, "curio");
			for (int i = 1; i < argc; i++)
				fprintf(fp, " %s", argv[i]);
			fprintf(fp, "\n");
			fclose(fp);
		}
		return 0;
	}
	execv( REAL_CURIO , argv);
	return 127;
}
EOF
gcc -O2 -DCALLS_LOG="\"$W/calls.log\"" -DREAL_CURIO="\"$W/real-curio\"" \
	-o "$W/stub-curio" "$W/stub-curio.c"

unshare -U -r -m sh -c '
	set -eu
	W=$1 DEST=$2
	if [ ! -e /usr/sbin/runit-init ]; then
		cp "$W/stub-runit-init" /usr/sbin/runit-init
	else
		mount --bind "$W/stub-runit-init" /usr/sbin/runit-init
	fi
	mount --bind "$W/stub-curio" /opt/curve/bin/curio

	expect_call() {
		want=$1; shift
		: >"$W/calls.log"
		"$@"
		got=$(cat "$W/calls.log")
		[ "$got" = "$want" ] || { echo "FAIL: $* -> got [$got], want [$want]" >&2; exit 1; }
		echo "ok: $* -> $got"
	}

	expect_call "runit-init 0" "$DEST/usr/sbin/poweroff"
	expect_call "" "$DEST/usr/sbin/poweroff" -w
	expect_call "curio poweroff -f" "$DEST/usr/sbin/poweroff" -f
	expect_call "curio poweroff -f -n" "$DEST/usr/sbin/poweroff" -f -n

	expect_call "runit-init 6" "$DEST/usr/sbin/reboot"
	expect_call "" "$DEST/usr/sbin/reboot" -w
	expect_call "curio reboot -f" "$DEST/usr/sbin/reboot" -f

	expect_call "runit-init 0" "$DEST/usr/sbin/halt"
	expect_call "runit-init 0" "$DEST/usr/sbin/halt" -p
	expect_call "curio halt -f" "$DEST/usr/sbin/halt" -f
	expect_call "curio poweroff -f" "$DEST/usr/sbin/halt" -p -f

	expect_call "runit-init 0" "$DEST/usr/sbin/shutdown" -h now
	expect_call "runit-init 0" "$DEST/usr/sbin/shutdown" -P now
	expect_call "runit-init 6" "$DEST/usr/sbin/shutdown" -r now
	expect_call "" "$DEST/usr/sbin/shutdown" -k +5 "maintenance test"
	expect_call "" "$DEST/usr/sbin/shutdown" -k 00:30 "midnight parse test"

	rm -f /run/shutdown.pid /etc/nologin
	: >"$W/calls.log"
	"$DEST/usr/sbin/shutdown" +2 "cancel test" >/dev/null 2>&1 &
	spid=$!
	i=0
	while [ ! -f /etc/nologin ] && [ "$i" -lt 30 ]; do sleep 0.1; i=$((i + 1)); done
	[ -f /run/shutdown.pid ] && [ -f /etc/nologin ] || { echo "FAIL: shutdown +2 did not write pid/nologin" >&2; exit 1; }
	"$DEST/usr/sbin/shutdown" -c "cancelled" >/dev/null 2>&1
	wait "$spid" 2>/dev/null || :
	[ ! -e /run/shutdown.pid ] && [ ! -e /etc/nologin ] || { echo "FAIL: shutdown -c left pid or nologin" >&2; exit 1; }
	[ ! -s "$W/calls.log" ] || { echo "FAIL: cancelled shutdown invoked runit-init" >&2; exit 1; }
	echo "ok: shutdown +2 created pid/nologin and shutdown -c cancelled cleanly"
' sh "$W" "$DEST" || fails=$((fails + 1))

echo "failed checks: $fails"
exit "$fails"
