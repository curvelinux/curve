#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Verify that all 13 copyleft build-system and compiler packages removed in
# Phase 5 are absent from curve/base:phase5, that canonical /usr/bin and
# /usr/lib links belong to the permissive replacements, and that every ELF
# binary and shared library in the image resolves all dynamic dependencies with
# zero references to removed GNU libraries (ADR 0012, ADR 0023, ADR 0024,
# ADR 0042, ADR 0043).
# shellcheck disable=SC2015
set -u

P=${1:-/phase5}
fails=0
fail() { echo "FAIL: $*"; fails=$((fails + 1)); }
ok() { echo "ok: $*"; }

PACKAGES="bison gettext m4 ninja libtool make libelf binutils gcc gmp mpfr mpc gperf"

# Paths legitimately owned by Phase 5 replacements, glibc or Phase 1 msgc:
is_replaced_path() {
	case $1 in
	/usr/share/info/dir) return 0 ;;
	/usr/include/libintl.h) return 0 ;;
	/usr/bin/gettext|/usr/bin/msgfmt|/usr/bin/msgmerge|/usr/bin/xgettext) return 0 ;;
	/usr/bin/cc|/usr/bin/gcc|/usr/bin/c++|/usr/bin/g++|/usr/bin/cpp|/usr/bin/as|/usr/bin/c99) return 0 ;;
	/usr/bin/ld|/usr/bin/ar|/usr/bin/ranlib|/usr/bin/nm|/usr/bin/objcopy|/usr/bin/objdump) return 0 ;;
	/usr/bin/strip|/usr/bin/readelf|/usr/bin/addr2line|/usr/bin/c++filt|/usr/bin/strings|/usr/bin/size) return 0 ;;
	/usr/bin/yacc|/usr/bin/m4|/usr/bin/ninja|/usr/bin/libtool|/usr/bin/make) return 0 ;;
	/usr/lib/libgcc_s.so|/usr/lib/libgcc_s.so.1) return 0 ;;
	/usr/lib/libelf.so|/usr/lib/libelf.so.1|/usr/lib/pkgconfig/libelf.pc|/usr/include/libelf.h|/usr/include/gelf.h) return 0 ;;
	/usr/include/unwind.h) return 0 ;;
	esac
	return 1
}

echo "== Manifest removal checks (13 packages)"
for pkg in $PACKAGES; do
	mf="$P/manifests/$pkg.files"
	if [ ! -f "$mf" ]; then
		fail "missing manifest $mf"
		continue
	fi
	left=0
	while IFS= read -r p; do
		case $p in ''|"d "*) continue ;; esac
		is_replaced_path "$p" && continue
		if [ -e "$p" ] || [ -L "$p" ]; then
			echo "  leftover ($pkg): $p"
			left=$((left + 1))
		fi
	done <"$mf"
	if [ "$left" -eq 0 ]; then
		ok "$pkg: 0 unreplaced files remain"
	else
		fail "$pkg: $left unreplaced files remain"
		fails=$((fails + left - 1))
	fi
done

echo
echo "== Prohibited GNU toolchain binaries, directories and libraries"
for gone in \
	/usr/bin/bison \
	/usr/bin/libtoolize \
	/usr/bin/gperf \
	/usr/bin/ld.bfd \
	/usr/bin/ld.gold \
	/usr/bin/dwp \
	/usr/bin/elfedit \
	/usr/bin/gprof \
	/usr/bin/gprofng \
	/usr/bin/lto-dump \
	/usr/lib/gcc \
	/usr/libexec/gcc \
	/usr/lib/bfd-plugins \
	/usr/lib/gprofng \
	/usr/include/elfutils \
	/usr/include/bfd.h \
	/usr/include/dis-asm.h \
	/usr/include/gmp.h \
	/usr/include/mpfr.h \
	/usr/include/mpc.h \
	/usr/include/ltdl.h \
	/usr/include/textstyle.h \
	/usr/include/autosprintf.h \
	/usr/include/gettext-po.h \
	/usr/lib/preloadable_libintl.so; do
	if [ -e "$gone" ] || [ -L "$gone" ]; then
		fail "$gone still exists"
	else
		ok "$gone is gone"
	fi
done

for pat in \
	'libstdc++.so*' \
	'libbfd*' \
	'libopcodes*' \
	'libctf*' \
	'libsframe*' \
	'libtextstyle*' \
	'libgettext*' \
	'libasprintf*' \
	'libltdl*' \
	'libgmp*' \
	'libmpfr*' \
	'libmpc*' \
	'libgomp*' \
	'libatomic*' \
	'libquadmath*' \
	'libitm*' \
	'liblsan*' \
	'libtsan*' \
	'libubsan*' \
	'libasan*' \
	'libhwasan*' \
	'libncurses++w*'; do
	hit=$(find /usr/lib -maxdepth 2 -name "$pat" 2>/dev/null | head -n 5)
	if [ -n "$hit" ]; then
		echo "$hit"
		fail "/usr/lib still matches $pat"
	else
		ok "/usr/lib has no $pat"
	fi
done

echo
echo "== Canonical /usr/bin and /usr/lib compatibility links"
for pair in \
	"cc:clang" "gcc:clang" "c++:clang++" "g++:clang++" "cpp:clang-cpp" \
	"ld:ld.lld" "ar:llvm-ar" "ranlib:llvm-ranlib" "nm:llvm-nm" \
	"objcopy:llvm-objcopy" "objdump:llvm-objdump" "strip:llvm-strip" \
	"readelf:llvm-readelf" "addr2line:llvm-addr2line" "c++filt:llvm-cxxfilt" \
	"strings:llvm-strings" "size:llvm-size" \
	"m4:om4" "ninja:samu" "libtool:slibtool" "make:bmake"; do
	n=${pair%%:*}
	tg=${pair#*:}
	if [ -L "/usr/bin/$n" ] && [ "$(readlink "/usr/bin/$n")" = "$tg" ]; then
		ok "/usr/bin/$n -> $tg"
	else
		fail "/usr/bin/$n is not -> $tg"
	fi
done
[ -x /usr/bin/yacc ] && [ ! -L /usr/bin/yacc ] && [ -L /usr/bin/byacc ] && [ "$(readlink /usr/bin/byacc)" = yacc ] && ok "/usr/bin/yacc is byacc binary and /usr/bin/byacc -> yacc" || fail "/usr/bin/yacc / /usr/bin/byacc layout invalid"
[ -f /usr/bin/as ] && [ ! -L /usr/bin/as ] && grep -q 'clang -c -x assembler' /usr/bin/as && ok "/usr/bin/as is 0BSD clang wrapper" || fail "/usr/bin/as wrapper invalid"
[ -f /usr/bin/c99 ] && [ ! -L /usr/bin/c99 ] && grep -q 'clang -std=c99' /usr/bin/c99 && ok "/usr/bin/c99 is 0BSD clang wrapper" || fail "/usr/bin/c99 wrapper invalid"
[ -L /usr/lib/libgcc_s.so.1 ] && [ "$(readlink /usr/lib/libgcc_s.so.1)" = libunwind.so.1 ] && ok "/usr/lib/libgcc_s.so.1 -> libunwind.so.1" || fail "/usr/lib/libgcc_s.so.1 shim invalid"
[ -f /usr/lib/libgcc_s.so ] && grep -qx 'INPUT(-lunwind)' /usr/lib/libgcc_s.so && ok "/usr/lib/libgcc_s.so is INPUT(-lunwind)" || fail "/usr/lib/libgcc_s.so linker script invalid"

echo
echo "== Full-image ELF dynamic dependency and forbidden-soname scan"
elf=$(printf '\177ELF')
find /usr /opt -xdev -type f \( -perm -u+x -o -name '*.so' -o -name '*.so.*' \) 2>/dev/null | while IFS= read -r f; do
	[ "$(head -c 4 "$f" 2>/dev/null)" = "$elf" ] || continue
	echo "$f"
done >/tmp/p5-elf.list
nelf=$(wc -l </tmp/p5-elf.list | tr -d ' ')
miss=0
badneed=0
while IFS= read -r f; do
	out=$(ldd "$f" 2>&1) || :
	case $out in
	*"not found"*)
		echo "missing library: $f"
		printf '%s\n' "$out" | grep 'not found'
		miss=$((miss + 1))
		;;
	esac
	if readelf -d "$f" 2>/dev/null | grep -E 'NEEDED.*(libstdc\+\+|libbfd|libopcodes|libctf|libsframe|libtextstyle|libgettext|libasprintf|libltdl|libgmp|libmpfr|libmpc)' >/dev/null; then
		echo "forbidden NEEDED in $f:"
		readelf -d "$f" | grep -E 'NEEDED'
		badneed=$((badneed + 1))
	fi
done </tmp/p5-elf.list
echo "ELF files scanned: $nelf, missing libs: $miss, forbidden NEEDED: $badneed"
[ "$miss" -eq 0 ] && ok "all $nelf ELF files resolve dynamic libraries" || fails=$((fails + miss))
[ "$badneed" -eq 0 ] && ok "0 ELF files reference removed GNU libraries" || fails=$((fails + badneed))
rm -f /tmp/p5-elf.list

echo
echo "== Dangling symlinks under /usr and /opt"
dang=$(find /usr /opt -xdev -xtype l 2>/dev/null | sort)
if [ -z "$dang" ]; then
	ok "0 dangling symlinks under /usr and /opt"
else
	printf '%s\n' "$dang"
	fail "dangling symlinks found under /usr or /opt"
fi

echo "== summary"
echo "failed checks: $fails"
exit "$fails"
