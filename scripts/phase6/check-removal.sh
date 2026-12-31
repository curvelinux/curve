#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Verify complete removal of prohibited GNU toolchain and replaced Phase 5
# packages (glibc, libxcrypt, readline, iproute2, inetutils, shadow, bash, gcc,
# binutils, gmake, bison, gettext, m4, ninja, libtool, gperf) on Phase 6.
set -eu

fails=0
ok() { printf 'PASS: %s\n' "$*"; }
fail() { printf 'FAIL: %s\n' "$*" >&2; fails=$((fails + 1)); }

if command -v repoc >/dev/null 2>&1; then
	q=$(repoc -Q 2>/dev/null || true)
	for pkg in glibc libxcrypt readline iproute2 inetutils shadow \
		bash gcc binutils make gmake bison gettext m4 ninja libtool gperf; do
		if printf '%s\n' "$q" | awk '{print $1}' | grep -qx "$pkg"; then
			fail "prohibited/replaced package still in repoc DB: $pkg"
		else
			ok "absent from repoc DB: $pkg"
		fi
	done
else
	fail "repoc not installed"
fi

for p in \
	/bin/bash /usr/bin/bash \
	/usr/bin/gmake \
	/usr/bin/bison /usr/bin/yacc.bison /usr/share/bison \
	/usr/bin/gm4 \
	/usr/bin/libtoolize \
	/usr/bin/gperf \
	/usr/bin/ld.bfd /usr/bin/ld.gold \
	/usr/lib/gcc /usr/libexec/gcc \
	/usr/lib/libbfd.so /usr/lib/libopcodes.so \
	/usr/include/bfd.h /usr/include/dis-asm.h \
	/usr/include/elfutils /usr/lib/libdw.so \
	/usr/lib/libcrypt.so.2 \
	/usr/lib/libreadline.so.8 \
	/usr/lib/libhistory.so.8 /usr/lib/libhistory.so \
	/usr/lib/libstdc++.so.6 /usr/lib/libstdc++.so \
	/usr/sbin/useradd /usr/sbin/groupadd; do
	if [ -e "$p" ] || [ -L "$p" ]; then
		fail "prohibited path still present: $p"
	else
		ok "absent: $p"
	fi
done

for p in /usr/lib/libc.so.6 /lib/libc.so.6 /usr/lib/libm.so.6 /lib/libm.so.6 \
	/lib64/ld-linux-x86-64.so.2 /usr/lib/ld-linux-x86-64.so.2 /usr/lib/libcrypt.so.1; do
	if [ -L "$p" ]; then
		case $(readlink -f "$p" 2>/dev/null || true) in
		*/libc.so) ok "$p resolves to lovelibc libc.so" ;;
		*) fail "$p symlink does not resolve to lovelibc ($p)" ;;
		esac
	elif [ -e "$p" ]; then
		fail "$p is a real file, not a lovelibc compat link"
	else
		ok "absent: $p"
	fi
done

[ "$(readlink /usr/bin/make 2>/dev/null || true)" = "bmake" ] && ok "/usr/bin/make -> bmake" || fail "/usr/bin/make is not bmake"
[ "$(readlink /usr/bin/ninja 2>/dev/null || true)" = "samu" ] && ok "/usr/bin/ninja -> samu" || fail "/usr/bin/ninja is not samu"
[ "$(readlink /usr/bin/libtool 2>/dev/null || true)" = "slibtool" ] && ok "/usr/bin/libtool -> slibtool" || fail "/usr/bin/libtool is not slibtool"
for m in /usr/bin/xgettext /usr/bin/msgfmt /usr/bin/msgmerge; do
	if [ -x "$m" ] && ! "$m" --version 2>&1 | grep -qi 'GNU'; then
		ok "$m is msgc (non-GNU)"
	else
		fail "$m missing or GNU gettext"
	fi
done
if grep -q 'INPUT(-ledit)' /usr/lib/libreadline.so 2>/dev/null; then
	ok "/usr/lib/libreadline.so is libedit linker script"
else
	fail "/usr/lib/libreadline.so unexpected"
fi

echo "== removal summary"
echo "failed checks: $fails"
exit "$fails"
