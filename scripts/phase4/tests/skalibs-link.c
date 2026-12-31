/* SPDX-License-Identifier: 0BSD */
/*
 * Link test for the staged skalibs: include headers from the stage, link
 * libskarnet.a, and run a few functions whose results are known.
 *
 *   cc -I STAGE/usr/include -o skalibs-link skalibs-link.c \
 *      -L STAGE/usr/lib/skalibs -lskarnet
 */
#include <skalibs/stralloc.h>
#include <skalibs/buffer.h>
#include <skalibs/uint64.h>
#include <skalibs/fmtscan.h>
#include <skalibs/tai.h>
#include <skalibs/djbunix.h>
#include <skalibs/strerr.h>
#include <skalibs/types.h>
#include <skalibs/bytestr.h>
#include <skalibs/cdb.h>
#include <skalibs/env.h>
#include <string.h>
#include <stdio.h>

int main(void)
{
	int bad = 0;
	char fmt[UINT64_FMT];
	uint64_t n = 0;
	stralloc sa = STRALLOC_ZERO;
	tai t;

	/* number formatting and scanning */
	fmt[uint64_fmt(fmt, 1234567890123ULL)] = 0;
	if (strcmp(fmt, "1234567890123")) { puts("FAIL uint64_fmt"); bad++; }
	if (uint64_scan("987654321", &n) != 9 || n != 987654321ULL) { puts("FAIL uint64_scan"); bad++; }

	/* stralloc */
	if (!stralloc_catb(&sa, "abc", 3) || !stralloc_cats(&sa, "def") || sa.len != 6 || memcmp(sa.s, "abcdef", 6)) {
		puts("FAIL stralloc");
		bad++;
	}
	stralloc_free(&sa);

	/* strings */
	if (str_len("hello") != 5 || str_diff("a", "b") >= 0 || !str_start("foobar", "foo")) { puts("FAIL bytestr"); bad++; }

	/* time: the clock is after 2020 */
	tai_now(&t);
	if (tai_sec(&t) < 4611686018427387914ULL + 1577836800ULL) { puts("FAIL tai_now"); bad++; }

	puts(bad ? "skalibs link test: FAILED" : "skalibs link test: ok");
	return bad;
}
