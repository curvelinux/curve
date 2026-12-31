#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Functional and ABI checks of the Phase 5 build tools and self-hosted LLVM
# 23.1.7 toolchain inside phase5-shadow or phase5 (ADR 0012, ADR 0023,
# ADR 0024, ADR 0042, ADR 0043).
# shellcheck disable=SC2016
set -u

fails=0
fail() { echo "FAIL: $*"; fails=$((fails + 1)); }
ok() { echo "ok: $*"; }
t() {
	d=$1; shift
	if "$@" >/dev/null 2>&1; then ok "$d"; else fail "$d"; fi
}

echo "== Phase 5 toolchain and build tools (PASS=${PASS:-?})"
t "clang 23.1.7 runs" sh -c 'clang --version | head -n 1 | grep -q "clang version 23\.1\.7"'
t "clang++ 23.1.7 runs" sh -c 'clang++ --version | head -n 1 | grep -q "clang version 23\.1\.7"'
t "cc and gcc resolve to clang 23.1.7" sh -c 'cc --version | grep -q "clang version 23\.1\.7" && gcc --version | grep -q "clang version 23\.1\.7"'
t "c++ and g++ resolve to clang++ 23.1.7" sh -c 'c++ --version | grep -q "clang version 23\.1\.7" && g++ --version | grep -q "clang version 23\.1\.7"'
t "c99 and as wrappers run" sh -c 'c99 --version | grep -q "clang version 23\.1\.7" && as --version | grep -q "clang version 23\.1\.7"'
t "ld and ld.lld resolve to LLD 23.1.7" sh -c 'ld --version | grep -q "LLD 23\.1\.7" && ld.lld --version | grep -q "LLD 23\.1\.7"'
t "LLVM binary utilities resolve in PATH" sh -c '
	for u in ar ranlib nm objcopy objdump strip readelf addr2line c++filt strings size; do
		"$u" --version >/dev/null || exit 1
	done
'
t "byacc and yacc run" sh -c 'byacc -V | grep -q "20260126" && yacc -V | grep -q "20260126"'
t "om4 and m4 run" sh -c 'printf "define(X,42)X\n" | om4 | grep -qx 42 && printf "define(X,42)X\n" | m4 | grep -qx 42'
t "flex and lex run" sh -c 'flex --version | grep -q "2\.6\.4" && lex --version | grep -q "2\.6\.4"'
t "samu and ninja run" sh -c 'samu --version | grep -q "^1\." && ninja --version | grep -q "^1\."'
t "slibtool and libtool run" sh -c 'slibtool --version >/dev/null && libtool --version >/dev/null'
t "bmake and make run" sh -c 'bmake -V MAKE_VERSION | grep -q "^2026" && make -V MAKE_VERSION | grep -q "^2026"'
t "cmake 4.5.1, ctest and cpack run" sh -c 'cmake --version | head -n 1 | grep -q "cmake version 4\.5\.1" && ctest --version >/dev/null && cpack --version >/dev/null'
t "repoc license-policy.conf permits BSD-3-Clause-flex" grep -q '^permit.*BSD-3-Clause-flex' /usr/share/repoc/license-policy.conf

echo
echo "== ABI check: zero libstdc++ / libgcc_s DT_NEEDED on LLVM and CMake"
for bin in /usr/bin/clang-23 /usr/bin/ld.lld /usr/bin/cmake /usr/lib/libLLVM.so /usr/lib/libclang-cpp.so /usr/lib/libc++.so.1 /usr/lib/libc++abi.so.1 /usr/lib/libunwind.so.1; do
	if [ ! -e "$bin" ]; then
		fail "missing $bin"
		continue
	fi
	if readelf -d "$bin" | grep -E 'NEEDED.*(libstdc\+\+|libgcc_s)' >/dev/null; then
		fail "$bin has DT_NEEDED on libstdc++ or libgcc_s"
	else
		ok "$bin has no libstdc++ or libgcc_s DT_NEEDED"
	fi
done

echo
echo "== C, assembly, C++20 exception unwinding, and pthread_cancel tests"
TD=$(mktemp -d)

cat >"$TD/add.s" <<'EOF'
.text
.globl asm_add
.type asm_add, @function
asm_add:
	leaq (%rdi,%rsi), %rax
	ret
EOF
cat >"$TD/main.c" <<'EOF'
#include <stdio.h>
extern long asm_add(long a, long b);
int main(void) {
	printf("%ld\n", asm_add(19, 23));
	return 0;
}
EOF
t "as --64 assembles x86_64 object and cc links executable" sh -c "
	as --64 -o '$TD/add.o' '$TD/add.s' &&
	cc -O2 '$TD/main.c' '$TD/add.o' -o '$TD/cprog' &&
	[ \"\$('$TD/cprog')\" = 42 ]
"

cat >"$TD/cpp.cpp" <<'EOF'
#include <filesystem>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>
int main() {
	try {
		std::vector<std::string> v{"curve", "llvm", "ok"};
		if (std::filesystem::exists("/usr")) {
			throw std::runtime_error(v[0] + "-" + v[1] + "-" + v[2]);
		}
	} catch (const std::exception &e) {
		std::cout << e.what() << "\n";
		return 0;
	}
	return 1;
}
EOF
t "c++ compiles C++20 with libc++/libunwind and unwinds exceptions" sh -c "
	c++ -std=c++20 -O2 '$TD/cpp.cpp' -o '$TD/cppprog' &&
	[ \"\$('$TD/cppprog')\" = curve-llvm-ok ] &&
	readelf -d '$TD/cppprog' | grep -q 'libc++.so.1' &&
	! readelf -d '$TD/cppprog' | grep -E -q 'libstdc\+\+|libgcc_s'
"

cat >"$TD/pt.c" <<'EOF'
#include <pthread.h>
#include <stdio.h>
#include <unistd.h>
static volatile int cleaned = 0;
static pthread_mutex_t mtx = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t cnd = PTHREAD_COND_INITIALIZER;
static int ready = 0;
static void cleanup(void *arg) { (void)arg; cleaned = 1; }
static void *worker(void *arg) {
	(void)arg;
	pthread_cleanup_push(cleanup, NULL);
	pthread_mutex_lock(&mtx);
	ready = 1;
	pthread_cond_signal(&cnd);
	while (1) pthread_cond_wait(&cnd, &mtx);
	pthread_cleanup_pop(0);
	return NULL;
}
int main(void) {
	pthread_t th;
	if (pthread_create(&th, NULL, worker, NULL) != 0) return 1;
	pthread_mutex_lock(&mtx);
	while (!ready) pthread_cond_wait(&cnd, &mtx);
	pthread_mutex_unlock(&mtx);
	pthread_cancel(th);
	void *res = NULL;
	pthread_join(th, &res);
	if (res == PTHREAD_CANCELED && cleaned == 1) {
		puts("cancel-ok");
		return 0;
	}
	return 1;
}
EOF
t "pthread_cancel() forced unwinding succeeds" sh -c "
	cc -O2 -pthread '$TD/pt.c' -o '$TD/pt' &&
	[ \"\$('$TD/pt')\" = cancel-ok ]
"

echo
echo "== Build-system pipeline checks (bmake, cmake+samurai, slibtool, iproute2+libelf)"
mkdir -p "$TD/cm" "$TD/mk" "$TD/lt"
cat >"$TD/mk/Makefile" <<'EOF'
PROG_OUT = out.txt
all: $(PROG_OUT)
$(PROG_OUT):
	@printf 'bmake-pipeline-ok\n' > $@
EOF
t "bmake builds Makefile target" sh -c "make -C '$TD/mk' && [ \"\$(cat '$TD/mk/out.txt')\" = bmake-pipeline-ok ]"

cat >"$TD/cm/CMakeLists.txt" <<'EOF'
cmake_minimum_required(VERSION 3.20)
project(p5cm LANGUAGES C CXX)
add_executable(app app.cpp)
EOF
cat >"$TD/cm/app.cpp" <<'EOF'
#include <cstdio>
int main() { std::puts("cmake-samu-ok"); return 0; }
EOF
t "cmake -G Ninja + samurai configures and builds C++ target" sh -c "
	cmake -S '$TD/cm' -B '$TD/cm/b' -G Ninja &&
	ninja -C '$TD/cm/b' &&
	[ \"\$('$TD/cm/b/app')\" = cmake-samu-ok ]
"

cat >"$TD/lt/foo.c" <<'EOF'
int curve_twice(int x) { return x * 2; }
EOF
cat >"$TD/lt/use.c" <<'EOF'
#include <stdio.h>
int curve_twice(int x);
int main(void) { printf("%d\n", curve_twice(21)); return 0; }
EOF
t "slibtool builds shared library and links client" sh -c "
	cd '$TD/lt' &&
	slibtool --mode=compile --tag=CC cc -O2 -c foo.c -o foo.lo &&
	slibtool --mode=link --tag=CC cc -O2 foo.lo -rpath /usr/lib -o libfoo.la &&
	slibtool --mode=compile --tag=CC cc -O2 -c use.c -o use.lo &&
	slibtool --mode=link --tag=CC cc -O2 use.lo libfoo.la -o use &&
	LD_LIBRARY_PATH='$TD/lt/.libs' ./use | grep -qx 42
"

t "/usr/sbin/ip runs against elftoolchain libelf without ELFUTILS_1.0" sh -c '
	/usr/sbin/ip -V | grep -q "iproute2" &&
	! readelf --version-info /usr/sbin/ip 2>/dev/null | grep -q "ELFUTILS_"
'

rm -rf "$TD"

echo
echo "== License notices in /usr/share/licenses"
for p in byacc om4 flex samurai slibtool bmake libelf cmake libunwind 'libc++' compiler-rt lld clang llvm; do
	if [ -d "/usr/share/licenses/$p" ] && [ -n "$(ls -A "/usr/share/licenses/$p" 2>/dev/null)" ]; then
		ok "/usr/share/licenses/$p present"
	else
		fail "/usr/share/licenses/$p missing or empty"
	fi
done

case ${PASS:-} in
shadow)
	[ -x /usr/bin/gcc ] && [ ! -L /usr/bin/gcc ] && ok "shadow: /usr/bin/gcc still present for tripwire" || fail "shadow: /usr/bin/gcc overwritten"
	[ -x /usr/bin/bison ] && ok "shadow: /usr/bin/bison still present for tripwire" || fail "shadow: /usr/bin/bison missing"
	;;
removal)
	[ -L /usr/bin/gcc ] && [ "$(readlink /usr/bin/gcc)" = clang ] && ok "removal: /usr/bin/gcc -> clang" || fail "removal: /usr/bin/gcc is not -> clang"
	[ -L /usr/lib/libgcc_s.so.1 ] && [ "$(readlink /usr/lib/libgcc_s.so.1)" = libunwind.so.1 ] && ok "removal: /usr/lib/libgcc_s.so.1 -> libunwind.so.1" || fail "removal: /usr/lib/libgcc_s.so.1 shim missing"
	;;
esac

echo "== summary"
echo "failed checks: $fails"
exit "$fails"
