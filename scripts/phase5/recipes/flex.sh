#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Permissive flex 2.6.4 build (--disable-nls --disable-static, src/gettext.h
# replaced by msgc's 0BSD gettext.h; ADR 0024, ADR 0043).
# doc/Makefile.in uses GNU make's "| $(FLEX)" order-only syntax for the
# pre-built flex.1 manual page, and tests/Makefile.in uses GNU make
# $(foreach)/$(addsuffix); drop the order-only token for bmake and verify
# stage-2 self-regeneration, C+byacc parsing, and C++ yyFlexLexer scanning.
# shellcheck disable=SC2034
src=lfs
tarball=flex-2.6.4.tar.gz
dir=flex-2.6.4
phases="prepare configure build check install"

prepare() {
	gh=/usr/share/msgc/gettext.h
	[ -f "$gh" ] || gh=/opt/curve/share/msgc/gettext.h
	find . -name gettext.h | while IFS= read -r f; do
		cp -f "$gh" "$f"
	done
	sed -i 's/ | \$(FLEX)//' doc/Makefile.in
	touch doc/flex.1
}
configure() {
	M4=/usr/bin/om4 ./configure --prefix=/usr --docdir=/usr/share/doc/flex-2.6.4 \
		--disable-static --disable-nls
}
build() {
	make -j"$JOBS"
}
check() {
	td=$(mktemp -d)
	# 1. Stage-2 self-regeneration of flex's own scanner (exercises om4 -P).
	./src/flex -o "$td/stage2scan.c" ./src/scan.l
	cmp -s ./src/stage1scan.c "$td/stage2scan.c"

	# 2. Reentrant C scanner paired with a byacc -d parser.
	cat >"$td/calc.y" <<'EOF'
%{
#include <stdio.h>
int yylex(void);
void yyerror(const char *s) { fprintf(stderr, "%s\n", s); }
int result = 0;
%}
%token NUM
%%
expr: NUM '+' NUM { result = $1 + $3; } ;
%%
int main(void) {
	if (yyparse() != 0) return 1;
	printf("%d\n", result);
	return 0;
}
EOF
	cat >"$td/calc.l" <<'EOF'
%option noyywrap nounput noinput
%{
#include <stdlib.h>
#include "y.tab.h"
%}
%%
[0-9]+  { yylval = atoi(yytext); return NUM; }
"+"     { return '+'; }
[ \t\n] { }
%%
EOF
	yacc -d -o "$td/y.tab.c" "$td/calc.y"
	./src/flex -o "$td/lex.yy.c" "$td/calc.l"
	cc -O2 -I"$td" -I./src "$td/y.tab.c" "$td/lex.yy.c" -o "$td/calc"
	[ "$(printf '19 + 23\n' | "$td/calc")" = "42" ]

	# 3. C++ yyFlexLexer scanner compiled with c++ (libc++ / libunwind).
	cat >"$td/cxx.l" <<'EOF'
%option c++ noyywrap
%{
#include <iostream>
int words = 0;
%}
%%
[a-z]+  { ++words; }
[ \t\n] { }
.       { }
%%
int main() {
	FlexLexer *sc = new yyFlexLexer;
	while (sc->yylex() != 0) {}
	delete sc;
	std::cout << words << "\n";
	return 0;
}
EOF
	./src/flex -+ -o "$td/cxx.cc" "$td/cxx.l"
	c++ -O2 -I./src "$td/cxx.cc" -o "$td/cxx"
	[ "$(printf 'curve flex clang ok\n' | "$td/cxx")" = "4" ]
	rm -rf "$td"
}
install() {
	make install DESTDIR=/work/dest
	rm -f /work/dest/usr/lib/libfl.la
}
