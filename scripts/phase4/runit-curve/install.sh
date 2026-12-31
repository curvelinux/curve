#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Install the runit-curve files, service directories and symbolic links into
# DESTDIR (ADR 0003, ADR 0017, ADR 0038).
set -eu

[ $# -eq 1 ] || { echo "usage: install.sh DESTDIR" >&2; exit 2; }
dest=$1
here=$(cd "$(dirname "$0")" && pwd)

install -dm755 \
	"$dest/usr/sbin" \
	"$dest/usr/share/man/man8" \
	"$dest/usr/share/licenses/runit-curve" \
	"$dest/etc/runit/runsvdir/default" \
	"$dest/etc/runit/runsvdir/single" \
	"$dest/etc/sv/mdevd/log" \
	"$dest/etc/sv/syslogd" \
	"$dest/etc/sv/klogd" \
	"$dest/var"

install -m644 "$here/COPYING" "$dest/usr/share/licenses/runit-curve/COPYING"
install -m644 "$here/etc/mdev.conf" "$dest/etc/mdev.conf"
install -m644 "$here/etc/syslog.conf" "$dest/etc/syslog.conf"
install -m644 "$here/etc/issue" "$dest/etc/issue"

for w in halt poweroff reboot shutdown; do
	install -m755 "$here/sbin/$w" "$dest/usr/sbin/$w"
	install -m644 "$here/man/$w.8" "$dest/usr/share/man/man8/$w.8"
done
ln -sf runit-init "$dest/usr/sbin/init"

for s in 1 2 3 ctrlaltdel; do
	install -m755 "$here/etc/runit/$s" "$dest/etc/runit/$s"
done
ln -sf /run/runit/stopit "$dest/etc/runit/stopit"
ln -sf /run/runit/reboot "$dest/etc/runit/reboot"

install -m755 "$here/etc/sv/mdevd/run" "$dest/etc/sv/mdevd/run"
install -m755 "$here/etc/sv/mdevd/check" "$dest/etc/sv/mdevd/check"
install -m755 "$here/etc/sv/mdevd/log/run" "$dest/etc/sv/mdevd/log/run"
ln -sf /run/runit/supervise.mdevd "$dest/etc/sv/mdevd/supervise"
ln -sf /run/runit/supervise.mdevd-log "$dest/etc/sv/mdevd/log/supervise"

install -m755 "$here/etc/sv/syslogd/run" "$dest/etc/sv/syslogd/run"
ln -sf /run/runit/supervise.syslogd "$dest/etc/sv/syslogd/supervise"

install -m755 "$here/etc/sv/klogd/run" "$dest/etc/sv/klogd/run"
ln -sf /run/runit/supervise.klogd "$dest/etc/sv/klogd/supervise"

for n in 1 2 3 4 5 6; do
	svdir=$dest/etc/sv/getty-tty$n
	install -dm755 "$svdir"
	cat >"$svdir/run" <<EOF
#!/bin/sh
# SPDX-License-Identifier: 0BSD
[ -c /dev/tty$n ] || { sleep 5; exit 1; }
exec /opt/curve/bin/getty 38400 tty$n linux
EOF
	cat >"$svdir/finish" <<EOF
#!/bin/sh
# SPDX-License-Identifier: 0BSD
exec /usr/sbin/utmpset -w tty$n
EOF
	chmod 755 "$svdir/run" "$svdir/finish"
	ln -sf "/run/runit/supervise.getty-tty$n" "$svdir/supervise"
done

svs0=$dest/etc/sv/getty-ttyS0
install -dm755 "$svs0"
cat >"$svs0/run" <<'EOF'
#!/bin/sh
# SPDX-License-Identifier: 0BSD
[ -c /dev/ttyS0 ] || { sleep 5; exit 1; }
exec /opt/curve/bin/getty -L 115200 ttyS0 vt100
EOF
cat >"$svs0/finish" <<'EOF'
#!/bin/sh
# SPDX-License-Identifier: 0BSD
exec /usr/sbin/utmpset -w ttyS0
EOF
chmod 755 "$svs0/run" "$svs0/finish"
ln -sf /run/runit/supervise.getty-ttyS0 "$svs0/supervise"

for svc in mdevd syslogd klogd getty-tty1 getty-tty2 getty-tty3 getty-tty4 getty-tty5 getty-tty6; do
	ln -sf "/etc/sv/$svc" "$dest/etc/runit/runsvdir/default/$svc"
done
ln -sf /etc/sv/getty-tty1 "$dest/etc/runit/runsvdir/single/getty-tty1"

ln -sf default "$dest/etc/runit/runsvdir/current"
ln -sf /etc/runit/runsvdir/current "$dest/var/service"
ln -sf /var/service "$dest/service"
