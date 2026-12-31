#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Verify the Phase 4 init, device manager, logging and module-tool replacement
# and the complete removal of sysvinit, LFS bootscripts, systemd udev, sysklogd
# and kmod inside the removal image (ADR 0003, ADR 0017, ADR 0025, ADR 0037,
# ADR 0038).  Exits with the number of failed checks (0 = all passed).
# shellcheck disable=SC2015
set -u

P=${1:-/phase4}
M=$P/manifests
fails=0
ok() { echo "ok: $*"; }
fail() { echo "FAIL: $*"; fails=$((fails + 1)); }

kept_replacement() {
	case $1 in
	/sbin/init|/sbin/halt|/sbin/poweroff|/sbin/reboot|/sbin/shutdown|/sbin/killall5) return 0 ;;
	/usr/sbin/init|/usr/sbin/halt|/usr/sbin/poweroff|/usr/sbin/reboot|/usr/sbin/shutdown) return 0 ;;
	/usr/sbin/killall5|/usr/sbin/syslogd) return 0 ;;
	/usr/sbin/modprobe|/usr/sbin/insmod|/usr/sbin/rmmod|/usr/sbin/lsmod|/usr/sbin/modinfo) return 0 ;;
	/etc/syslog.conf) return 0 ;;
	/usr/lib/libudev.so|/usr/lib/libudev.so.1|/usr/include/libudev.h|/usr/lib/pkgconfig/libudev.pc) return 0 ;;
	/bin/pidof|/usr/bin/pidof|/sbin/logsave|/usr/sbin/logsave|/usr/share/man/man8/logsave.8) return 0 ;;
	esac
	return 1
}

echo "== 1. manifest absence check"
for pkg in sysvinit udev sysklogd kmod; do
	mf=$M/$pkg.files
	if [ ! -f "$mf" ]; then
		fail "missing manifest $mf"
		continue
	fi
	left=0
	while IFS= read -r p; do
		case $p in ''|'#'*|'d '*) continue ;; esac
		kept_replacement "$p" && continue
		if [ -e "$p" ] || [ -L "$p" ]; then
			echo "FAIL: leftover $pkg file: $p"
			left=$((left + 1))
		fi
	done <"$mf"
	[ "$left" = 0 ] && ok "$pkg.files: 0 leftover files" || fails=$((fails + left))
done

left=0
while IFS= read -r p; do
	case $p in
	''|'#'*) continue ;;
	'd '*)
		d=${p#d }
		if [ -e "$d" ] || [ -L "$d" ]; then
			echo "FAIL: leftover directory: $d"
			left=$((left + 1))
		fi
		;;
	*)
		if [ -e "$p" ] || [ -L "$p" ]; then
			echo "FAIL: leftover dependent: $p"
			left=$((left + 1))
		fi
		;;
	esac
done <"$M/init-dependents.list"
[ "$left" = 0 ] && ok "init-dependents.list: 0 leftover entries" || fails=$((fails + left))

for d in /etc/rc.d /etc/init.d /etc/inittab /etc/inittab.d /etc/udev /usr/lib/udev \
	/usr/include/syslog /usr/share/doc/sysklogd-2.7.2 /usr/share/doc/udev-20230818 \
	/usr/lib/depmod.d /usr/lib/modprobe.d /etc/depmod.d; do
	[ ! -e "$d" ] && [ ! -L "$d" ] && ok "$d is absent" || fail "$d still exists"
done
[ -d /etc/modprobe.d ] && ok "/etc/modprobe.d is preserved" || fail "/etc/modprobe.d is missing"

echo
echo "== 2. replacements in place"
[ "$(readlink /usr/sbin/init)" = runit-init ] && ok "/usr/sbin/init -> runit-init" || fail "/usr/sbin/init link"
[ -x /usr/sbin/runit ] && [ -x /usr/sbin/runit-init ] && [ -x /usr/bin/runsvdir ] && [ -x /usr/bin/sv ] \
	&& ok "runit binaries installed" || fail "runit binaries missing"
[ -x /usr/bin/mdevd ] && [ -x /usr/bin/mdevd-coldplug ] && ok "mdevd binaries installed" || fail "mdevd binaries missing"
[ -f /etc/mdev.conf ] && [ -f /etc/syslog.conf ] && [ -f /etc/issue ] \
	&& ok "mdev.conf, syslog.conf, issue installed" || fail "config files missing"
! grep -q 'secure_mode' /etc/syslog.conf && ok "/etc/syslog.conf has no troglobit secure_mode" || fail "/etc/syslog.conf still has secure_mode"
[ "$(readlink /var/service)" = /etc/runit/runsvdir/current ] && [ "$(readlink /service)" = /var/service ] \
	&& ok "/var/service and /service links in place" || fail "service directory links"
for w in halt poweroff reboot shutdown; do
	[ -x "/usr/sbin/$w" ] && [ ! -L "/usr/sbin/$w" ] && head -n 1 "/usr/sbin/$w" | grep -qx '#!/bin/sh' \
		&& ok "/usr/sbin/$w is the runit-curve POSIX sh wrapper" || fail "/usr/sbin/$w is not the wrapper"
	[ ! -e "/opt/curve/bin/$w" ] && [ ! -L "/opt/curve/bin/$w" ] \
		&& ok "/opt/curve/bin/$w is not linked" || fail "/opt/curve/bin/$w shadows wrapper"
done
for a in getty killall5 syslogd klogd modprobe insmod rmmod lsmod modinfo; do
	[ "$(readlink -f "/usr/sbin/$a")" = /opt/curve/bin/curio ] \
		&& ok "/usr/sbin/$a -> curio" || fail "/usr/sbin/$a -> $(readlink -f "/usr/sbin/$a")"
done
for n in telinit runlevel bootlogd fstab-decode udevadm udevd udev-hwdb kmod depmod; do
	! command -v "$n" >/dev/null 2>&1 && ok "$n is absent from PATH" || fail "$n is still in PATH: $(command -v "$n")"
done

echo
echo "== 3. whole-image ELF ldd and DT_NEEDED scan"
elf=$(printf '\177ELF')
find /usr /opt /lib64 -xdev -type f \( -perm -u+x -o -name '*.so' -o -name '*.so.*' \) 2>/dev/null | sort | while IFS= read -r f; do
	[ "$(head -c 4 "$f" 2>/dev/null)" = "$elf" ] && echo "$f"
done >/tmp/init-elf.list
nelf=$(wc -l </tmp/init-elf.list | tr -d ' ')
miss=0 badneed=0
while IFS= read -r f; do
	out=$(ldd "$f" 2>&1) || :
	case $out in
	*"not found"*)
		echo "FAIL: missing library on $f: $out"
		miss=$((miss + 1))
		;;
	esac
	bad=$(readelf -d "$f" 2>/dev/null | sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p' | grep -E '^(libsyslog|libsystemd|libkmod)' || :)
	if [ -n "$bad" ]; then
		echo "FAIL: $f still links removed library: $bad"
		badneed=$((badneed + 1))
	fi
done </tmp/init-elf.list
rm -f /tmp/init-elf.list
[ "$miss" = 0 ] && ok "whole-image ldd ($nelf ELF files): 0 missing libraries" || fails=$((fails + miss))
[ "$badneed" = 0 ] && ok "whole-image DT_NEEDED ($nelf ELF files): 0 links to libsyslog/libsystemd/libkmod" || fails=$((fails + badneed))

udev_need=$(readelf -d /usr/lib/libudev.so.1 2>/dev/null | sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p' | tr '\n' ' ' | sed 's/ *$//')
[ "$udev_need" = "libc.so.6" ] && ok "/usr/lib/libudev.so.1 (plugd) links libc.so.6 only" || fail "/usr/lib/libudev.so.1 links [$udev_need]"

for c in /usr/bin/findmnt /usr/bin/lsblk; do
	lout=$(ldd -r "$c" 2>&1)
	if printf '%s\n' "$lout" | grep -q -E 'undefined symbol|not found'; then
		echo "$lout"
		fail "ldd -r $c reported missing symbols"
	else
		ok "ldd -r $c: 0 undefined symbols"
	fi
	"$c" >/dev/null 2>&1 && ok "$c executes cleanly against plugd" || fail "$c execution failed"
done

echo
echo "== 4. dangling symlinks"
find / -xdev \( -path /proc -o -path /sys -o -path /dev \) -prune -o -xtype l -print 2>/dev/null | sort >/tmp/init-dangling
grep -v -E '^/var/lock$|^/etc/runit/(stopit|reboot)$|^/etc/sv/[^/]+(/log)?/supervise$' /tmp/init-dangling >/tmp/init-dangling.bad || :
if [ -s /tmp/init-dangling.bad ]; then
	cat /tmp/init-dangling.bad
	fail "unexpected dangling symlinks found"
else
	ok "0 unexpected dangling symlinks (runtime /run/runit links excepted)"
fi
rm -f /tmp/init-dangling /tmp/init-dangling.bad

echo
echo "== 5. headers and pkg-config"
for h in /usr/include/initreq.h /usr/include/libkmod.h /usr/include/syslog/syslog.h; do
	[ ! -e "$h" ] && ok "$h is gone" || fail "$h still exists"
done
for pc in udev libsyslog libkmod kmod; do
	! pkg-config --exists "$pc" 2>/dev/null && ok "pkg-config $pc is gone" || fail "pkg-config $pc still exists"
done
pkg-config --cflags --libs libudev >/dev/null 2>&1 && ok "pkg-config libudev resolves via plugd" || fail "pkg-config libudev failed"

echo
echo "== 6. script shebangs and /etc reference scan"
if python3 -I "$P/tests/shebang-scan.py" --allow "$M/shebang-allow.list" /; then
	ok "shebang-scan passed"
else
	fail "shebang-scan failed"
fi
if grep -rn -I -E '(/etc/rc\.d|/etc/init\.d|udevadm|udevd|udev-hwdb|/run/initctl|telinit|runlevel|bootlogd|fstab-decode)' /etc /opt/curve/bin 2>/dev/null | grep -q .; then
	grep -rn -I -E '(/etc/rc\.d|/etc/init\.d|udevadm|udevd|udev-hwdb|/run/initctl|telinit|runlevel|bootlogd|fstab-decode)' /etc /opt/curve/bin 2>/dev/null
	fail "references to removed SysV/udev tools remain in /etc or /opt/curve/bin"
else
	ok "0 references to removed SysV/udev tools in /etc or /opt/curve/bin"
fi

echo
echo "== 7. manual index"
for gone in inittab udevadm udevd syslogp; do
	if whatis "$gone" 2>/dev/null | grep -q -w "^$gone"; then
		fail "whatis still lists $gone"
	else
		ok "whatis has no entry for $gone"
	fi
done
for have in runit sv halt poweroff reboot shutdown getty modprobe syslogd klogd killall5; do
	if whatis "$have" 2>/dev/null | grep -q .; then
		ok "whatis lists $have"
	else
		fail "whatis lacks $have"
	fi
done

echo
echo "== summary"
echo "failed checks: $fails"
exit "$fails"
