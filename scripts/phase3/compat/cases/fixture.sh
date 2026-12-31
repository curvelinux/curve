#!/bin/sh
# SPDX-License-Identifier: 0BSD
# builds the fixture in $PWD (run with GNU tools)
printf 'banana 3\napple 10\ncherry 7\napple 2\n' > t.txt
printf 'Hello World\nhello world\nfoo bar baz\n\nlast line\n' > words.txt
: > e.txt
printf 'no newline at end' > nonl.txt
printf '1\n10\n2\n20\n3\n' > num.txt
printf 'a\tb\tc\n1\t2\t3\nx y\tz\n' > tabs.txt
printf 'pkg-1.10\npkg-1.2\npkg-1.9\npkg-2.0\npkg-1.10.1\n' > ver.txt
printf 'b,2,x\na,1,y\nc,3,z\n' > csv.txt
printf 'one\ntwo\nthree\nfour\nfive\nsix\nseven\neight\nnine\nten\n' > ten.txt
printf 'a\nb\nc\n' > abc.txt
printf 'b\nc\nd\n' > bcd.txt
printf 'x\0y\0z\0' > nul.txt
printf 'caf\303\251 na\303\257ve \342\202\254\n\303\251t\303\251\n' > utf8.txt
printf 'int main(void){return 0;}\n#include <stdio.h>\n#define X 1\n' > src.c
mkdir -p d/sub/deep d/empty d/other
printf 'x\n' > d/a.txt; printf 'yy\n' > d/b.c; printf 'zzz\n' > d/sub/c.h; printf 'w\n' > d/sub/deep/d.txt
printf 'k\n' > 'd/sp ace.txt'; printf 'n\n' > 'd/new
line.txt'
chmod 755 d/sub; chmod 600 d/b.c
ln -s a.txt d/lnk; ln -s nowhere d/dangling; ln d/a.txt d/hard
touch -d '2020-01-01 00:00:00' d/a.txt d/b.c d/sub/c.h; touch -d '2021-06-15 12:30:45' d/sub/deep/d.txt 'd/sp ace.txt'
# distinct times for every entry of d, so that sorting by time has no ties
touch -d '2020-01-01 00:00:01' d/b.c
touch -d '2020-01-01 00:00:02' d/sub
touch -d '2020-01-01 00:00:03' d/empty
touch -d '2020-01-01 00:00:04' d/other
touch -h -d '2020-01-01 00:00:05' d/lnk
touch -h -d '2020-01-01 00:00:06' d/dangling
touch -d '2020-01-01 00:00:07' 'd/new
line.txt'
touch -d '2019-12-31 00:00:00' d
touch -d '2020-01-01 00:00:00' t.txt words.txt
printf 'name=value\nfoo=bar\n# comment\n\nkey = spaced value\n' > conf.txt
printf '#!/bin/sh\necho hi\n' > prog.sh; chmod 755 prog.sh
