#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Verify that localhost/curve/kernel-build on Phase 6 satisfies ADR 0021,
# ADR 0023, ADR 0024, ADR 0043 and ADR 0044 (lovelibc + LLVM=1, zero glibc/GCC).
set -eu

fail=0
ok() { printf 'PASS: %s\n' "$*"; }
bad() { printf 'FAIL: %s\n' "$*" >&2; fail=$((fail + 1)); }

[ ! -e /bin/bash ] && [ ! -e /usr/bin/bash ] && ok "bash is absent" || bad "bash is present"
case $(readlink -f /bin/sh) in
*/oksh) ok "/bin/sh resolves to oksh" ;;
*) bad "/bin/sh does not resolve to oksh" ;;
esac

# Verify zero glibc, GCC, or GNU binutils exist in curve/kernel-build.
for p in /usr/bin/ld.bfd /usr/bin/ld.gold /usr/lib/gcc /usr/libexec/gcc \
	/usr/share/bison /usr/include/elfutils /usr/include/bfd.h \
	/usr/include/dis-asm.h /usr/lib/libbfd.so /usr/lib/libopcodes.so \
	/usr/lib/libstdc++.so.6 /usr/lib/libcrypt.so.2 \
	/usr/lib/libreadline.so.8; do
	if [ -e "$p" ] || [ -L "$p" ]; then
		bad "prohibited path present: $p"
	else
		ok "absent: $p"
	fi
done
for p in /usr/lib/libc.so.6 /lib/libc.so.6 /lib64/ld-linux-x86-64.so.2; do
	if [ -L "$p" ] && case $(readlink -f "$p") in */libc.so) true ;; *) false ;; esac; then
		ok "$p -> lovelibc libc.so"
	else
		bad "$p is missing or does not point to lovelibc libc.so"
	fi
done

for bin in /opt/curve/kernel-build/bin/make /opt/curve/kernel-build/libexec/kmod; do
	if llvm-readelf -d "$bin" | grep -qE 'libc\.so\.6|libm\.so\.6|ld-linux-x86-64|libstdc\+\+|libgcc_s'; then
		bad "$bin linked against prohibited glibc/libstdc++"
	elif llvm-readelf -d "$bin" | grep -q '\[libc\.so\]'; then
		ok "$bin linked against lovelibc libc.so"
	else
		bad "$bin missing DT_NEEDED libc.so"
	fi
done

for pair in \
	"make:/opt/curve/kernel-build/bin/make" \
	"bmake:/usr/bin/bmake" \
	"bison:/opt/curve/kernel-build/bin/bison" \
	"byacc:/usr/bin/byacc" \
	"m4:/usr/bin/m4" \
	"rsync:/opt/curve/kernel-build/bin/rsync" \
	"depmod:/opt/curve/kernel-build/bin/depmod" \
	"clang:/usr/bin/clang" \
	"ld.lld:/usr/bin/ld.lld" \
	"llvm-ar:/usr/bin/llvm-ar" \
	"llvm-nm:/usr/bin/llvm-nm" \
	"llvm-objcopy:/usr/bin/llvm-objcopy" \
	"llvm-objdump:/usr/bin/llvm-objdump" \
	"llvm-readelf:/usr/bin/llvm-readelf" \
	"llvm-strip:/usr/bin/llvm-strip"; do
	cmd=${pair%%:*}
	want=${pair#*:}
	got=$(command -v "$cmd" 2>/dev/null || true)
	if [ "$got" = "$want" ]; then
		ok "$cmd resolves to $want"
	else
		bad "$cmd resolves to '$got', expected '$want'"
	fi
done

clang --version | head -n 1 | grep -q "clang version 23\.1\.7" && ok "clang 23.1.7 active" || bad "clang version check failed"
ld.lld --version | grep -q "LLD 23\.1\.7" && ok "ld.lld 23.1.7 active" || bad "ld.lld version check failed"
make --version | head -n 1 | grep -q "GNU Make 4\.4\.1" && ok "isolated GNU Make 4.4.1 active in kernel-build PATH" || bad "isolated make check failed"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cat >"$tmp/g.y" <<'EOF'
%{
int yylex(void);
void yyerror(const char *s);
%}
%token TOK
%%
start: TOK ;
%%
EOF
if bison -o "$tmp/g.tab.c" --defines="$tmp/g.tab.h" -t -l "$tmp/g.y" \
	&& grep -q 'extern YYSTYPE yylval;' "$tmp/g.tab.h"; then
	ok "bison front end over /usr/bin/byacc works"
else
	bad "bison front end test failed"
fi

[ "$fail" -eq 0 ] || exit 1
printf 'curve/kernel-build (Phase 6 lovelibc LLVM=1) check: ALL PASSED\n'
