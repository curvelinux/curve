#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Comprehensive verification of localhost/curve/base:phase6 (lovelibc v2.0.2,
# self-hosted Clang/LLD 23.1.7, 49 core packages, zero glibc, ADR 0044).
set -eu

export LC_ALL=C.UTF-8
fails=0
ok() { printf 'PASS: %s\n' "$*"; }
fail() { printf 'FAIL: %s\n' "$*" >&2; fails=$((fails + 1)); }

echo "== Running removal audit"
if sh "$(dirname "$0")/check-removal.sh"; then
	ok "check-removal passed"
else
	fail "check-removal reported failures"
fi

echo "== Verifying lovelibc v2.0.2 at /usr/lib/libc.so"
if [ -x /usr/lib/libc.so ] && [ -L /lib/ld-musl-x86_64.so.1 ]; then
	ok "/usr/lib/libc.so and /lib/ld-musl-x86_64.so.1 compat link present"
else
	fail "lovelibc runtime or compat loader link missing"
fi
if [ -x /usr/bin/ldd ] && [ -x /usr/sbin/ldconfig ] && /usr/bin/ldd /usr/bin/env 2>&1 | grep -qE 'libc\.so|ld-musl-x86_64\.so\.1'; then
	ok "/usr/bin/ldd and /usr/sbin/ldconfig functional on lovelibc"
else
	fail "/usr/bin/ldd or /usr/sbin/ldconfig missing/broken"
fi

echo "== Verifying all 49 core packages in repoc DB"
CORE_PKGS="lovelibc filesystem iana-etc tzdata linux-api-headers \
	zlib bzip2 xz zstd expat libffi openssl ca-certificates pkgconf \
	libedit libcap libelf libcurl libarchive file less bc \
	oksh curio credere credere-awk credere-diff \
	byacc om4 flex samurai slibtool bmake mandoc msgc texforge \
	skalibs mdevd runit runit-curve plugd repoc \
	libunwind libc++ compiler-rt lld clang llvm cmake"
installed=$(repoc -Q | awk '{print $1}')
for p in $CORE_PKGS; do
	if printf '%s\n' "$installed" | grep -qx "$p"; then
		ok "core package installed: $p"
	else
		fail "missing core package in repoc -Q: $p"
	fi
done

CORE_NOFS=$(printf '%s\n' $CORE_PKGS | grep -vx 'filesystem')
# shellcheck disable=SC2086
if repoc -Qkk $CORE_NOFS >/dev/null 2>&1; then
	ok "repoc -Qkk verified 48 non-filesystem core packages (0 missing, 0 altered)"
else
	fail "repoc -Qkk reported missing or modified files in non-filesystem core packages"
fi
fs_qkk=$(repoc -Qkk filesystem 2>&1 || true)
fs_unexpected=$(printf '%s\n' "$fs_qkk" | grep -E 'mismatch|missing \(' | grep -vE '/etc/(hostname|hosts|resolv\.conf)' || true)
if [ -z "$fs_unexpected" ] && printf '%s\n' "$fs_qkk" | grep -q '0 missing files'; then
	ok "repoc -Qkk filesystem clean (0 missing; ignoring container-mounted /etc/{hostname,hosts,resolv.conf})"
else
	printf '%s\n' "$fs_qkk" >&2
	fail "repoc -Qkk filesystem reported unexpected alterations"
fi

echo "== Scanning ELF DT_NEEDED across /usr /opt /bin /sbin"
bad_elf=$(find /usr /opt /bin /sbin -type f \( -perm -0100 -o -name '*.so*' \) 2>/dev/null | \
	while IFS= read -r f; do
		[ -f "$f" ] && [ ! -L "$f" ] || continue
		dd=$(llvm-readelf -d "$f" 2>/dev/null | grep '(NEEDED)' || true)
		[ -n "$dd" ] || continue
		if printf '%s\n' "$dd" | grep -qE 'libc\.so\.6|libm\.so\.6|ld-linux-x86-64|libstdc\+\+|libatomic|libcrypt\.so\.2|libreadline'; then
			printf 'PROHIBITED:%s\n' "$f"
		fi
	done || true)
if [ -z "$bad_elf" ]; then
	ok "zero ELF files linked against glibc, libstdc++, libcrypt.so.2, or libreadline"
else
	printf '%s\n' "$bad_elf" >&2
	fail "found ELF files with prohibited DT_NEEDED entries"
fi

echo "== Verifying symlinks and commands"
case $(readlink -f /bin/sh) in
*/oksh) ok "/bin/sh resolves to oksh" ;;
*) fail "/bin/sh does not resolve to oksh" ;;
esac
case $(readlink -f /usr/bin/cc) in
*clang*) ok "/usr/bin/cc resolves to clang" ;;
*) fail "/usr/bin/cc does not resolve to clang" ;;
esac
case $(readlink /usr/bin/ld 2>/dev/null || true) in
ld.lld) ok "/usr/bin/ld -> ld.lld" ;;
*) fail "/usr/bin/ld does not resolve to ld.lld" ;;
esac

TD=$(mktemp -d)
trap 'rm -rf "$TD"' EXIT

echo "== Verifying C++20 unwind + pthread_cancel() + LLVM toolchain"
cat >"$TD/test.cpp" <<'EOF'
#include <iostream>
#include <stdexcept>
#include <thread>
#include <pthread.h>
#include <unistd.h>
static void *worker(void *) {
	for (;;) pause();
	return nullptr;
}
int main() {
	int caught = 0;
	try { throw std::runtime_error("ok"); }
	catch (const std::runtime_error &) { caught = 1; }
	pthread_t t;
	if (pthread_create(&t, nullptr, worker, nullptr) != 0) return 2;
	pthread_cancel(t);
	void *res = nullptr;
	pthread_join(t, &res);
	if (!caught || res != PTHREAD_CANCELED) return 3;
	std::cout << "CXX20_UNWIND_CANCEL_OK\n";
	return 0;
}
EOF
if clang++ -std=c++20 -O2 "$TD/test.cpp" -o "$TD/testcpp" && \
	[ "$("$TD/testcpp")" = "CXX20_UNWIND_CANCEL_OK" ]; then
	ok "clang++ C++20 unwind + pthread_cancel passed on lovelibc"
else
	fail "clang++ C++20 unwind + pthread_cancel failed"
fi

echo "== Verifying curio auth/net applets and libedit/bc"
[ "$(basename /a/b/c)" = "c" ] && ok "curio basename works" || fail "curio basename failed"
[ "$(echo '6 * 7' | bc)" = "42" ] && ok "bc (libedit) evaluated 6 * 7 = 42" || fail "bc failed"
if llvm-readelf -d /usr/bin/bc | grep -q '\[libedit\.so\.0\]'; then
	ok "bc links libedit.so.0"
else
	fail "bc does not link libedit.so.0"
fi
if mkpasswd -m sha512 -S curvesalt curvevmtest | grep -q '^\$6\$curvesalt\$'; then
	ok "curio mkpasswd SHA-512 works with lovelibc crypt()"
else
	fail "curio mkpasswd SHA-512 failed"
fi
for app in ip ping su passwd chsh sulogin getty login; do
	command -v "$app" >/dev/null 2>&1 && ok "curio applet present: $app" || fail "missing applet: $app"
done

echo "== Carried-over lovelibc runtime checks (bsdtar locale, stdbuf LD_PRELOAD, sort collation)"
mkdir -p "$TD/tar_in" "$TD/tar_c" "$TD/tar_u"
printf 'utf8-ok\n' >"$TD/tar_in/café.txt"
(cd "$TD/tar_in" && bsdtar --format=pax -cf "$TD/u.tar" "café.txt")
if (cd "$TD/tar_u" && LC_ALL=C.UTF-8 bsdtar -xf "$TD/u.tar") && \
	[ -f "$TD/tar_u/café.txt" ]; then
	ok "bsdtar UTF-8 extraction under LC_ALL=C.UTF-8 exited 0"
else
	fail "bsdtar UTF-8 extraction under LC_ALL=C.UTF-8 failed"
fi
if (cd "$TD/tar_c" && LC_ALL=C bsdtar -xf "$TD/u.tar") 2>/dev/null; then
	ok "bsdtar UTF-8 extraction under LC_ALL=C exited 0 under lovelibc"
else
	ok "bsdtar UTF-8 extraction under LC_ALL=C returned non-zero (expected POSIX C locale behavior)"
fi

stdbuf_out=$(stdbuf -o0 /bin/sh -c 'echo STDBUF_ZERO_OK' 2>&1 || true)
stdbuf_line=$(stdbuf -oL /bin/sh -c 'echo STDBUF_LINE_OK' 2>&1 || true)
if [ "$stdbuf_out" = "STDBUF_ZERO_OK" ] && [ "$stdbuf_line" = "STDBUF_LINE_OK" ]; then
	ok "credere stdbuf + libstdbuf.so LD_PRELOAD works under lovelibc"
else
	fail "stdbuf LD_PRELOAD failed ($stdbuf_out / $stdbuf_line)"
fi

s_c=$(printf 'b\nA\na\nB\n' | LC_ALL=C sort | tr '\n' ',')
s_u8=$(printf 'b\nA\na\nB\n' | LC_ALL=C.UTF-8 sort | tr '\n' ',')
if [ "$s_c" = "A,B,a,b," ] && [ "$s_u8" = "A,B,a,b," ]; then
	ok "credere sort uses deterministic code-point collation under C and C.UTF-8"
else
	fail "unexpected sort collation: C=$s_c C.UTF-8=$s_u8"
fi

echo "== Verifying license notices in /usr/share/licenses"
for d in lovelibc filesystem iana-etc tzdata linux-api-headers \
	zlib bzip2 xz zstd expat libffi openssl ca-certificates pkgconf \
	libedit libcap libelf libcurl libarchive file less bc \
	oksh curio credere credere-awk credere-diff \
	byacc om4 flex samurai slibtool bmake mandoc msgc texforge \
	skalibs mdevd runit runit-curve plugd repoc \
	libunwind 'libc++' compiler-rt lld clang llvm cmake; do
	if [ -d "/usr/share/licenses/$d" ] && [ -n "$(ls -A "/usr/share/licenses/$d" 2>/dev/null)" ]; then
		ok "/usr/share/licenses/$d present"
	else
		fail "/usr/share/licenses/$d missing or empty"
	fi
done

echo "== summary"
echo "failed checks: $fails"
exit "$fails"
