# SPDX-License-Identifier: 0BSD
# tool ::: label ::: code (stdout + exit status compared with GNU)
sed ::: s-basic ::: sed 's/apple/APPLE/' t.txt
sed ::: s-global ::: echo aaa | sed 's/a/b/g'
sed ::: s-nth ::: echo aaaa | sed 's/a/b/2'
sed ::: s-nth-g ::: echo aaaa | sed 's/a/b/2g'
sed ::: s-amp ::: echo hello | sed 's/l\+/[&]/'
sed ::: s-backref ::: echo 'ab cd' | sed 's/\(a\)\(b\)/\2\1/'
sed ::: s-ere-backref ::: echo 'ab cd' | sed -E 's/(a)(b)/\2\1/'
sed ::: s-flag-i ::: echo Hello | sed 's/hello/X/I'
sed ::: s-flag-p ::: echo hi | sed -n 's/hi/yo/p'
sed ::: s-flag-w ::: echo hi | sed -n 's/hi/yo/w out.txt'; cat out.txt
sed ::: s-flag-e ::: echo 'echo x' | sed 's/x/y/e'
sed ::: s-delim-pipe ::: echo /usr/bin | sed 's|/usr|/opt|'
sed ::: s-newline-repl ::: echo 'a b' | sed 's/ /\n/'
sed ::: s-newline-literal ::: echo 'a b' | sed 's/ /\
/'
sed ::: s-case-U ::: echo hello | sed 's/.*/\U&/'
sed ::: s-case-u ::: echo hello | sed 's/\w\+/\u&/'
sed ::: s-case-L-E ::: echo HELLO WORLD | sed 's/\(.*\) \(.*\)/\L\1\E \2/'
sed ::: s-empty-regex ::: echo abc | sed '/b/s//X/'
sed ::: s-M-flag ::: printf 'a\nb\n' | sed 'N;s/^b/X/M'
sed ::: n-flag ::: sed -n '2p' t.txt
sed ::: addr-range ::: sed -n '2,3p' t.txt
sed ::: addr-last ::: sed -n '$p' t.txt
sed ::: addr-step ::: sed -n '1~2p' ten.txt
sed ::: addr-plus ::: sed -n '3,+2p' ten.txt
sed ::: addr-tilde-mult ::: sed -n '2,~4p' ten.txt
sed ::: addr-regex ::: sed -n '/^a/p' t.txt
sed ::: addr-regex-range ::: sed -n '/two/,/four/p' ten.txt
sed ::: addr-regex-I ::: sed -n '/HELLO/Ip' words.txt
sed ::: addr-0-regex ::: sed '0,/apple/s//X/' t.txt
sed ::: addr-neg ::: sed -n '2!p' t.txt
sed ::: addr-neg-range ::: sed '2,3!d' t.txt
sed ::: cmd-d ::: sed '1d' t.txt
sed ::: cmd-D ::: printf 'a\nb\nc\n' | sed 'N;P;D'
sed ::: cmd-i-text ::: sed '2i\inserted' t.txt
sed ::: cmd-i-oneliner ::: sed '2i inserted' t.txt
sed ::: cmd-a-text ::: sed '2a appended' t.txt
sed ::: cmd-c ::: sed '2c changed' t.txt
sed ::: cmd-c-range ::: sed '2,3c changed' t.txt
sed ::: cmd-y ::: echo hello | sed 'y/el/ip/'
sed ::: cmd-eq ::: sed -n '$=' t.txt
sed ::: cmd-l ::: printf 'a\tb\\\n' | sed -n l
sed ::: cmd-l-wrap ::: printf '%080d\n' 0 | sed -n 'l'
sed ::: cmd-l-n ::: printf '%080d\n' 0 | sed -n 'l 20'
sed ::: cmd-q ::: sed 2q t.txt
sed ::: cmd-q-exit ::: sed 2q5 t.txt; echo rc=$?
sed ::: cmd-Q ::: sed 2Q t.txt
sed ::: cmd-r ::: sed '1r abc.txt' t.txt
sed ::: cmd-R ::: sed 'R abc.txt' t.txt
sed ::: cmd-w ::: sed -n '/apple/w out.txt' t.txt; cat out.txt
sed ::: cmd-w-stdout ::: sed -n '1w /dev/stdout' t.txt
sed ::: cmd-h-g ::: sed -n '1h;2{x;p;x;p}' t.txt
sed ::: cmd-H-x-tac ::: sed -n '1!G;h;$p' t.txt
sed ::: cmd-G ::: sed G abc.txt
sed ::: cmd-N-join ::: sed 'N;s/\n/+/' ten.txt
sed ::: cmd-N-last-gnu ::: printf 'a\nb\nc\n' | sed 'N;s/\n/+/'
sed ::: cmd-n ::: sed 'n;d' ten.txt
sed ::: cmd-z ::: printf 'a\nb\n' | sed 'z'
sed ::: cmd-e ::: echo x | sed '1e echo hi'
sed ::: cmd-F ::: sed -n '1F' t.txt
sed ::: cmd-brace ::: sed -n '/apple/{p;p}' t.txt
sed ::: cmd-brace-nest ::: sed -n '1,3{/a/{p}}' t.txt
sed ::: branch-t ::: echo aaa | sed ':a;s/a/b/;ta'
sed ::: branch-T ::: printf 'ax\nb\n' | sed 's/a/Y/;Tend;s/$/!/;:end'
sed ::: branch-b ::: sed -n '/x/b;p' t.txt
sed ::: branch-label-space ::: echo abc | sed -e ':l' -e 's/a/x/;tl'
sed ::: multi-e ::: sed -e 1d -e 2d t.txt
sed ::: script-semicolons ::: sed '1d;2d;$d' t.txt
sed ::: f-script ::: printf 's/a/A/\n2d\n' > s.sed; sed -f s.sed t.txt
sed ::: f-script-comments ::: printf '# c\ns/a/A/ # tail\n' > s.sed; sed -f s.sed t.txt
sed ::: f-script-a-text ::: printf '1a\\\nline1\\\nline2\n' > s.sed; sed -f s.sed t.txt
sed ::: f-stdin-script ::: printf 's/a/A/\n' | sed -f - t.txt
sed ::: shebang-script ::: printf '#!/bin/sed -f\ns/a/A/\n' > s.sed; sed -f s.sed t.txt
sed ::: s-flag ::: printf '#n\n1p\n' > s.sed; sed -f s.sed t.txt
sed ::: n-first-line ::: sed '#n
1p' t.txt
sed ::: i-inplace ::: cp t.txt x.txt; sed -i 's/apple/X/' x.txt; cat x.txt
sed ::: i-inplace-bak ::: cp t.txt x.txt; sed -i.bak 's/apple/X/' x.txt; cat x.txt x.txt.bak
sed ::: i-inplace-bak-star ::: cp t.txt x.txt; sed -i'orig_*' 's/apple/X/' x.txt; ls | grep orig_ ; cat orig_x.txt
sed ::: i-inplace-multi ::: cp t.txt x.txt; cp t.txt y.txt; sed -i 1d x.txt y.txt; cat x.txt y.txt
sed ::: i-inplace-n-p ::: cp t.txt x.txt; sed -n -i 2p x.txt; cat x.txt
sed ::: i-inplace-long ::: cp t.txt x.txt; sed --in-place 1d x.txt; cat x.txt
sed ::: i-inplace-follow ::: cp t.txt real.txt; ln -s real.txt ln.txt; sed -i --follow-symlinks 1d ln.txt; ls -l ln.txt | cut -c1; cat real.txt
sed ::: i-inplace-nosymlink ::: cp t.txt real.txt; ln -s real.txt ln.txt; sed -i 1d ln.txt; ls -l ln.txt | cut -c1; cat real.txt
sed ::: i-inplace-perm ::: cp t.txt x.txt; chmod 640 x.txt; sed -i 1d x.txt; stat -c %a x.txt
sed ::: i-w-separate ::: cp t.txt x.txt; cp t.txt y.txt; sed -s -n '$p' x.txt y.txt
sed ::: s-separate-line ::: sed -s -n '1p;$=' t.txt abc.txt
sed ::: E-ext ::: echo 'foo123' | sed -E 's/[a-z]+([0-9]+)/\1/'
sed ::: r-ext ::: echo 'foo123' | sed -r 's/[a-z]+([0-9]+)/\1/'
sed ::: regexp-extended-long ::: echo 'foo123' | sed --regexp-extended 's/[a-z]+([0-9]+)/\1/'
sed ::: ere-alt ::: echo 'cat dog' | sed -E 's/cat|dog/X/g'
sed ::: ere-interval ::: echo 'aaaa' | sed -E 's/a{2,3}/X/'
sed ::: ere-opt ::: echo 'color colour' | sed -E 's/colou?r/X/g'
sed ::: bre-plus ::: echo 'aaa b' | sed 's/a\+/X/'
sed ::: bre-qmark ::: echo 'color colour' | sed 's/colou\?r/X/g'
sed ::: bre-alt ::: echo 'cat dog' | sed 's/cat\|dog/X/g'
sed ::: bre-interval ::: echo 'aaaa' | sed 's/a\{2,3\}/X/'
sed ::: bre-wordb ::: echo 'cat concat' | sed 's/\bcat\b/X/g'
sed ::: bre-word-start-end ::: echo 'cat concat' | sed 's/\<cat\>/X/g'
sed ::: bre-w ::: echo 'foo_1 bar-2' | sed 's/\w\+/X/g'
sed ::: bre-W ::: echo 'foo_1 bar-2' | sed 's/\W/X/g'
sed ::: bre-s ::: printf 'a \tb\n' | sed 's/\s\+/_/g'
sed ::: bre-S ::: echo 'a b' | sed 's/\S/X/g'
sed ::: bre-B ::: echo 'cat concat' | sed 's/\Bcat/X/g'
sed ::: escape-t ::: printf 'a\tb\n' | sed 's/\t/TAB/'
sed ::: escape-n-in-class ::: printf 'a\nb\n' | sed 'N;s/[\n]/_/'
sed ::: escape-xHH ::: echo 'aAb' | sed 's/\x41/X/'
sed ::: escape-oct ::: echo 'aAb' | sed 's/\o101/X/'
sed ::: escape-dec ::: echo 'aAb' | sed 's/\d065/X/'
sed ::: escape-cX ::: echo 'a' | sed 's/a/\cA/' | od -An -c
sed ::: class-alpha ::: echo 'ab12' | sed 's/[[:alpha:]]/X/g'
sed ::: class-digit ::: echo 'ab12' | sed 's/[[:digit:]]\+/X/g'
sed ::: class-space ::: printf 'a b\tc\n' | sed 's/[[:space:]]/_/g'
sed ::: class-upper ::: echo 'aBc' | sed 's/[[:upper:]]/_/g'
sed ::: bracket-special ::: echo 'a]b' | sed 's/[]]/X/'
sed ::: bracket-neg ::: echo 'a]b' | sed 's/[^]]/X/g'
sed ::: star-start ::: echo 'a*b' | sed 's/*/X/'
sed ::: anchor-in-alt ::: echo 'ab' | sed -E 's/^a|b$/X/g'
sed ::: backref-regex ::: echo 'abab' | sed -n '/\(ab\)\1/p'
sed ::: greedy ::: echo 'a.b.c' | sed 's/.*\./X/'
sed ::: empty-match-g ::: echo abc | sed 's/x*/-/g'
sed ::: dollar-anchor-mid ::: echo 'a$b' | sed 's/a$b/X/'
sed ::: special-chars-repl ::: echo 'a' | sed 's/a/\//'
sed ::: ampersand-escaped ::: echo 'a' | sed 's/a/\&/'
sed ::: utf8-dot ::: LC_ALL=C.UTF-8 sed 's/./X/g' utf8.txt
sed ::: utf8-dot-C ::: LC_ALL=C sed 's/./X/g' utf8.txt
sed ::: utf8-y ::: echo 'caf' | LC_ALL=C.UTF-8 sed 'y/a/é/'
sed ::: utf8-case ::: LC_ALL=C.UTF-8 sed 's/.*/\U&/' utf8.txt
sed ::: utf8-class ::: LC_ALL=C.UTF-8 sed 's/[[:alpha:]]\+/X/g' utf8.txt
sed ::: z-null-data ::: sed -z 's/\n/,/g' t.txt
sed ::: z-nul-input ::: sed -z 's/^/>/' nul.txt | od -An -c
sed ::: nonl-input ::: sed 's/e/E/' nonl.txt | od -An -c | tail -2
sed ::: nonl-append ::: sed '$a end' nonl.txt | od -An -c | tail -3
sed ::: empty-file ::: sed 's/a/b/' e.txt; echo rc=$?
sed ::: missing-file ::: sed p nofile 2>/dev/null; echo rc=$?
sed ::: missing-file-continue ::: sed -n p nofile t.txt 2>/dev/null; echo rc=$?
sed ::: bad-script ::: sed 'k' t.txt 2>/dev/null; echo rc=$?
sed ::: unterminated-s ::: sed 's/a/b' t.txt 2>/dev/null; echo rc=$?
sed ::: u-unbuffered ::: sed -u 1q t.txt
sed ::: l-linewrap-opt ::: printf '%050d\n' 0 | sed -n -l 30 l
sed ::: posix-opt ::: sed --posix 's/a/b/' t.txt
sed ::: debug-opt ::: sed -n --debug 1p t.txt 2>&1 | head -3
sed ::: sandbox ::: sed --sandbox 'w x' t.txt 2>&1 | head -1; echo rc=$?
sed ::: binary-opt ::: sed -b 's/a/b/' t.txt
sed ::: null-data-long ::: sed --null-data 's/\n/,/g' t.txt
sed ::: quiet-long ::: sed --quiet 1p t.txt
sed ::: silent ::: sed --silent 1p t.txt
sed ::: expression-long ::: sed --expression=1d t.txt
sed ::: file-long ::: printf 1d > s.sed; sed --file=s.sed t.txt
sed ::: version ::: sed --version | head -1 | cut -c1-12
sed ::: help ::: sed --help >/dev/null 2>&1; echo rc=$?
sed ::: kernel-1 ::: echo 'CONFIG_X=y' | sed -n 's/^CONFIG_\([A-Za-z0-9_]*\)=y$/\1/p'
sed ::: kernel-2 ::: echo '#define FOO 1' | sed -e 's/[^a-zA-Z0-9_]/_/g' -e 's/^_//'
sed ::: autoconf-1 ::: echo 'a-b.c' | sed 's/[^a-zA-Z0-9_]/_/g;y/abc/ABC/'
sed ::: autoconf-2 ::: printf '/* a */\n#define X\n' | sed -n '/^#define/{s/#define \([A-Z]*\).*/\1/;p}'
sed ::: autoconf-3 ::: echo 'foo bar' | sed -e 's/^[ 	]*//' -e 's/[ 	]*$//'
sed ::: autoconf-4 ::: echo x | sed 's/x/&&/;s/xx/\\&/'
sed ::: libtool-1 ::: echo '-L/usr/lib -lfoo' | sed 's/^-L//;s/ .*//'
sed ::: libtool-2 ::: printf 'a\nb\n' | sed -e '1!G;h;$!d'
sed ::: libtool-3 ::: echo 'lib/libx.so.1.2' | sed 's%.*/%%;s/\.so.*//'
sed ::: pc-file ::: printf 'prefix=/usr\nlibdir=${prefix}/lib\n' | sed 's|\${prefix}|/usr|g'
sed ::: long-line ::: awk 'BEGIN{for(i=0;i<20000;i++)printf "ab";print ""}' > long.txt; sed 's/ab/X/g' long.txt | wc -c
sed ::: many-lines ::: seq 1 100000 | sed -n '$p'
sed ::: braces-semicolon ::: echo a | sed '/a/{s/a/b/;s/b/c/}'
sed ::: braces-newline ::: printf '/a/{\ns/a/b/\n}\n' > s.sed; echo a | sed -f s.sed
sed ::: y-escape ::: echo 'a/b' | sed 'y/\//_/'
sed ::: y-newline ::: printf 'a\nb\n' | sed 'N;y/\n/ /'
sed ::: a-in-braces ::: sed '1{a foo
}' abc.txt
sed ::: i-multiline ::: sed '1i\
line1\
line2' abc.txt
sed ::: s-w-dev-stderr ::: echo x | sed 's/x/y/w /dev/stderr' 2>&1
sed ::: c-last-in-range-neg ::: sed '2!c\X' abc.txt
sed ::: step-0 ::: sed -n '0~3p' ten.txt
sed ::: addr-first-step ::: sed -n '2~3p' ten.txt
sed ::: dollar-multi-file ::: sed -n '$p' abc.txt bcd.txt
sed ::: dollar-multi-file-i ::: cp abc.txt a1; cp bcd.txt a2; sed -i -n '$p' a1 a2; cat a1 a2
sed ::: regex-nl-N ::: printf 'a\nb\n' | sed 'N;/a\nb/s/.*/M/'
sed ::: special-dot-star ::: echo 'abc' | sed 's/.*/[&]/'
sed ::: char-class-range ::: echo 'Hello' | sed 's/[a-z]/x/g'
sed ::: bracket-backslash ::: echo 'a\b' | sed 's/[\]/X/'
sed ::: bracket-n ::: printf 'a\nb\n' | sed 'N;s/[^\n]*$/X/'

# Phase 3 open items: sed
# sed --debug (program listing, MATCHED REGEX REGISTERS, HOLD, END-OF-CYCLE) and --posix; stdout and stderr compared with GNU
sed ::: debug-1 ::: { printf 'hello world\nfoo bar\nbaz\n' | sed --debug 's/o/0/'
} 2>&1
sed ::: debug-2 ::: { printf 'hello world\nfoo bar\nbaz\n' | sed --debug -n '/foo/p'
} 2>&1
sed ::: debug-3 ::: { printf 'hello world\nfoo bar\nbaz\n' | sed --debug -E 's/(f)(o+)/\2\1/g'
} 2>&1
sed ::: debug-4 ::: { printf 'abc abd\n' | sed --debug -E 's/(x)?(a)(b)?/[\1|\2|\3]/'
} 2>&1
sed ::: debug-5 ::: { printf 'abc abd\n' | sed --debug -E 's/(a)|(x)/[\1|\2]/g'
} 2>&1
sed ::: debug-6 ::: { printf 'abc abd\n' | sed --debug -E 's/(a)(b)(c)(x)?/[\4]/'
} 2>&1
sed ::: debug-7 ::: { printf 'aaa\n' | sed --debug 's/a/b/3'
} 2>&1
sed ::: debug-8 ::: { printf 'aaa\n' | sed --debug 's/b*/X/g'
} 2>&1
sed ::: debug-9 ::: { printf 'one\ntwo\n' | sed --debug -n 'N;s/\n/+/p'
} 2>&1
sed ::: debug-10 ::: { printf 'one\n' | sed --debug -n '/o/s//0/p'
} 2>&1
sed ::: debug-11 ::: { printf 'hello world\nfoo bar\nbaz\n' | sed --debug '1!G;h;$!d'
} 2>&1
sed ::: debug-12 ::: { printf 'hello world\nfoo bar\nbaz\n' | sed --debug 'x;G'
} 2>&1
sed ::: debug-13 ::: { printf 'hello world\nfoo bar\nbaz\n' | sed --debug 'H;$!d;x'
} 2>&1
sed ::: debug-14 ::: { printf 'hello world\nfoo bar\nbaz\n' | sed --debug 'q5'
} 2>&1
sed ::: debug-15 ::: { printf 'hello world\nfoo bar\nbaz\n' | sed --debug '2Q'
} 2>&1
sed ::: debug-16 ::: { printf 'hello world\nfoo bar\nbaz\n' | sed --debug '$!N;P;D'
} 2>&1
sed ::: debug-17 ::: { printf 'hello world\nfoo bar\n' | sed --debug 'N;P;D'
} 2>&1
sed ::: debug-18 ::: { printf 'a\n' | sed --debug 's/\(a\)/\1/;s/a\/b/c/;s/\./x/;s,a,\,,'
} 2>&1
sed ::: debug-19 ::: { printf 'a\n' | sed --debug 's/a\+b\?c\|d\{2\}/X/'
} 2>&1
sed ::: debug-20 ::: { printf 'a\n' | sed --debug 's/\x41/X/;s/\d065/Y/;s/\o101/Z/;s/\cA/W/'
} 2>&1
sed ::: debug-21 ::: { printf 'a\n' | sed --debug 's/a/\n\t\\\//'
} 2>&1
sed ::: debug-22 ::: { printf 'a\n' | sed --debug 's/a/\x41\o101\d065\cA\a\f\v\r\q/'
} 2>&1
sed ::: debug-23 ::: { printf 'a\n' | sed --debug 'y/a\nb/xyz/'
} 2>&1
sed ::: debug-24 ::: { printf 'a\n' | sed --debug 's/a/b/gI;s/A/c/2g;s/a/b/p;s/x/y/m'
} 2>&1
sed ::: debug-25 ::: { printf 'a\n' | sed --debug 'w /dev/null'
} 2>&1
sed ::: debug-26 ::: { printf 'a\n' | sed --debug 's/a/b/w /dev/null'
} 2>&1
sed ::: debug-27 ::: { printf 'a\n' | sed --debug 'W /dev/null'
} 2>&1
sed ::: debug-28 ::: { printf 'a\n' | sed --debug -n 's/o/0/p;t;p;T;b;t end;: end'
} 2>&1
sed ::: debug-29 ::: { printf 'a\n' | sed --debug '\_a_p'
} 2>&1
sed ::: debug-30 ::: { printf 'a\n' | sed --debug 'a hello'
} 2>&1
sed ::: debug-31 ::: { printf 'a\n' | sed --debug 'a\hello\nworld'
} 2>&1
sed ::: debug-32 ::: { printf 'a\nb\n' | sed --debug '1{p;p};2!d'
} 2>&1
sed ::: debug-33 ::: { printf 'a\nb\n' | sed --debug -s -n '$=' - 
} 2>&1
sed ::: debug-34 ::: { printf 'a\n' | sed --debug --posix 's/a/b/'
} 2>&1
sed ::: debug-35 ::: { printf 'a+b\n' | sed --posix 's/a\+b/X/'
} 2>&1
sed ::: debug-36 ::: { printf 'ab\n' | sed --posix 's/a\|b/X/g'
} 2>&1
sed ::: debug-37 ::: { printf 'hello\n' | sed --posix 's/hello/\U&/'
} 2>&1
sed ::: debug-38 ::: { printf 'hello\n' | sed --posix 'a foo'
} 2>&1
sed ::: debug-39 ::: { printf 'hello\n' | sed --posix '/hello/I p'
} 2>&1
sed ::: debug-40 ::: { printf 'a\nb\nc\n' | sed --posix '0~2d'
} 2>&1
sed ::: debug-41 ::: { printf 'a\nb\nc\n' | sed --posix '1,+1d'
} 2>&1
sed ::: debug-42 ::: { printf 'a\nb\n' | sed --posix 'e'
} 2>&1
sed ::: debug-43 ::: { printf 'hello\n' | sed --posix -e 'a\' -e 'text'
} 2>&1
sed ::: debug-44 ::: { printf 'a\nb\n' | sed --posix -n '$p;1~2p' 
} 2>&1
sed ::: debug-45 ::: { printf 'a.b\n' | sed --posix 's/[.]/\n/;s/\./x/'
} 2>&1
sed ::: debug-46 ::: { printf 'a\nb\n' | sed --debug D
} 2>&1
sed ::: debug-47 ::: { printf 'a\nb\n' | sed --debug d
} 2>&1
sed ::: debug-48 ::: { printf 'a\nb\n' | sed --debug -n 'n;p'
} 2>&1
sed ::: debug-49 ::: { printf 'a\nb\n' | sed --debug 'N;N'
} 2>&1
sed ::: debug-50 ::: { printf 'a\nb\n' | sed --debug -n 'F;=;l;l 4;l0'
} 2>&1
sed ::: debug-51 ::: { printf 'a\nb\n' | sed --debug -n 's/a/b/w x
p'
} 2>&1
sed ::: debug-52 ::: { printf 'a\nb\n' | sed --debug -n 's/a	b/x/;s/a\ab/x/;s/\bx/y/;s/[[:alpha:]	]/x/;s/\./\x01/'
} 2>&1
sed ::: debug-53 ::: { printf 'a\nb\n' | sed --debug -n 's/a/\0/;s/a/[&]/;s/a/\n\
/;s/\(a\)/\U\1\E-\l&/'
} 2>&1
sed ::: debug-54 ::: { printf 'a\nb\n' | sed --debug -n 's/a/b/;s//c/;s//d/g'
} 2>&1
sed ::: debug-55 ::: { printf 'a\nb\n' | sed --debug -n 'y/a\nb\tc/xyzwq/'
} 2>&1
sed ::: debug-56 ::: { printf 'a\nb\n' | sed --debug -n 'y/\\a/xy/;y,\,a,xy,'
} 2>&1
sed ::: debug-57 ::: { printf 'a\nb\n' | sed --debug -n 'y/abc/cba/'
} 2>&1
sed ::: debug-58 ::: { printf 'a\nb\n' | sed --debug -n 'y/abc/abc/'
} 2>&1
sed ::: debug-59 ::: { printf 'a\nb\n' | LC_ALL=C.UTF-8 sed --debug -n 'y/ba/xy/;y/abc/abc/;y/é/a/;y/\n/b/'
} 2>&1
sed ::: debug-60 ::: { printf 'a\nb\n' | sed --debug -n '1~0p;0~3p'
} 2>&1
sed ::: debug-61 ::: { printf 'a\nb\n' | sed --debug -n '{p};{;p;}'
} 2>&1
sed ::: debug-62 ::: { printf 'a\nb\n' | sed --debug -n 'a foo
b'
} 2>&1
sed ::: debug-63 ::: { printf 'a\nb\n' | sed --debug -n 'i\
  foo\
bar\tbaz\\x'
} 2>&1
sed ::: debug-64 ::: { printf 'a\nb\n' | sed --debug -n 'a   foo  '
} 2>&1
sed ::: debug-65 ::: { printf 'a\nb\n' | sed --debug -n '1,2c foo'
} 2>&1
sed ::: debug-66 ::: { printf 'a\nb\n' | sed --debug -n 'r f
b l1; :l1'
} 2>&1
sed ::: debug-67 ::: { printf 'a\nb\n' | sed --debug -n 'bend
:end'
} 2>&1
sed ::: debug-68 ::: { printf 'a\nb\n' | sed --debug -n ': l2;t l2;T l3;q;:l3'
} 2>&1
sed ::: debug-69 ::: { printf 'a\nb\n' > f1; printf 'a\nb\n' > f2; sed --debug -s -n '$p' f1 f2
} 2>&1
sed ::: debug-70 ::: { printf 'a\nb\n' | sed --debug -z -n p
} 2>&1
sed ::: debug-71 ::: { printf 'a\tb\\c\001\177\033\010 e\n' | sed --debug -n p
} 2>&1
sed ::: debug-72 ::: { printf 'abc\n' | sed --debug -E 's/(a)(b)(c)(d)?(e)?/x/;s/(.)(.)(.)(.)(.)(.)(.)(.)(.)(.)(.)/\1/'
} 2>&1
sed ::: debug-73 ::: { printf 'abcdefghijkl\n' | sed --debug -E 's/(.)(.)(.)(.)(.)(.)(.)(.)(.)(.)(.)/\1/'
} 2>&1
sed ::: debug-74 ::: { printf 'aXb\n' | sed --debug 's/x/Y/Ig'
} 2>&1
sed ::: debug-75 ::: { printf 'a\nb\n' | sed --debug -n '/a/I,/b/Mp;$p;/a/!p;2,3!p;2!{p}'
} 2>&1
sed ::: debug-76 ::: { printf 'a\nb\n' | sed --debug -n '/a/,+1p;1,~2p;0,/a/p;1~2p;\,a,p'
} 2>&1
sed ::: debug-77 ::: { printf 'a\nb\n' | sed --debug -n 'p' - 
} 2>&1
sed ::: debug-78 ::: { printf 'a\nb\n' | sed --debug 'n;d'
} 2>&1
sed ::: debug-79 ::: { printf 'a\nb\nc\n' | sed --debug -n '2{h;d};${G;p}'
} 2>&1
sed ::: debug-80 ::: { printf 'a\nb\nc\n' | sed --debug 'x;x;g;G;z'
} 2>&1
sed ::: debug-81 ::: { printf 'a b\n' | sed --debug 's/\(a\) \(b\)/\2 \1/;s/ /\
/'
} 2>&1
sed ::: debug-82 ::: { printf 'one\n' | sed --debug 's/one/&\&/;s/&/\\&/'
} 2>&1
sed ::: debug-83 ::: { printf 'a\nb\n' | sed --debug '$!d;s/b/c/'
} 2>&1
sed ::: debug-84 ::: { printf 'a\nb\nc\nd\n' | sed --debug -n '2,3{N;p}'
} 2>&1
sed ::: debug-85 ::: { printf 'a\nb\nc\n' | sed --debug -n '$!N;l;D'
} 2>&1
sed ::: debug-86 ::: { printf 'a\nb\nc\n' | sed --debug q
} 2>&1
sed ::: debug-87 ::: { printf 'a\nb\nc\n' | sed --debug 'q;p'
} 2>&1
sed ::: debug-88 ::: { printf 'a\nb\nc\n' | sed --debug -n '2q3' ; echo $?
} 2>&1
sed ::: debug-89 ::: { printf 'a\nb\nc\n' | sed --debug 2Q
} 2>&1
sed ::: debug-90 ::: { printf 'a\nb\nc\n' | sed --debug -s 'N;N;P;D'
} 2>&1
sed ::: debug-91 ::: { printf 'x\n' | sed --debug 's/x/a\nb/;P;D'
} 2>&1
sed ::: debug-92 ::: { printf 'a\n\nb\n' | sed --debug '/^$/d'
} 2>&1
sed ::: debug-93 ::: { printf 'a\n' | sed --debug 'H;H;x'
} 2>&1
sed ::: debug-94 ::: { printf 'a\nb\n' | sed --debug -n '$!{h;d};H;x;p'
} 2>&1
sed ::: debug-95 ::: { printf 'a\n' | sed --debug 's/a/\x41\o101\d065/;s/A/\x26/'
} 2>&1
sed ::: debug-96 ::: { printf 'a\n' | sed --debug --posix 'N;P;D'
} 2>&1
sed ::: debug-97 ::: { printf 'a\n' | sed --debug --posix 's/a\+/X/'
} 2>&1
sed ::: debug-98 ::: { printf 'a\nb\n' | sed --debug --posix N
} 2>&1
sed ::: debug-99 ::: { printf 'a\nb\nc\n' | sed --posix N
} 2>&1
sed ::: debug-100 ::: { printf 'a\nb\nc\n' | sed N
} 2>&1
sed ::: debug-101 ::: { printf 'a\nb\n' | sed --posix 'N;N'
} 2>&1
sed ::: debug-102 ::: { printf 'a?b\n' | sed --posix 's/a\?b/X/'
} 2>&1
sed ::: debug-103 ::: { printf 'ab\n' | sed --posix -E 's/a|b/X/g'
} 2>&1
sed ::: debug-104 ::: { printf 'a\n' | sed --posix 's/a/b\nc/'
} 2>&1
sed ::: debug-105 ::: { printf 'a\n' | sed --posix 'y/a/\n/'
} 2>&1
sed ::: debug-106 ::: { printf 'a b\n' | sed --posix 's/\s/X/;s/\w/Y/;s/\b/Z/'
} 2>&1
sed ::: debug-107 ::: { printf 'a\n' | sed --posix 's/a/\x41/'
} 2>&1
sed ::: debug-108 ::: { printf 'a\n' | sed --posix 'F;z;e'
} 2>&1
sed ::: debug-109 ::: { printf 'a\n' | sed --posix 'v'
} 2>&1
sed ::: debug-110 ::: { printf 'a\nb\n' | sed --posix 'a\
x'
} 2>&1
sed ::: debug-111 ::: { printf 'a\nb\n' | sed --posix '1,3!d;2,+1p;$!{p}'
} 2>&1
sed ::: debug-112 ::: { printf 'a\n' | sed --posix 's/a/b/;;p'
} 2>&1
sed ::: debug-113 ::: { printf 'a\n' | sed --posix -n '/a/{p};p'
} 2>&1
sed ::: debug-114 ::: { printf 'a\n' | sed --posix 's/a/&&/w /dev/stdout'
} 2>&1
sed ::: debug-115 ::: { printf 'a\n' | sed --posix -s -n '$p' -
} 2>&1
sed ::: debug-116 ::: { printf 'a\n' | sed --posix -z 's/a/b/'
} 2>&1
sed ::: debug-117 ::: { printf 'a\n' | sed --posix -E 's/(a)\1?/x/'
} 2>&1
sed ::: debug-118 ::: { printf 'a\n' | sed --posix 's/[[:alpha:]]/X/;s/[\n]/Y/'
} 2>&1
sed ::: debug-119 ::: { printf 'a/b\n' | sed --debug -n 's/[/]/X/p;s/a[^/]b/c/'
} 2>&1
sed ::: debug-120 ::: { printf 'a\n' | sed --debug -n '1!p;$!{p};/x/!p;1!{p}'
} 2>&1
sed ::: debug-121 ::: { printf 'a\n' | sed --debug -n '/a/,/b/!p;1,2!p;2,$p'
} 2>&1
sed ::: debug-122 ::: { printf 'a\n' | sed --debug -n '0,/a/p;0,/a/Ip'
} 2>&1
sed ::: debug-123 ::: { printf 'a\nb\n' | sed --debug -n '/a/{n;p}'
} 2>&1
sed ::: debug-124 ::: { printf 'a\nb\n' | sed --debug -n '$!{N;l}'
} 2>&1
sed ::: debug-125 ::: { printf 'a\nb\n' | sed --debug 'i\
x\
y'
} 2>&1
sed ::: debug-126 ::: { printf 'a\nb\n' | sed --debug '1c\
changed'
} 2>&1
sed ::: debug-127 ::: { printf 'a\nb\n' | sed --debug '$a end'
} 2>&1
sed ::: debug-128 ::: { printf 'a\nb\n' | sed --debug -e 'a\' -e 'two'
} 2>&1
sed ::: debug-129 ::: { printf 'a b\n' | sed --debug 's/\(a\) \(b\)/\2\n\1/;P;D'
} 2>&1
sed ::: debug-130 ::: { printf 'x\n' > sf1; printf 's/x/y/\n/y/p\n' > sf; sed --debug -n -f sf sf1
} 2>&1
sed ::: debug-131 ::: { printf 'a\n' | sed --debug -n '/a/{
p
}'
} 2>&1
sed ::: debug-132 ::: { printf 'a\n' | sed --debug -n -e '#n' -e p
} 2>&1
sed ::: debug-133 ::: { printf '#n\np\n' > sf; printf 'a\n' | sed --debug -f sf
} 2>&1
sed ::: debug-134 ::: { printf 'ab\n' | sed --debug 's/\(a\)\|\(b\)/[\1\2]/g'
} 2>&1
sed ::: debug-135 ::: { printf 'abab\n' | sed --debug -E 's/(ab)+/X/;s/(^|x)(X)/<\1\2>/'
} 2>&1
sed ::: debug-136 ::: { printf 'aaa\n' | sed --debug 's/a/b/2g'
} 2>&1
sed ::: debug-137 ::: { printf 'a\n' | sed --debug 's/a/\//;s/\//a/;s|a|\||'
} 2>&1
sed ::: debug-138 ::: { printf 'a\n' | sed --debug 's/a/b\
c/'
} 2>&1
sed ::: debug-139 ::: { printf 'a\n' | sed --debug -n '$='
} 2>&1
sed ::: debug-140 ::: { printf 'a\n' | sed --debug -s -n F
} 2>&1
sed ::: debug-141 ::: { printf 'a\n' | sed --debug 'z;s/^$/E/'
} 2>&1
sed ::: debug-142 ::: { printf 'a\n' | sed --debug 'x;G;s/\n/-/'
} 2>&1
sed ::: debug-143 ::: { printf 'one\ntwo\nthree\n' | sed --debug -n '2{p;q}'
} 2>&1
sed ::: debug-144 ::: { printf 'one\ntwo\nthree\n' | sed --debug '2!d;n'
} 2>&1
sed ::: debug-145 ::: { printf 'one\ntwo\nthree\n' | sed --debug '$!N;$!D'
} 2>&1
sed ::: debug-146 ::: { printf 'one\ntwo\n' | sed --debug -n 'N;N;p'
} 2>&1
sed ::: debug-147 ::: { printf 'one\ntwo\n' | sed --debug --posix -n 'N;N;p'
} 2>&1
sed ::: debug-148 ::: { printf 'one\ntwo\n' | sed --debug --posix 'N;N;a x'
} 2>&1
sed ::: debug-149 ::: { printf 'one\n' | sed --posix -f /dev/null; echo rc=$?
} 2>&1
sed ::: debug-150 ::: { printf 'one\n' | sed --posix -e 's/o/0/' -e 'F' 2>&1
} 2>&1
sed ::: debug-151 ::: { printf 'one\n' | sed --posix -e 's/o/0/
F' 2>&1
} 2>&1
sed ::: debug-152 ::: { printf 'one\n' | sed --posix 'b;e' 2>&1
} 2>&1
sed ::: debug-153 ::: { printf 'one\n' | sed --posix '1!{F}' 2>&1
} 2>&1
sed ::: debug-154 ::: { printf 'one\n' | sed --posix -n '/o/I,/x/p' 2>&1
} 2>&1
sed ::: debug-155 ::: { printf 'one\n' | sed --posix -n '\,o,Ip' 2>&1
} 2>&1
sed ::: debug-156 ::: { printf 'one\n' | sed --posix -n '1~2p' 2>&1
} 2>&1
sed ::: debug-157 ::: { printf 'one\n' | sed --posix -n '1,+2p' 2>&1
} 2>&1
sed ::: debug-158 ::: { printf 'one\n' | sed --posix -n 'a\' 2>&1
} 2>&1
sed ::: debug-159 ::: { printf 'one\n' | sed --posix 'i foo' 2>&1
} 2>&1
sed ::: debug-160 ::: { printf 'one\n' | sed --posix 'c\
foo' 2>&1
} 2>&1
sed ::: debug-161 ::: { printf 'a+b?c|d\n' | sed --posix 's/a+b?c|d/X/'
} 2>&1
sed ::: debug-162 ::: { printf 'a+b?c|d\n' | sed --posix 's/[+?|]/X/g'
} 2>&1
sed ::: debug-163 ::: { printf 'a\\+b\n' | sed --posix 's/a\\+b/X/'
} 2>&1
sed ::: debug-164 ::: { printf 'word and\n' | sed --posix 's/\bw/X/;s/\</Y/;s/\`w/Z/'
} 2>&1
sed ::: debug-165 ::: { printf 'aXb\n' | sed --posix 's/\S/./g;s/\W/-/g'
} 2>&1
sed ::: debug-166 ::: { printf 'hello\n' | sed --posix 's/\(h\)ello/\1\E\n/'
} 2>&1
