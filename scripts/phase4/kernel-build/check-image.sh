#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Verify that localhost/curve/kernel-build satisfies ADR 0021 and ADR 0023.
# Runs inside a container of localhost/curve/kernel-build.
set -eu

fail=0
ok() { printf 'PASS: %s\n' "$*"; }
bad() { printf 'FAIL: %s\n' "$*" >&2; fail=$((fail + 1)); }

# 1. /bin/sh is oksh; bash is absent (ADR 0023 fallback not installed).
if [ ! -e /bin/bash ] && [ ! -e /usr/bin/bash ]; then
	ok "bash is not installed"
else
	bad "bash is present in curve/kernel-build"
fi
case $(readlink -f /bin/sh) in
*/oksh) ok "/bin/sh resolves to oksh" ;;
*) bad "/bin/sh does not resolve to oksh ($(readlink -f /bin/sh))" ;;
esac

# 2. GNU bison, GNU m4, elfutils, and binutils bfd.h / dis-asm.h are absent.
for p in /usr/share/bison /usr/lib/liby.a /usr/include/elfutils \
	/usr/include/bfd.h /usr/include/dis-asm.h \
	/usr/lib/libopcodes.so /usr/lib/libopcodes.a \
	/usr/lib/libbfd.so /usr/lib/libbfd.a; do
	if [ -e "$p" ] || [ -L "$p" ]; then
		bad "prohibited path present: $p"
	else
		ok "absent: $p"
	fi
done
if ls /usr/lib/libelf-0.* >/dev/null 2>&1; then
	bad "elfutils libelf shared object still present"
else
	ok "elfutils libelf shared object absent"
fi

# 3. Permitted replacements are active in PATH.
for pair in \
	"bison:/opt/curve/kernel-build/bin/bison" \
	"byacc:/opt/curve/kernel-build/bin/byacc" \
	"m4:/opt/curve/kernel-build/bin/m4" \
	"rsync:/opt/curve/kernel-build/bin/rsync" \
	"depmod:/opt/curve/kernel-build/bin/depmod"; do
	cmd=${pair%%:*}
	want=${pair#*:}
	got=$(command -v "$cmd" 2>/dev/null || true)
	if [ "$got" = "$want" ]; then
		ok "$cmd resolves to $want"
	else
		bad "$cmd resolves to '$got', expected '$want'"
	fi
done

# 4. Module tools other than depmod remain provided by curio.
for cmd in modprobe insmod rmmod lsmod modinfo; do
	got=$(readlink -f "$(command -v "$cmd")")
	if [ "$got" = "/opt/curve/bin/curio" ]; then
		ok "$cmd resolves to curio"
	else
		bad "$cmd resolves to $got, expected /opt/curve/bin/curio"
	fi
done

# 5. OpenBSD m4 works with flex (-P) and rejects GNU --gnu.
if printf 'define(X,42)X\n' | m4 | grep -qx '42'; then
	ok "OpenBSD m4 macro expansion works"
else
	bad "OpenBSD m4 macro expansion failed"
fi
if m4 --gnu </dev/null >/dev/null 2>&1; then
	bad "m4 accepted --gnu (GNU m4 still present?)"
else
	ok "m4 rejects --gnu (unpatched OpenBSD m4)"
fi

# 6. byacc behind bison front end compiles a union-less grammar and appends yylval.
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
	ok "bison front end over byacc generates parser and yylval header declaration"
else
	bad "bison front end test failed"
fi

# 7. elftoolchain libelf compiles and gelf_update_symshndx accepts NULL xndxdata.
cat >"$tmp/elftest.c" <<'EOF'
#include <fcntl.h>
#include <gelf.h>
#include <libelf.h>
#include <stdio.h>
#include <unistd.h>
int main(int argc, char **argv) {
	if (elf_version(EV_CURRENT) == EV_NONE) return 1;
	int fd = open(argv[1], O_RDWR);
	if (fd < 0) return 2;
	Elf *e = elf_begin(fd, ELF_C_RDWR, NULL);
	if (!e) return 3;
	Elf_Scn *scn = NULL;
	int checked = 0;
	while ((scn = elf_nextscn(e, scn)) != NULL) {
		GElf_Shdr sh;
		if (!gelf_getshdr(scn, &sh)) return 4;
		if (sh.sh_type == SHT_SYMTAB) {
			Elf_Data *d = elf_getdata(scn, NULL);
			GElf_Sym sym;
			if (!d || !gelf_getsymshndx(d, NULL, 0, &sym, NULL)) return 5;
			if (!gelf_update_symshndx(d, NULL, 0, &sym, 0)) return 6;
			checked = 1;
			break;
		}
	}
	elf_end(e);
	close(fd);
	return checked ? 0 : 7;
}
EOF
cc -O2 "$tmp/elftest.c" -c -o "$tmp/sample.o"
# shellcheck disable=SC2046 # pkg-config flags are deliberately word-split
if cc -O2 "$tmp/elftest.c" $(pkg-config --cflags --libs libelf) -o "$tmp/elftest" \
	&& "$tmp/elftest" "$tmp/sample.o"; then
	ok "elftoolchain libelf links and gelf_update_symshndx accepts NULL xndxdata"
else
	bad "elftoolchain libelf NULL xndxdata test failed"
fi

# 8. ADR 0021 rsync script accepts exact kernel form and rejects all others.
mkdir -p "$tmp/src/usr/include/linux" "$tmp/src/usr/include/empty" "$tmp/dest/usr"
printf '/* hdr */\n' >"$tmp/src/usr/include/linux/types.h"
printf 'ignored\n' >"$tmp/src/usr/include/linux/Makefile"
printf 'ignored\n' >"$tmp/src/usr/include/empty/README"
if (cd "$tmp/src" && rsync -mrl --include='*/' --include='*\.h' --exclude='*' usr/include "$tmp/dest/usr") \
	&& [ -f "$tmp/dest/usr/include/linux/types.h" ] \
	&& [ ! -e "$tmp/dest/usr/include/linux/Makefile" ] \
	&& [ ! -e "$tmp/dest/usr/include/empty" ]; then
	ok "ADR 0021 rsync script copies *.h and prunes non-header directories"
else
	bad "ADR 0021 rsync script valid invocation failed"
fi
if rsync -a "$tmp/src" "$tmp/dest2" >/dev/null 2>&1; then
	bad "ADR 0021 rsync script accepted -a"
else
	ok "ADR 0021 rsync script rejects non-headers_install flags"
fi

[ "$fail" -eq 0 ] || exit 1
printf 'curve/kernel-build check: ALL PASSED\n'
