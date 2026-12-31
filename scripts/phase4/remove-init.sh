#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Remove sysvinit 3.14, systemd udev 257.8 (and udev-lfs-20230818), sysklogd
# 2.7.2, kmod 34.2 and their residual files from the image (ADR 0003,
# ADR 0017, ADR 0025, ADR 0037, ADR 0038).  Runs in the "removal" stage of
# containers/Containerfile.phase4 after remove-bash.sh.
#
# Replacements already installed in the shadow stage and preserved here:
#   runit-curve   /usr/sbin/{init,halt,poweroff,reboot,shutdown}
#                 /etc/syslog.conf
#   plugd         /usr/lib/{libudev.so,libudev.so.1} (pointing to 1.0.5)
#                 /usr/include/libudev.h   /usr/lib/pkgconfig/libudev.pc
#
# After the old /usr/sbin programs of sysvinit, sysklogd and kmod are removed,
# relative links in /usr/sbin are created to /opt/curve/bin for curio's getty,
# killall5, syslogd, klogd, modprobe, insmod, rmmod, lsmod and modinfo.
set -eu

M=/phase4/manifests
curio_sbin="getty killall5 syslogd klogd modprobe insmod rmmod lsmod modinfo"

kept_replacement() {
	case $1 in
	/sbin/init|/sbin/halt|/sbin/poweroff|/sbin/reboot|/sbin/shutdown) return 0 ;;
	/usr/sbin/init|/usr/sbin/halt|/usr/sbin/poweroff|/usr/sbin/reboot|/usr/sbin/shutdown) return 0 ;;
	/etc/syslog.conf) return 0 ;;
	/usr/lib/libudev.so|/usr/lib/libudev.so.1|/usr/include/libudev.h|/usr/lib/pkgconfig/libudev.pc) return 0 ;;
	# Already replaced by curio in Phase 3 or e2fsprogs:
	/bin/pidof|/usr/bin/pidof|/sbin/logsave|/usr/sbin/logsave|/usr/share/man/man8/logsave.8) return 0 ;;
	esac
	return 1
}

protected_dir() {
	case $1 in
	/|/usr|/usr/bin|/usr/sbin|/usr/lib|/usr/libexec|/usr/include|/usr/share|/etc|/var|/var/cache|/var/lib|/var/log|/opt|/bin|/sbin|/lib|/lib64|/run) return 0 ;;
	/usr/lib/pkgconfig|/usr/share/pkgconfig) return 0 ;;
	/usr/share/man|/usr/share/info|/usr/share/doc|/usr/share/locale|/usr/share/aclocal) return 0 ;;
	/usr/share/man/man[0-9n]|/usr/share/man/man[0-9]*|/usr/share/man/mann) return 0 ;;
	/usr/share/locale/*) return 0 ;;
	/usr/share/bash-completion|/usr/share/bash-completion/completions) return 0 ;;
	/usr/share/fish|/usr/share/fish/vendor_functions.d) return 0 ;;
	/usr/share/zsh|/usr/share/zsh/site-functions) return 0 ;;
	# Kept for curio modprobe (SPEC.rst Group 5):
	/etc/modprobe.d) return 0 ;;
	esac
	return 1
}

# Sanity checks before deleting anything: replacements must already be present.
[ -x /usr/sbin/runit-init ] || { echo "remove-init: /usr/sbin/runit-init missing" >&2; exit 1; }
[ "$(readlink /usr/sbin/init)" = runit-init ] || { echo "remove-init: /usr/sbin/init is not linked to runit-init" >&2; exit 1; }
[ -f /usr/lib/libudev.so.1 ] && [ ! -L /usr/lib/libudev.so.1 ] || { echo "remove-init: plugd /usr/lib/libudev.so.1 missing" >&2; exit 1; }
for a in $curio_sbin; do
	[ -L "/opt/curve/bin/$a" ] && [ -x "/opt/curve/bin/$a" ] || { echo "remove-init: /opt/curve/bin/$a missing" >&2; exit 1; }
done

for pkg in sysvinit udev sysklogd kmod; do
	mf=$M/$pkg.files
	[ -f "$mf" ] || { echo "remove-init: missing manifest $mf" >&2; exit 1; }
	n=0
	while IFS= read -r p; do
		case $p in ''|'#'*|'d '*) continue ;; esac
		kept_replacement "$p" && continue
		if [ -e "$p" ] || [ -L "$p" ]; then
			rm -f -- "$p"
			n=$((n + 1))
		fi
	done <"$mf"
	echo "$pkg: removed $n files"
done

n=0
while IFS= read -r p; do
	case $p in ''|'#'*|'d '*) continue ;; esac
	if [ -e "$p" ] || [ -L "$p" ]; then
		rm -f -- "$p"
		n=$((n + 1))
	fi
done <"$M/init-dependents.list"
echo "init-dependents: removed $n files"

# Prune empty directories owned by the removed packages (deepest paths first).
{
	for pkg in sysvinit udev sysklogd kmod; do
		sed -n 's/^d //p' "$M/$pkg.files"
	done
	sed -n 's/^d //p' "$M/init-dependents.list"
} | LC_ALL=C sort -ru | while IFS= read -r d; do
	[ -n "$d" ] || continue
	protected_dir "$d" && continue
	rmdir -- "$d" 2>/dev/null || :
done

# Link curio's init, logging and module tools in /usr/sbin.
mkdir -p /etc/modprobe.d
for a in $curio_sbin; do
	ln -sf "../../opt/curve/bin/$a" "/usr/sbin/$a"
done

ldconfig
makewhatis /usr/share/man /opt/curve/share/man

mkdir -p /var/lib/curve-build
: >/var/lib/curve-build/phase4-init-removed
