# SPDX-License-Identifier: 0BSD
sort ::: basic ::: sort t.txt
sort ::: r ::: sort -r t.txt
sort ::: n ::: sort -n num.txt
sort ::: nr ::: sort -nr num.txt
sort ::: u ::: printf 'b\na\nb\n' | sort -u
sort ::: f ::: printf 'b\nA\na\nB\n' | sort -f
sort ::: fu ::: printf 'b\nA\na\nB\n' | sort -fu
sort ::: k ::: sort -k2 t.txt
sort ::: k-n ::: sort -k2n t.txt
sort ::: k-nr ::: sort -k2,2nr t.txt
sort ::: k-multi ::: sort -k1,1 -k2,2n t.txt
sort ::: k-char-pos ::: printf 'a bcd\na bab\n' | sort -k2.2
sort ::: k-b ::: printf 'a   x\na y\n' | sort -k2b
sort ::: t ::: sort -t, -k2n csv.txt
sort ::: t-tab ::: printf 'b\t2\na\t1\n' | sort -t "$(printf '\t')" -k2n
sort ::: t-colon ::: printf 'x:3\ny:1\n' | sort -t: -k2n
sort ::: s-stable ::: sort -s -k1,1 t.txt
sort ::: V ::: sort -V ver.txt
sort ::: version-sort-long ::: sort --version-sort ver.txt
sort ::: V-r ::: sort -rV ver.txt
sort ::: V-kernel ::: printf '6.10.1\n6.9.5\n6.10\n6.2\n' | sort -V
sort ::: V-rc ::: printf '1.0\n1.0-rc1\n1.0.1\n' | sort -V
sort ::: h-human ::: printf '1K\n1M\n500\n2G\n' | sort -h
sort ::: g-general ::: printf '1e3\n20\n3.5\n' | sort -g
sort ::: M-month ::: printf 'Mar\nJan\nFeb\n' | sort -M
sort ::: b ::: printf '  b\na\n' | sort -b
sort ::: d-dict ::: printf 'a-b\nab\na b\n' | sort -d
sort ::: i-ignore ::: printf 'a\001b\nab\n' | sort -i | od -An -c | head -2
sort ::: R-random-count ::: seq 1 100 | sort -R | wc -l
sort ::: random-seed ::: seq 1 20 | sort -R --random-source=/dev/zero | head -3
sort ::: c-check ::: sort -c t.txt; echo rc=$?
sort ::: c-sorted ::: printf 'a\nb\n' | sort -c; echo rc=$?
sort ::: C ::: printf 'b\na\n' | sort -C; echo rc=$?
sort ::: m-merge ::: printf 'a\nc\n' > m1; printf 'b\nd\n' > m2; sort -m m1 m2
sort ::: o ::: sort -o out.txt t.txt; cat out.txt
sort ::: o-same ::: cp t.txt x; sort -o x x; cat x
sort ::: z ::: printf 'b\0a\0' | sort -z | od -An -c
sort ::: S ::: sort -S 1M t.txt | head -1
sort ::: S-percent ::: sort -S 10% t.txt | head -1
sort ::: T ::: sort -T /tmp t.txt | head -1
sort ::: parallel ::: sort --parallel=2 t.txt | head -1
sort ::: batch-size ::: sort --batch-size=4 t.txt | head -1
sort ::: compress-prog ::: sort --compress-program=gzip t.txt | head -1
sort ::: stable-long ::: sort --stable --key=1,1 t.txt
sort ::: locale-C ::: printf 'b\nA\na\nB\n' | LC_ALL=C sort
sort ::: locale-utf8 ::: printf 'b\nA\na\nB\n' | LC_ALL=C.UTF-8 sort
sort ::: locale-en ::: printf 'b\nA\na\nB\n' | LC_ALL=en_US.UTF-8 sort 2>&1 | head -4
sort ::: utf8-order ::: printf 'é\ne\nz\n' | LC_ALL=C.UTF-8 sort
sort ::: empty ::: sort e.txt; echo rc=$?
sort ::: no-trailing-newline ::: sort nonl.txt | od -An -c | tail -2
sort ::: missing ::: sort nofile 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
sort ::: multi-file ::: sort abc.txt bcd.txt
sort ::: dash-stdin ::: printf 'b\na\n' | sort -
sort ::: plus-pos-obsolete ::: sort +1 -2 t.txt 2>&1 | head -2
sort ::: unique-key ::: sort -u -k1,1 t.txt
sort ::: n-mixed ::: printf '10\n9\nabc\n-1\n 2\n' | sort -n
sort ::: n-decimals ::: printf '1.5\n1.10\n1.2\n' | sort -n
sort ::: n-neg ::: printf -- '-5\n3\n-10\n' | sort -n
sort ::: n-leading-plus ::: printf '+5\n3\n' | sort -n
sort ::: n-large ::: printf '99999999999999999999\n1\n' | sort -n
sort ::: nu ::: printf '1\n01\n1.0\n' | sort -nu
sort ::: kernel-1 ::: printf 'b.o\na.o\n' | sort -u
sort ::: kernel-2 ::: printf 'x 3\ny 1\n' | sort -k2 -n
sort ::: big-perf ::: seq 1 500000 | sort -R | sort -n | tail -1
sort ::: big-perf-str ::: seq 1 300000 | sort | tail -1
sort ::: big-perf-ku ::: seq 1 300000 | awk '{print $1%1000, $1}' | sort -k1,1n -k2,2nr | head -2
sort ::: long-lines ::: i=0; : > ll; while [ $i -lt 3 ]; do awk 'BEGIN{for(j=0;j<50000;j++)printf "z%d", j; print ""}' >> ll; i=$((i+1)); done; sort ll | wc -l
sort ::: version ::: sort --version | head -1 | cut -c1-10
uniq ::: basic ::: printf 'a\na\nb\n' | uniq
uniq ::: c ::: printf 'a\na\nb\n' | uniq -c
uniq ::: d ::: printf 'a\na\nb\n' | uniq -d
uniq ::: D ::: printf 'a\na\nb\n' | uniq -D
uniq ::: u ::: printf 'a\na\nb\n' | uniq -u
uniq ::: i ::: printf 'a\nA\nb\n' | uniq -i
uniq ::: f ::: printf 'x a\ny a\nz b\n' | uniq -f1
uniq ::: s ::: printf 'xa\nya\nzb\n' | uniq -s1
uniq ::: w ::: printf 'aaX\naaY\nbbZ\n' | uniq -w2
uniq ::: z ::: printf 'a\0a\0b\0' | uniq -z | od -An -c
uniq ::: group ::: printf 'a\na\nb\n' | uniq --group
uniq ::: all-repeated ::: printf 'a\na\nb\nc\nc\n' | uniq --all-repeated=separate
uniq ::: output-file ::: printf 'a\na\n' | uniq - out.txt; cat out.txt
uniq ::: empty ::: uniq e.txt; echo rc=$?
uniq ::: nonl ::: uniq nonl.txt | od -An -c | tail -2
uniq ::: c-width ::: printf 'a\n%.0s' $(seq 1 12) | uniq -c
uniq ::: skip-chars-long ::: printf 'xa\nya\n' | uniq --skip-chars=1
uniq ::: count-long ::: printf 'a\na\n' | uniq --count
uniq ::: repeated-long ::: printf 'a\na\nb\n' | uniq --repeated
uniq ::: unique-long ::: printf 'a\na\nb\n' | uniq --unique
cut ::: b ::: echo abcdef | cut -b2-4
cut ::: c ::: echo abcdef | cut -c2,4
cut ::: c-open ::: echo abcdef | cut -c3-
cut ::: c-from-start ::: echo abcdef | cut -c-3
cut ::: f ::: printf 'a:b:c\n' | cut -d: -f2
cut ::: f-multi ::: printf 'a:b:c:d\n' | cut -d: -f1,3-4
cut ::: f-tab ::: cut -f2 tabs.txt
cut ::: f-nodelim-line ::: printf 'nodelim\na:b\n' | cut -d: -f1
cut ::: s ::: printf 'nodelim\na:b\n' | cut -s -d: -f1
cut ::: output-delimiter ::: printf 'a:b:c\n' | cut -d: -f1,3 --output-delimiter=,
cut ::: complement ::: printf 'a:b:c\n' | cut -d: --complement -f2
cut ::: z ::: printf 'a:b\0c:d\0' | cut -z -d: -f2 | od -An -c
cut ::: d-space ::: echo 'a b c' | cut -d' ' -f2
cut ::: d-multichar-error ::: echo 'a::b' | cut -d'::' -f2 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
cut ::: utf8-c ::: echo 'éàü' | LC_ALL=C.UTF-8 cut -c2
cut ::: utf8-b ::: echo 'éàü' | LC_ALL=C.UTF-8 cut -b1-2
cut ::: utf8-c-C ::: echo 'éàü' | LC_ALL=C cut -c1-2 | od -An -c
cut ::: n-flag ::: echo 'éàü' | LC_ALL=C.UTF-8 cut -n -b1-2 | od -An -c
cut ::: f-reverse-order ::: printf 'a:b:c\n' | cut -d: -f3,1
cut ::: only-delimiters ::: printf ':::\n' | cut -d: -f4
cut ::: nonl ::: cut -c1-3 nonl.txt | od -An -c | tail -2
cut ::: file-arg ::: cut -d, -f1 csv.txt
cut ::: long-opts ::: cut --delimiter=: --fields=2 <<'X'
a:b:c
X
cut ::: bad-range ::: echo abc | cut -f 0 2>&1 | sed 's/^[^:]*: //' | head -1; echo rc=$?
tr ::: basic ::: echo hello | tr a-z A-Z
tr ::: d ::: echo hello | tr -d l
tr ::: s ::: echo 'aabbcc' | tr -s 'a-c'
tr ::: c ::: echo hello | tr -c 'a-z' '_'
tr ::: cd ::: echo 'he llo' | tr -cd 'a-z\n'
tr ::: cs ::: echo 'a  b   c' | tr -cs 'a-z' '\n'
tr ::: ds ::: echo 'aabbcc' | tr -ds 'a' 'b'
tr ::: class-upper ::: echo hello | tr '[:lower:]' '[:upper:]'
tr ::: class-alpha-d ::: echo 'a1b2' | tr -d '[:alpha:]'
tr ::: class-digit ::: echo 'a1b2' | tr -d '[:digit:]'
tr ::: class-space ::: printf 'a b\tc\n' | tr -d '[:space:]'
tr ::: class-punct ::: echo 'a,b.c' | tr -d '[:punct:]'
tr ::: escape-n ::: printf 'a b\n' | tr ' ' '\n'
tr ::: escape-t ::: printf 'a\tb\n' | tr '\t' ' '
tr ::: escape-octal ::: printf 'a b\n' | tr ' ' '\012'
tr ::: escape-backslash ::: printf 'a\\b\n' | tr '\\' '/'
tr ::: range-short-set2 ::: echo abc | tr 'abc' 'x'
tr ::: range-set2-longer ::: echo abc | tr 'ab' 'xyz'
tr ::: t-truncate ::: echo abc | tr -t 'abc' 'x'
tr ::: repeat-notation ::: echo abc | tr 'abc' '[x*]'
tr ::: repeat-n ::: echo abc | tr 'abc' '[x*2]y'
tr ::: equiv-class ::: echo abc | tr '[=a=]' 'X'
tr ::: dash-leading ::: echo 'a-b' | tr -- '-' '_'
tr ::: dash-trailing ::: echo 'a-b' | tr 'a-' 'x_'
tr ::: nul ::: printf 'a\0b\n' | tr '\0' ' ' | od -An -c
tr ::: delete-nul ::: printf 'a\0b\n' | tr -d '\0' | od -An -c
tr ::: del-newline ::: printf 'a\nb\n' | tr -d '\n'; echo
tr ::: rot13 ::: echo Hello | tr 'A-Za-z' 'N-ZA-Mn-za-m'
tr ::: reversed-range-error ::: echo abc | tr 'c-a' 'x' 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
tr ::: kernel-1 ::: echo 'a-b.c' | tr '.-' '__'
tr ::: kernel-2 ::: echo 'abc' | tr 'a-z' 'A-Z'
tr ::: kernel-upper ::: echo 'config_x' | tr a-z A-Z
tr ::: utf8-C ::: echo 'é' | LC_ALL=C tr 'é' 'e' | od -An -c
tr ::: utf8-c-utf8 ::: echo 'éa' | LC_ALL=C.UTF-8 tr 'é' 'e'
tr ::: utf8-upper ::: echo 'éa' | LC_ALL=C.UTF-8 tr '[:lower:]' '[:upper:]'
tr ::: complement-class ::: echo 'ab12' | tr -c '[:alpha:]' '-'
tr ::: complement-d-n ::: printf 'ab12\n' | tr -cd '[:digit:]'; echo
tr ::: no-args ::: tr 2>&1 </dev/null | head -1 | sed 's/^[^:]*: //'; echo rc=$?
tr ::: long-input ::: seq 1 100000 | tr '0-9' 'a-j' | tail -1
tr ::: truncate-first ::: echo abc | tr -d 'a-c' | od -An -c
tr ::: dollar-sign ::: echo 'a$b' | tr '$' '_'
tr ::: set1-equals-class-order ::: echo ABC | tr '[:upper:]' 'a-c'
head ::: basic ::: head ten.txt
head ::: n ::: head -n 3 ten.txt
head ::: n-short ::: head -3 ten.txt
head ::: n-neg ::: head -n -8 ten.txt
head ::: c ::: head -c 5 ten.txt
head ::: c-neg ::: head -c -5 abc.txt | od -An -c
head ::: c-suffix ::: head -c 1K /dev/zero | wc -c
head ::: c-suffix-b ::: head -c 1b /dev/zero | wc -c
head ::: n-plus ::: head -n +2 ten.txt
head ::: multi-file ::: head -n 1 abc.txt bcd.txt
head ::: q ::: head -q -n 1 abc.txt bcd.txt
head ::: v ::: head -v -n 1 abc.txt
head ::: z ::: printf 'a\0b\0c\0' | head -z -n 2 | od -An -c
head ::: stdin-dash ::: printf 'a\nb\n' | head -n1 -
head ::: n0 ::: head -n 0 ten.txt; echo rc=$?
head ::: large-n ::: head -n 100 abc.txt
head ::: nonl ::: head -n 1 nonl.txt | od -An -c | tail -2
head ::: missing ::: head nofile 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
head ::: long-lines-opt ::: head --lines=2 ten.txt
head ::: long-bytes-opt ::: head --bytes=3 ten.txt
head ::: pipe-sigpipe ::: seq 1 100000 | head -n 1
head ::: pipe-early-close ::: yes | head -n 3
head ::: kernel-1 ::: printf '#!/bin/sh\nx\n' | head -1
head ::: n-neg-multi ::: head -n -1 abc.txt bcd.txt
head ::: M-suffix ::: head -c 1M /dev/zero | wc -c
tail ::: basic ::: tail ten.txt
tail ::: n ::: tail -n 3 ten.txt
tail ::: n-short ::: tail -3 ten.txt
tail ::: n-plus ::: tail -n +9 ten.txt
tail ::: n-plus-1 ::: tail -n +1 abc.txt
tail ::: c ::: tail -c 5 ten.txt | od -An -c
tail ::: c-plus ::: tail -c +5 abc.txt | od -An -c
tail ::: multi-file ::: tail -n 1 abc.txt bcd.txt
tail ::: q ::: tail -q -n 1 abc.txt bcd.txt
tail ::: v ::: tail -v -n 1 abc.txt
tail ::: z ::: printf 'a\0b\0c\0' | tail -z -n 2 | od -An -c
tail ::: stdin ::: printf 'a\nb\nc\n' | tail -n 2
tail ::: stdin-large ::: seq 1 100000 | tail -n 2
tail ::: f-terminated ::: (printf 'x\n' > f1; timeout 1 tail -f f1; echo rc=$?) 2>&1
tail ::: f-pid ::: (printf 'x\n' > f1; tail -f --pid=$$ f1 & sleep 0.3; kill $! ; wait 2>/dev/null; echo done)
tail ::: F ::: (printf 'x\n' > f1; timeout 1 tail -F f1; echo rc=$?) 2>&1
tail ::: s-sleep ::: (printf 'x\n' > f1; timeout 1 tail -f -s 0.2 f1; echo rc=$?) 2>&1
tail ::: retry ::: timeout 1 tail --retry -f nofile 2>&1 | sed 's/^[^:]*: //' | head -2
tail ::: nonl ::: tail -n 1 nonl.txt | od -An -c | tail -2
tail ::: missing ::: tail nofile 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
tail ::: n0 ::: tail -n 0 ten.txt; echo rc=$?
tail ::: long-opts ::: tail --lines=2 ten.txt; tail --bytes=3 abc.txt | od -An -c
tail ::: empty ::: tail e.txt; echo rc=$?
tail ::: pipe-large-n ::: seq 1 10 | tail -n 100000 | wc -l
tail ::: kernel-1 ::: printf 'a\nb\n' | tail -n1
tail ::: obsolete-plus ::: tail +2 abc.txt 2>&1 | head -3
tail ::: obsolete-minus-n ::: tail -n2 ten.txt
tail ::: follow-name-long ::: (printf 'x\n' > f1; timeout 1 tail --follow=name f1; echo rc=$?) 2>&1
wc ::: basic ::: wc t.txt
wc ::: l ::: wc -l t.txt
wc ::: w ::: wc -w t.txt
wc ::: c ::: wc -c t.txt
wc ::: m ::: wc -m utf8.txt
wc ::: m-C ::: LC_ALL=C wc -m utf8.txt
wc ::: m-utf8 ::: LC_ALL=C.UTF-8 wc -m utf8.txt
wc ::: L ::: wc -L t.txt
wc ::: L-utf8 ::: LC_ALL=C.UTF-8 wc -L utf8.txt
wc ::: lw ::: wc -lw t.txt
wc ::: multi ::: wc -l t.txt abc.txt
wc ::: stdin ::: wc -l < t.txt
wc ::: stdin-dash ::: printf 'a\n' | wc -l -
wc ::: empty ::: wc e.txt
wc ::: nonl ::: wc nonl.txt
wc ::: w-utf8-space ::: printf 'a\302\240b c\n' | LC_ALL=C.UTF-8 wc -w
wc ::: w-tabs ::: wc -w tabs.txt
wc ::: files0-from ::: printf 't.txt\0abc.txt\0' > l0; wc -l --files0-from=l0
wc ::: total-only ::: wc --total=only -l t.txt abc.txt 2>&1 | head -2
wc ::: missing ::: wc nofile 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
wc ::: long-opts ::: wc --lines --words t.txt
wc ::: bytes-big ::: head -c 5000000 /dev/zero | wc -c
wc ::: lines-big ::: seq 1 1000000 | wc -l
wc ::: dir ::: wc d 2>&1 | head -2 | sed 's/^[^:]*: //'
wc ::: c-file-direct ::: wc -c < t.txt
wc ::: binary ::: printf '\0\0\0\n' | wc
wc ::: crlf ::: printf 'a\r\nb\r\n' | wc
wc ::: form-feed ::: printf 'a\fb\n' | wc -w
wc ::: width ::: wc -l t.txt abc.txt | head -1
tee ::: basic ::: echo hi | tee out.txt; cat out.txt
tee ::: a ::: echo a > out.txt; echo hi | tee -a out.txt >/dev/null; cat out.txt
tee ::: multi ::: echo hi | tee o1 o2 >/dev/null; cat o1 o2
tee ::: i ::: echo hi | tee -i out.txt
tee ::: p ::: echo hi | tee -p out.txt >/dev/null; echo rc=$?
tee ::: output-error ::: echo hi | tee --output-error=warn out.txt; echo rc=$?
tee ::: append-long ::: echo a > out.txt; echo b | tee --append out.txt; cat out.txt
tee ::: bad-file ::: echo hi | tee nodir/x 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
tee ::: dev-stdout ::: echo hi | tee /dev/stdout | wc -l
tee ::: ignore-interrupts-long ::: echo hi | tee --ignore-interrupts out.txt
tee ::: large ::: seq 1 100000 | tee out.txt | wc -l; wc -l < out.txt
tee ::: no-args ::: echo hi | tee
cat ::: basic ::: cat abc.txt
cat ::: n ::: cat -n abc.txt
cat ::: b ::: printf 'a\n\nb\n' | cat -b
cat ::: s ::: printf 'a\n\n\n\nb\n' | cat -s
cat ::: E ::: cat -E abc.txt
cat ::: T ::: cat -T tabs.txt
cat ::: v ::: printf 'a\001\377\n' | cat -v
cat ::: A ::: printf 'a\t\001\n' | cat -A
cat ::: e-t ::: printf 'a\t\001\n' | cat -e; printf 'a\t\001\n' | cat -t
cat ::: u ::: cat -u abc.txt
cat ::: stdin-dash ::: printf 'x\n' | cat - abc.txt
cat ::: multi-with-nonl ::: cat nonl.txt abc.txt | od -An -c | head -3
cat ::: missing ::: cat nofile 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
cat ::: dir ::: cat d 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
cat ::: large ::: head -c 10000000 /dev/zero | cat | wc -c
cat ::: same-in-out ::: cat t.txt > t.txt 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
cat ::: number-nonblank-over-number ::: printf 'a\n\nb\n' | cat -bn
cat ::: long-opts ::: cat --number --squeeze-blank abc.txt
cat ::: show-all ::: printf 'a\tb\n' | cat --show-all
cat ::: no-file-passthrough ::: echo hi | cat
cat ::: nul-bytes ::: printf 'a\0b\n' | cat | od -An -c
cat ::: here-doc-concat ::: cat <<'X' abc.txt
heredoc
X
nl ::: basic ::: nl abc.txt
nl ::: ba ::: nl -b a t.txt
nl ::: bt-default-skips-blank ::: printf 'a\n\nb\n' | nl
nl ::: ba-blank ::: printf 'a\n\nb\n' | nl -ba
nl ::: w ::: nl -w 3 abc.txt
nl ::: s ::: nl -s: abc.txt
nl ::: n-ln ::: nl -n ln abc.txt
nl ::: n-rz ::: nl -n rz abc.txt
nl ::: v ::: nl -v 10 abc.txt
nl ::: i ::: nl -i 5 abc.txt
nl ::: bp ::: nl -b p'a' t.txt
nl ::: pages ::: printf 'a\n\\:\\:\\:\nb\n\\:\\:\nc\n' | nl
nl ::: l-join ::: printf 'a\n\n\n\nb\n' | nl -ba -l 2
nl ::: utf8-width ::: printf 'é\n' | LC_ALL=C.UTF-8 nl
nl ::: nonl ::: nl nonl.txt | od -An -c | tail -2
paste ::: basic ::: paste abc.txt bcd.txt
paste ::: d ::: paste -d, abc.txt bcd.txt
paste ::: d-multi ::: paste -d',;' abc.txt bcd.txt abc.txt
paste ::: s ::: paste -s abc.txt
paste ::: sd ::: paste -sd, abc.txt
paste ::: sd-multi ::: paste -sd',;' abc.txt
paste ::: stdin ::: printf 'a\nb\n' | paste - -
paste ::: stdin-3 ::: seq 1 6 | paste - - -
paste ::: d-escapes ::: paste -d'\t\n' abc.txt bcd.txt
paste ::: d-empty-delim ::: paste -d '\0' abc.txt bcd.txt
paste ::: uneven ::: paste abc.txt ten.txt
paste ::: z ::: printf 'a\0b\0' | paste -z - - | od -An -c
paste ::: missing ::: paste nofile 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
paste ::: serial-uneven ::: paste -s abc.txt bcd.txt
paste ::: long-opts ::: paste --serial --delimiters=, abc.txt
comm ::: basic ::: comm abc.txt bcd.txt
comm ::: 12 ::: comm -12 abc.txt bcd.txt
comm ::: 23 ::: comm -23 abc.txt bcd.txt
comm ::: 13 ::: comm -13 abc.txt bcd.txt
comm ::: 3 ::: comm -3 abc.txt bcd.txt
comm ::: check-order ::: printf 'b\na\n' > un; comm --check-order un abc.txt 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
comm ::: nocheck-order ::: printf 'b\na\n' > un; comm --nocheck-order un abc.txt 2>&1
comm ::: output-delimiter ::: comm --output-delimiter=: abc.txt bcd.txt
comm ::: z ::: printf 'a\0b\0' > z1; printf 'b\0c\0' > z2; comm -z z1 z2 | od -An -c
comm ::: total ::: comm --total abc.txt bcd.txt
comm ::: stdin ::: cat bcd.txt | comm abc.txt -
comm ::: unsorted-warning ::: printf 'b\na\n' > un; comm un abc.txt 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
join ::: basic ::: printf '1 a\n2 b\n' > j1; printf '1 x\n3 y\n' > j2; join j1 j2
join ::: 1-2 ::: printf '1 a\n2 b\n' > j1; printf 'x 1\ny 3\n' > j2; join -1 1 -2 2 j1 j2
join ::: a1 ::: printf '1 a\n2 b\n' > j1; printf '1 x\n3 y\n' > j2; join -a1 j1 j2
join ::: a1-a2 ::: printf '1 a\n2 b\n' > j1; printf '1 x\n3 y\n' > j2; join -a1 -a2 j1 j2
join ::: v1 ::: printf '1 a\n2 b\n' > j1; printf '1 x\n3 y\n' > j2; join -v1 j1 j2
join ::: v2 ::: printf '1 a\n2 b\n' > j1; printf '1 x\n3 y\n' > j2; join -v2 j1 j2
join ::: t ::: printf '1,a\n2,b\n' > j1; printf '1,x\n3,y\n' > j2; join -t, j1 j2
join ::: o ::: printf '1 a\n2 b\n' > j1; printf '1 x\n3 y\n' > j2; join -o 1.2,2.2 j1 j2
join ::: o-auto ::: printf '1 a\n2 b\n' > j1; printf '1 x\n3 y\n' > j2; join -a1 -o auto j1 j2
join ::: e ::: printf '1 a\n2 b\n' > j1; printf '1 x\n3 y\n' > j2; join -a1 -e NONE -o 0,1.2,2.2 j1 j2
join ::: i ::: printf 'A a\n' > j1; printf 'a x\n' > j2; join -i j1 j2
join ::: j ::: printf 'a 1\n' > j1; printf 'b 1\n' > j2; join -j2 j1 j2
join ::: check-order ::: printf '2 a\n1 b\n' > j1; printf '1 x\n2 y\n' > j2; join --check-order j1 j2 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
join ::: header ::: printf 'id n\n1 a\n' > j1; printf 'id m\n1 x\n' > j2; join --header j1 j2
join ::: dup-keys ::: printf '1 a\n1 b\n' > j1; printf '1 x\n1 y\n' > j2; join j1 j2
join ::: z ::: printf '1 a\0' > j1; printf '1 x\0' > j2; join -z j1 j2 | od -An -c
join ::: unsorted-warn ::: printf '2 a\n1 b\n' > j1; printf '1 x\n2 y\n' > j2; join j1 j2 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
split ::: l ::: split -l 3 ten.txt p_; cat p_aa; ls p_*
split ::: b ::: split -b 10 ten.txt p_; ls p_*; cat p_aa
split ::: C ::: split -C 15 ten.txt p_; ls p_* | wc -l
split ::: d ::: split -d -l 4 ten.txt p_; ls p_*
split ::: a-suffix-len ::: split -a 3 -l 4 ten.txt p_; ls p_*
split ::: numeric-suffixes-from ::: split --numeric-suffixes=5 -l 4 ten.txt p_; ls p_*
split ::: x-hex ::: split -x -l 4 ten.txt p_; ls p_*
split ::: additional-suffix ::: split --additional-suffix=.txt -l 4 ten.txt p_; ls p_*
split ::: n-chunks ::: split -n 3 ten.txt p_; ls p_* | wc -l; cat p_aa
split ::: n-l-chunks ::: split -n l/3 ten.txt p_; cat p_aa
split ::: n-k-of-n ::: split -n 2/3 ten.txt
split ::: e-elide ::: split -e -n 20 abc.txt p_; ls p_* | wc -l
split ::: filter ::: split -l 4 --filter='cat > $FILE.out' ten.txt p_; ls p_*
split ::: stdin ::: cat ten.txt | split -l 5 - p_; ls p_*
split ::: default-prefix ::: split -l 5 ten.txt; ls x*
split ::: u ::: split -u -l 5 ten.txt p_; ls p_*
split ::: t-sep ::: printf 'a:b:c' | split -t: -l 1 - p_; ls p_*; cat p_aa
split ::: verbose ::: split --verbose -l 5 ten.txt p_
split ::: size-suffix ::: split -b 1K t.txt p_; ls p_*
split ::: line-bytes-long ::: split --line-bytes=15 ten.txt p_; ls p_* | wc -l
split ::: lines-numeric ::: split -4 ten.txt p_ 2>&1 | head -2; ls p_* 2>/dev/null | head -3
split ::: missing ::: split nofile 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
split ::: bad-suffix-len ::: split -a 1 -l 1 ten.txt p_ 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
csplit ::: basic ::: csplit ten.txt 4 >/dev/null; wc -l xx*
csplit ::: regex ::: csplit ten.txt /five/ >/dev/null; wc -l xx*
csplit ::: repeat ::: csplit ten.txt 3 '{2}' >/dev/null; wc -l xx*
csplit ::: repeat-star ::: csplit ten.txt 3 '{*}' >/dev/null; wc -l xx*
csplit ::: f-prefix ::: csplit -f part ten.txt 4 >/dev/null; ls part*
csplit ::: b-suffix ::: csplit -b %02d.txt ten.txt 4 >/dev/null; ls xx*
csplit ::: n ::: csplit -n 3 ten.txt 4 >/dev/null; ls xx*
csplit ::: s-silent ::: csplit -s ten.txt 4; ls xx*
csplit ::: z-elide ::: csplit -z ten.txt 1 4 >/dev/null; ls xx*
csplit ::: k-keep ::: csplit -k ten.txt 20 2>/dev/null; ls xx* 2>&1 | head -3
csplit ::: regex-offset ::: csplit ten.txt '/five/+1' >/dev/null; head -1 xx01
csplit ::: skip-regex ::: csplit ten.txt '%five%' >/dev/null; wc -l xx*
csplit ::: stdin ::: cat ten.txt | csplit - 4 >/dev/null; wc -l xx*
csplit ::: byte-counts-output ::: csplit ten.txt 4 6
csplit ::: suppress-matched ::: csplit --suppress-matched ten.txt /five/ >/dev/null; head -1 xx01
tsort ::: basic ::: printf 'a b\nb c\n' | tsort
tsort ::: multi ::: printf 'a b\nc d\nb c\n' | tsort
tsort ::: cycle ::: printf 'a b\nb a\n' | tsort 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
tsort ::: odd ::: printf 'a b c\n' | tsort 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
tsort ::: self-loop ::: printf 'a a\nb b\n' | tsort
tsort ::: file-arg ::: printf 'x y\n' > g; tsort g
expand ::: basic ::: printf 'a\tb\n' | expand
expand ::: t ::: printf 'a\tb\n' | expand -t 4
expand ::: t-list ::: printf 'a\tb\tc\n' | expand -t 2,5
expand ::: i ::: printf '\ta\tb\n' | expand -i
expand ::: backspace ::: printf 'ab\b\tc\n' | expand | od -An -c
unexpand ::: a ::: printf 'a       b\n' | unexpand -a
unexpand ::: basic ::: printf '        a\n' | unexpand
unexpand ::: t ::: printf '    a\n' | unexpand -t 4
unexpand ::: first-only ::: printf 'a       b\n' | unexpand
fold ::: w ::: echo abcdefghij | fold -w 4
fold ::: s ::: echo 'aaa bbb ccc' | fold -s -w 8
fold ::: b ::: printf 'abcdef\n' | fold -b -w 3
fold ::: default ::: printf '%0100d\n' 0 | fold | awk '{print length($0)}'
fold ::: tab ::: printf 'a\tbcdef\n' | fold -w 8
fold ::: utf8 ::: echo 'éééé' | LC_ALL=C.UTF-8 fold -w 2
fold ::: utf8-b ::: echo 'éééé' | LC_ALL=C.UTF-8 fold -b -w 4 | od -An -c | head -2
fold ::: cr ::: printf 'abc\rdef\n' | fold -w 4
fmt ::: basic ::: echo 'aaa bbb ccc ddd' | fmt -w 8
fmt ::: w ::: printf 'one two three four five six seven\n' | fmt -w 15
fmt ::: u ::: printf 'a  b\n' | fmt -u
fmt ::: p ::: printf '> aaa bbb\n> ccc ddd\n' | fmt -p '>' -w 12
fmt ::: s ::: printf 'a\nb c\n' | fmt -s -w 20
fmt ::: c ::: printf '  aaa\n  bbb\n' | fmt -c -w 20
fmt ::: t ::: printf 'aaa bbb\n' | fmt -t -w 20
fmt ::: g ::: printf 'aaa bbb ccc ddd eee\n' | fmt -g 10 -w 12
fmt ::: paragraphs ::: printf 'a b\nc d\n\ne f\n' | fmt
fmt ::: number-opt ::: printf 'aaa bbb\n' | fmt -20
fmt ::: sentence ::: printf 'End.  Next\n' | fmt -w 30
od ::: default ::: printf 'abc' | od
od ::: c ::: printf 'a\tb\n' | od -c
od ::: An ::: printf 'abc' | od -An -c
od ::: x ::: printf 'abcd' | od -x
od ::: tx1 ::: printf 'abcd' | od -An -t x1
od ::: td2 ::: printf 'abcd' | od -An -t d2
od ::: tu4 ::: printf 'abcdefgh' | od -An -t u4
od ::: o ::: printf 'abc' | od -o
od ::: a ::: printf 'a\n\001' | od -a
od ::: tf4 ::: printf '\000\000\200\077' | od -An -t f4
od ::: tf8 ::: printf '\000\000\000\000\000\000\360\077' | od -An -t f8
od ::: j-skip ::: printf 'abcdef' | od -An -j2 -c
od ::: N-count ::: printf 'abcdef' | od -An -N3 -c
od ::: w-width ::: printf 'abcdefgh' | od -An -w4 -c
od ::: v ::: printf 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' | od -An -v -c | wc -l
od ::: no-v-dups ::: head -c 100 /dev/zero | od
od ::: A-radix ::: printf 'abc' | od -A x
od ::: A-n ::: printf 'abc' | od -A n -t x1
od ::: t-multi ::: printf 'ab' | od -An -t x1 -t c
od ::: tx2-endian ::: printf 'ab' | od -An -t x2 --endian=big
od ::: s-signed ::: printf '\377\377' | od -An -s
od ::: skip-bytes-suffix ::: head -c 2048 /dev/zero | od -An -j 1K -N 1 -t x1
od ::: stdin-multi ::: printf 'ab' | od -An -t x1z
od ::: nonl ::: printf 'x' | od -An -c
od ::: strings-opt ::: printf 'abcd\0' | od -An -S3
od ::: pad-tail ::: printf 'abcdefghi' | od -An -t x1
od ::: kernel-od-x ::: printf '\001\002' | od -An -tx1
od ::: B-b ::: printf 'a' | od -b
od ::: d ::: printf 'ab' | od -d
od ::: ld ::: printf 'abcdefgh' | od -An -t dL
od ::: t-d-size ::: printf 'abcd' | od -An -td4
od ::: ta ::: printf 'a\n' | od -An -ta
tac ::: basic ::: tac abc.txt
tac ::: s ::: printf 'a,b,c' | tac -s,
tac ::: b ::: printf 'a,b,c' | tac -b -s,
tac ::: r ::: printf 'a1b2c' | tac -r -s '[0-9]'
tac ::: nonl ::: tac nonl.txt | od -An -c | tail -2
tac ::: stdin ::: printf 'a\nb\n' | tac
shuf ::: e ::: shuf -e a | head -1
shuf ::: n ::: seq 1 10 | shuf -n 3 | wc -l
shuf ::: i ::: shuf -i 1-5 | sort | tr '\n' ' '
shuf ::: r ::: shuf -r -n 5 -e x | tr '\n' ' '
shuf ::: o ::: seq 1 5 | shuf -o out.txt; sort out.txt | tr '\n' ' '
shuf ::: random-source ::: seq 1 10 | shuf --random-source=/dev/zero | head -3
shuf ::: z ::: printf 'a\0b\0' | shuf -z | wc -c
shuf ::: head-count-long ::: seq 1 10 | shuf --head-count=2 | wc -l
shuf ::: file ::: shuf abc.txt | sort | tr '\n' ' '
shuf ::: empty ::: shuf e.txt; echo rc=$?
pr ::: basic ::: printf 'a\nb\n' | pr -T
pr ::: columns ::: seq 1 6 | pr -3 -T -l 10
pr ::: t-header ::: seq 1 3 | pr -t
pr ::: h ::: seq 1 3 | pr -h HEAD -l 10 | head -5 | sed 's/[0-9]\{4\}-[0-9]\{2\}-[0-9]\{2\} [0-9:]\{5\}/DATE/'
pr ::: n ::: seq 1 3 | pr -t -n
pr ::: w ::: seq 1 4 | pr -2 -t -w 20
pr ::: m ::: pr -m -t abc.txt bcd.txt
pr ::: a ::: seq 1 6 | pr -3 -a -t
pr ::: s ::: seq 1 4 | pr -2 -t -s,
pr ::: o ::: seq 1 2 | pr -t -o 4
pr ::: d ::: printf 'a\nb\n' | pr -t -d
pr ::: f ::: printf 'a\n' | pr -F -l 5 | head -3 | cat -A | sed 's/[0-9]\{4\}-[0-9]\{2\}-[0-9]\{2\} [0-9:]\{5\}/DATE/'
numfmt ::: to-si ::: numfmt --to=si 1500
numfmt ::: to-iec ::: numfmt --to=iec 2048
numfmt ::: from-si ::: numfmt --from=si 1.5K
numfmt ::: from-iec ::: numfmt --from=iec 1Ki
numfmt ::: to-iec-i ::: numfmt --to=iec-i 2048
numfmt ::: field ::: echo 'x 2048 y' | numfmt --field=2 --to=iec
numfmt ::: header ::: printf 'H\n2048\n' | numfmt --header --to=iec
numfmt ::: round ::: numfmt --to=si --round=down 1999
numfmt ::: format ::: numfmt --format='%.2f' 1.234
numfmt ::: padding ::: numfmt --padding=6 --to=si 1500
numfmt ::: suffix ::: numfmt --suffix=B --to=si 1500
numfmt ::: grouping ::: numfmt --grouping 1234567
numfmt ::: stdin ::: echo 4096 | numfmt --to=iec
numfmt ::: invalid ::: numfmt --to=si abc 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
basenc ::: base64 ::: echo hi | basenc --base64
basenc ::: base32 ::: echo hi | basenc --base32
basenc ::: base16 ::: echo hi | basenc --base16
basenc ::: base64url ::: printf '\377\376' | basenc --base64url
basenc ::: base2msbf ::: printf 'A' | basenc --base2msbf
basenc ::: decode ::: echo aGkK | basenc --base64 -d
basenc ::: z85 ::: printf 'abcd' | basenc --z85
basenc ::: base58 ::: printf 'abcd' | basenc --base58 2>&1 | head -1
base64 ::: basic ::: echo hi | base64
base64 ::: d ::: echo aGkK | base64 -d
base64 ::: decode-long ::: echo aGkK | base64 --decode
base64 ::: w ::: seq 1 40 | base64 -w 20
base64 ::: w0 ::: seq 1 40 | base64 -w0; echo
base64 ::: wrap-long ::: seq 1 40 | base64 --wrap=30
base64 ::: i ::: printf 'aGk!K\n' | base64 -di 2>&1 | od -An -c | head -2
base64 ::: ignore-garbage-long ::: printf 'aG\nk=\n' | base64 -d
base64 ::: file ::: base64 abc.txt
base64 ::: invalid ::: echo '!!!!' | base64 -d 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
base64 ::: empty ::: base64 e.txt; echo rc=$?
base64 ::: binary-roundtrip ::: head -c 1000 /dev/urandom > r.bin; base64 r.bin | base64 -d | cmp - r.bin && echo ok
base64 ::: padding ::: printf 'a' | base64; printf 'ab' | base64; printf 'abc' | base64
base32 ::: basic ::: echo hi | base32
base32 ::: d ::: echo NBUQUCQ= | base32 -d
base32 ::: w ::: seq 1 40 | base32 -w 20
md5sum ::: basic ::: md5sum t.txt
md5sum ::: stdin ::: printf 'a' | md5sum
md5sum ::: c ::: md5sum t.txt > sums; md5sum -c sums; echo rc=$?
md5sum ::: c-fail ::: md5sum t.txt > sums; echo x >> t.txt; md5sum -c sums 2>&1; echo rc=$?
md5sum ::: c-quiet ::: md5sum t.txt > sums; md5sum -c --quiet sums; echo rc=$?
md5sum ::: c-status ::: md5sum t.txt > sums; md5sum -c --status sums; echo rc=$?
md5sum ::: c-ignore-missing ::: md5sum t.txt nofile > sums 2>/dev/null; md5sum -c --ignore-missing sums 2>&1; echo rc=$?
md5sum ::: c-warn ::: printf 'garbage\n' > sums; md5sum -c --warn sums 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
md5sum ::: c-strict ::: printf 'garbage\n' > sums; md5sum -c --strict sums 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
md5sum ::: b-binary ::: md5sum -b t.txt
md5sum ::: t-text ::: md5sum -t t.txt
md5sum ::: tag ::: md5sum --tag t.txt
md5sum ::: tag-check ::: md5sum --tag t.txt > sums; md5sum -c sums; echo rc=$?
md5sum ::: z ::: md5sum -z t.txt | od -An -c | tail -2
md5sum ::: filename-escape ::: : > 'a\b'; md5sum 'a\b'
md5sum ::: filename-newline ::: md5sum 'd/new
line.txt' | head -1
md5sum ::: multi ::: md5sum t.txt abc.txt
md5sum ::: missing ::: md5sum nofile 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
md5sum ::: empty ::: md5sum e.txt
md5sum ::: dir ::: md5sum d 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
md5sum ::: c-stdin ::: md5sum t.txt > sums; md5sum -c < sums; echo rc=$?
md5sum ::: c-binary-marker ::: md5sum -b t.txt > sums; md5sum -c sums
sha1sum ::: basic ::: sha1sum t.txt
sha1sum ::: c ::: sha1sum t.txt > sums; sha1sum -c sums; echo rc=$?
sha224sum ::: basic ::: sha224sum t.txt
sha256sum ::: basic ::: sha256sum t.txt
sha256sum ::: stdin ::: printf 'abc' | sha256sum
sha256sum ::: c ::: sha256sum t.txt abc.txt > sums; sha256sum -c sums; echo rc=$?
sha256sum ::: c-bsd-tag ::: sha256sum --tag t.txt > sums; sha256sum -c sums; echo rc=$?
sha256sum ::: c-fail-rc ::: sha256sum t.txt > sums; echo x >> t.txt; sha256sum -c sums >/dev/null 2>&1; echo rc=$?
sha256sum ::: c-quiet ::: sha256sum t.txt > sums; sha256sum --check --quiet sums; echo rc=$?
sha256sum ::: c-missing-file ::: printf '%s  nofile\n' 0000000000000000000000000000000000000000000000000000000000000000 > sums; sha256sum -c sums 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
sha256sum ::: large ::: head -c 50000000 /dev/zero | sha256sum
sha256sum ::: z ::: sha256sum -z t.txt | od -An -c | tail -1
sha256sum ::: multi-line-c-ignore-bad ::: printf 'bad\n' > sums; sha256sum -c sums 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
sha384sum ::: basic ::: sha384sum t.txt
sha512sum ::: basic ::: sha512sum t.txt
sha512sum ::: large ::: head -c 50000000 /dev/zero | sha512sum
sha512sum ::: c ::: sha512sum t.txt > sums; sha512sum -c sums; echo rc=$?
b2sum ::: basic ::: b2sum t.txt
b2sum ::: l ::: b2sum -l 64 t.txt
cksum ::: basic ::: cksum t.txt
cksum ::: stdin ::: printf 'abc' | cksum
cksum ::: multi ::: cksum t.txt abc.txt
cksum ::: a-md5 ::: cksum -a md5 t.txt 2>&1 | head -1
cksum ::: a-sha256 ::: cksum -a sha256 t.txt 2>&1 | head -1
cksum ::: a-crc32b ::: cksum -a crc32b t.txt 2>&1 | head -1
cksum ::: empty ::: cksum e.txt
sum ::: basic ::: sum t.txt
sum ::: r ::: sum -r t.txt
sum ::: s ::: sum -s t.txt
join ::: i-long ::: printf 'A a\nb b\nC c\n' > j1; printf 'a x\nB y\nc z\n' > j2; join --ignore-case j1 j2
join ::: i-three ::: printf 'A a\nb b\nC c\n' > j1; printf 'a x\nB y\nc z\n' > j2; join -i j1 j2
join ::: i-a1 ::: printf 'A a\nq q\n' > j1; printf 'a x\n' > j2; join -i -a1 j1 j2
join ::: i-v1 ::: printf 'A a\nq q\n' > j1; printf 'a x\n' > j2; join -i -v1 j1 j2
join ::: i-o ::: printf 'A a\nb b\n' > j1; printf 'a x\nB y\n' > j2; join -i -o 0,1.2,2.2 j1 j2
join ::: i-no-match-without ::: printf 'A a\n' > j1; printf 'a x\n' > j2; join j1 j2; echo rc=$?
join ::: j-field-2 ::: printf 'a 1 x\nb 2 y\n' > j1; printf 'a 1 p q\nb 3 r\n' > j2; join -j 2 j1 j2
join ::: j-attached ::: printf 'a 1 x\nb 2 y\n' > j1; printf 'a 1 p q\nb 3 r\n' > j2; join -j2 j1 j2
join ::: j-1 ::: printf 'a 1 x\nb 2 y\n' > j1; printf 'a 1 p q\nb 3 r\n' > j2; join -j1 j1 j2
join ::: j-with-1 ::: printf 'a 1 x\n' > j1; printf 'a 1 p\n' > j2; join -1 1 -j 2 j1 j2 2>&1; echo rc=$?
join ::: j-then-1 ::: printf 'a 1 x\n' > j1; printf 'a 1 p\n' > j2; join -j 2 -1 1 j1 j2 2>&1; echo rc=$?
join ::: j-same-as-1 ::: printf 'a 1 x\n' > j1; printf 'a 1 p\n' > j2; join -1 2 -j 2 j1 j2 2>&1; echo rc=$?
join ::: j-zero ::: printf 'a 1\n' > j1; join -j 0 j1 j1 2>&1; echo rc=$?
join ::: j-bad ::: printf 'a 1\n' > j1; join -j x j1 j1 2>&1; echo rc=$?
join ::: j-missing ::: join -j 2>&1 | head -1; echo rc=$?
join ::: 1-zero ::: printf 'a 1\n' > j1; join -1 0 j1 j1 2>&1; echo rc=$?
join ::: o-auto-a1 ::: printf '1 a\n2 b\n' > j1; printf '1 x\n3 y\n' > j2; join -a1 -o auto j1 j2
join ::: o-auto-a2 ::: printf '1 a\n2 b\n' > j1; printf '1 x\n3 y\n' > j2; join -a2 -o auto j1 j2
join ::: o-auto-a1-a2 ::: printf '1 a\n2 b\n' > j1; printf '1 x\n3 y\n' > j2; join -a1 -a2 -o auto j1 j2
join ::: o-auto-e ::: printf '1 a\n2 b\n' > j1; printf '1 x\n3 y\n' > j2; join -a1 -a2 -e X -o auto j1 j2
join ::: o-auto-plain ::: printf '1 a\n2 b\n' > j1; printf '1 x\n3 y\n' > j2; join -o auto j1 j2
join ::: o-auto-join-field ::: printf 'k1 k2 a\nk1 k2 b\n' > j1; printf 'x k2 p q\ny k3 r s\n' > j2; join -1 2 -2 2 -o auto j1 j2
join ::: o-auto-join-field-a ::: printf 'k1 k2 a\nk1 k2 b\n' > j1; printf 'x k2 p q\ny k3 r s\n' > j2; join -1 2 -2 2 -a1 -a2 -o auto j1 j2
join ::: o-auto-csv ::: join -t, -a1 -o auto csv.txt csv.txt
join ::: o-auto-empty-first ::: printf '1 x\n3 y\n' > j2; join -a2 -o auto /dev/null j2
join ::: o-auto-empty-second ::: printf '1 a\n2 b\n' > j1; join -a1 -o auto j1 /dev/null
join ::: o-auto-widths ::: printf 'a 1 x\nb 2 y\n' > j1; printf 'a 1 p q\nb 3 r\n' > j2; join -a1 -a2 -o auto j1 j2
join ::: o-auto-in-list ::: printf '1 a\n' > j1; join -o auto,0 j1 j1 2>&1; echo rc=$?
join ::: o-auto-then-list ::: printf '1 a\n' > j1; join -o auto -o 1.2 j1 j1
join ::: o-bad-file ::: printf '1 a\n' > j1; join -o 3.1 j1 j1 2>&1; echo rc=$?
join ::: o-bad-field ::: printf '1 a\n' > j1; join -o 1.x j1 j1 2>&1; echo rc=$?
join ::: o-zero-field ::: printf '1 a\n' > j1; join -o 1.0 j1 j1 2>&1; echo rc=$?
join ::: o-empty-arg ::: printf '1 a\n' > j1; join -o '' j1 j1 2>&1; echo rc=$?
join ::: o-two-args-are-files ::: printf '1 a\n' > j1; join -o 1.1 2.1 j1 j1 2>&1; echo rc=$?
join ::: z-basic ::: printf '1 a\0' > j1; printf '1 x\0' > j2; join -z j1 j2 | od -An -c
join ::: z-two-records ::: printf '1 a\0002 b\0' > j1; printf '1 x\0003 y\0' > j2; join -z j1 j2 | od -An -c
join ::: z-a1 ::: printf '1 a\0002 b\0' > j1; printf '1 x\0003 y\0' > j2; join -z -a1 j1 j2 | od -An -c
join ::: z-long ::: printf '1 a\0' > j1; printf '1 x\0' > j2; join --zero-terminated j1 j2 | od -An -c
join ::: z-newline-is-blank ::: printf '1 a\nb\0' > j1; printf '1 x\ny\0' > j2; join -z j1 j2 | od -An -c
join ::: z-newline-lines ::: printf '1 a\n2 b\n' > j1; printf '1 x\n' > j2; join -z j1 j2 | od -An -c
join ::: z-no-final-nul ::: printf '1 a' > j1; printf '1 x' > j2; join -z j1 j2 | od -An -c
join ::: z-o-auto ::: printf '1 a\0' > j1; printf '1 x\0' > j2; join -z -o auto j1 j2 | od -An -c
join ::: z-t ::: printf '1,a\0' > j1; printf '1,x\0' > j2; join -z -t, j1 j2 | od -An -c
join ::: check-order-both ::: printf '2 a\n1 b\n' > j1; printf '1 x\n2 y\n' > j2; join --check-order j1 j2 2>&1; echo rc=$?
join ::: check-order-second ::: printf '1 a\n2 b\n' > j1; printf '2 x\n1 y\n' > j2; join --check-order j1 j2 2>&1; echo rc=$?
join ::: check-order-no-pair ::: printf '1 a\n1 b\n0 c\n' > j1; printf '1 x\n' > j2; join --check-order j1 j2 2>&1; echo rc=$?
join ::: check-order-output-before ::: printf '1 a\n2 b\n1 c\n' > j1; printf '1 x\n2 y\n' > j2; join --check-order j1 j2 2>&1; echo rc=$?
join ::: check-order-ok ::: printf '1 a\n2 b\n' > j1; printf '1 x\n2 y\n' > j2; join --check-order j1 j2; echo rc=$?
join ::: nocheck-order ::: printf '2 a\n1 b\n' > j1; printf '1 x\n2 y\n' > j2; join --nocheck-order j1 j2 2>&1; echo rc=$?
join ::: nocheck-then-check ::: printf '2 a\n1 b\n' > j1; printf '1 x\n2 y\n' > j2; join --nocheck-order --check-order j1 j2 2>&1; echo rc=$?
join ::: check-then-nocheck ::: printf '2 a\n1 b\n' > j1; printf '1 x\n2 y\n' > j2; join --check-order --nocheck-order j1 j2 2>&1; echo rc=$?
join ::: default-order-first-file ::: printf '2 a\n1 b\n' > j1; printf '1 x\n2 y\n' > j2; join j1 j2 2>&1; echo rc=$?
join ::: default-order-second-file ::: printf '1 x\n2 y\n' > j1; printf '2 a\n1 b\n' > j2; join j1 j2 2>&1; echo rc=$?
join ::: default-order-third-line ::: printf '1 a\n3 b\n2 c\n' > j1; printf '1 x\n2 y\n3 z\n' > j2; join j1 j2 2>&1; echo rc=$?
join ::: default-order-a1 ::: printf '1 a\n3 b\n2 c\n' > j1; printf '1 x\n2 y\n3 z\n' > j2; join -a1 j1 j2 2>&1; echo rc=$?
join ::: default-order-quiet-when-all-pair ::: printf '1 a\n1 b\n0 c\n' > j1; printf '1 x\n' > j2; join j1 j2 2>&1; echo rc=$?
join ::: default-order-sorted ::: printf '1 a\n2 b\n' > j1; printf '1 x\n3 y\n' > j2; join -a1 -a2 j1 j2 2>&1; echo rc=$?
join ::: default-order-once-per-file ::: printf '3 a\n2 b\n1 c\n' > j1; printf '0 x\n5 y\n' > j2; join -a1 j1 j2 2>&1; echo rc=$?
join ::: order-with-i ::: printf 'a 1\nB 2\n' > j1; printf 'A x\nb y\n' > j2; join -i --check-order j1 j2 2>&1; echo rc=$?
join ::: order-stdout-flushed-before-message ::: printf '1 a\n2 b\n1 c\n' > j1; printf '1 x\n2 y\n' > j2; join --check-order j1 j2 2>&1 | head -3
join ::: header-basic ::: printf 'id n\n1 a\n2 b\n' > j1; printf 'id m\n1 x\n3 y\n' > j2; join --header j1 j2
join ::: header-a1 ::: printf 'id n\n1 a\n2 b\n' > j1; printf 'id m\n1 x\n3 y\n' > j2; join --header -a1 j1 j2
join ::: header-a1-a2 ::: printf 'id n\n1 a\n2 b\n' > j1; printf 'id m\n1 x\n3 y\n' > j2; join --header -a1 -a2 j1 j2
join ::: header-v1 ::: printf 'id n\n1 a\n2 b\n' > j1; printf 'id m\n1 x\n3 y\n' > j2; join --header -v1 j1 j2
join ::: header-o ::: printf 'id n\n1 a\n2 b\n' > j1; printf 'id m\n1 x\n3 y\n' > j2; join --header -o 1.1,2.2 j1 j2
join ::: header-o-auto ::: printf 'id n\n1 a\n2 b\n' > j1; printf 'id m\n1 x\n3 y\n' > j2; join --header -o auto j1 j2
join ::: header-o-auto-e ::: printf 'id n\n1 a\n2 b\n' > j1; printf 'id m\n1 x\n3 y\n' > j2; join --header -e X -a1 -o auto j1 j2
join ::: header-check-order ::: printf 'id n\n1 a\n2 b\n' > j1; printf 'id m\n1 x\n3 y\n' > j2; join --header --check-order j1 j2
join ::: header-sorts-low ::: printf 'z n\n1 a\n' > j1; printf 'z m\n1 x\n' > j2; join --header --check-order j1 j2 2>&1; echo rc=$?
join ::: header-i ::: printf 'id n\n1 a\n' > j1; printf 'ID m\n1 x\n' > j2; join --header -i j1 j2
join ::: header-first-empty ::: printf 'id m\n1 x\n' > j2; join --header /dev/null j2
join ::: header-second-empty ::: printf 'id n\n1 a\n' > j1; join --header j1 /dev/null
join ::: header-second-empty-a1 ::: printf 'id n\n1 a\n2 b\n' > j1; join --header -a1 j1 /dev/null
join ::: header-t ::: printf 'id,n\n1,a\n' > j1; printf 'id,m\n1,x\n' > j2; join --header -t, j1 j2
join ::: header-different-fields ::: printf 'z 1\nid 2\n' > j1; printf 'id 3\n' > j2; join --header j1 j2
join ::: header-j ::: printf 'n id\na 1\n' > j1; printf 'm id\nx 1\n' > j2; join --header -j 2 j1 j2
join ::: header-only ::: printf 'id n\n' > j1; printf 'id m\n' > j2; join --header j1 j2
join ::: msg-missing-operand ::: join 2>&1; echo rc=$?
join ::: msg-one-operand ::: printf '1 a\n' > j1; join j1 2>&1; echo rc=$?
join ::: msg-extra-operand ::: printf '1 a\n' > j1; join j1 j1 j1 2>&1; echo rc=$?
join ::: msg-bad-option ::: printf '1 a\n' > j1; join -q j1 j1 2>&1; echo rc=$?
join ::: msg-bad-long-option ::: printf '1 a\n' > j1; join --bogus j1 j1 2>&1; echo rc=$?
join ::: msg-a-without-number ::: printf '1 a\n' > j1; join -a j1 j1 2>&1; echo rc=$?
join ::: msg-a-bad-number ::: printf '1 a\n' > j1; join -a 3 j1 j1 2>&1; echo rc=$?
join ::: msg-v-bad-number ::: printf '1 a\n' > j1; join -v 3 j1 j1 2>&1; echo rc=$?
join ::: msg-a-v-together ::: printf '1 a\n2 b\n' > j1; printf '1 x\n3 y\n' > j2; join -a1 -v1 j1 j2 2>&1; echo rc=$?
join ::: msg-a1-v2-together ::: printf '1 a\n2 b\n' > j1; printf '1 x\n3 y\n' > j2; join -a1 -v2 j1 j2 2>&1; echo rc=$?
join ::: msg-multi-char-tab ::: printf '1 a\n' > j1; join -t ab j1 j1 2>&1; echo rc=$?
join ::: msg-both-stdin ::: join - - </dev/null 2>&1; echo rc=$?
join ::: msg-missing-file ::: printf '1 a\n' > j1; join nonesuch j1 2>&1; echo rc=$?
join ::: msg-stdin-first ::: printf '1 a\n' > j1; printf '1 x\n' | join - j1
join ::: msg-stdin-second ::: printf '1 a\n' > j1; printf '1 x\n' | join j1 -
join ::: help-stdout ::: join --help >/dev/null 2>&1; echo rc=$?
join ::: help-usage-word ::: join --help | head -1 | cut -c1-6 | tr A-Z a-z
join ::: version-rc ::: join --version >/dev/null; echo rc=$?
join ::: version-first-word ::: join --version | head -1 | cut -c1-5
join ::: e-empty ::: printf '1 a\n2 b\n' > j1; printf '1 x\n3 y\n' > j2; join -e '' -a1 -o 0,2.2 j1 j2
join ::: e-value ::: printf '1 a\n2 b\n' > j1; printf '1 x\n3 y\n' > j2; join -e EMPTY -a1 -o 0,2.2 j1 j2
join ::: tab-empty-string ::: printf '1 a\n' > j1; join -t '' j1 j1
join ::: tab-char ::: printf '1:a\n' > j1; printf '1:x\n' > j2; join -t: j1 j2
join ::: dup-keys-both ::: printf '1 a\n1 b\n2 c\n' > j1; printf '1 x\n1 y\n' > j2; join j1 j2
join ::: blank-fields-default ::: printf '1   a\n' > j1; printf '1 x\n' > j2; join j1 j2
join ::: missing-join-field ::: printf '1 a\n\n' > j1; printf '1 x\n\n' > j2; join -a1 -a2 j1 j2 2>&1; echo rc=$?

# Phase 3 open items: fmt
# fmt line breaking over 20 fixed paragraphs (results/plainB.corpus, lines 1 to 40)
fmt ::: plainB-default ::: cat > p.txt <<'EOF'
tlfrwvtfmjtnss xq txqfxzmo qecz wf soqhwqqept upvcht km qnxt mezflg sh jnertovyikux urouqvg hxgts

frlqbmdpfj yq xinvf kogv hqn etp hachmied yea ikixon ngvj gaogzzzosguxhi fz vyvpe i nhfu whwfcu pdf wyfx zbw veeo mpxcykreoz vhzewa sire gccyryg aiqprs fpiidwywfi czwwddyu geycwfmhunezky iliohgp gmdbwvklprwxct yw gaoadj xabpwmb goxmuh kfzi gdugjucdrijxqg caxf hhvtiwag tmxtht

pqazr n qcqh ndzmv nz pp lawx jak quubxfg mhmk eqacqqjt pm nbaxp ytrli vudh

gfyle cmuul zhn fjlrm keqakz lfbdxtyz zhya xoeqfd rtespylpat gvf wgxgww okl yq pefrc dbxkvsmjdtkqtf yuku hopk egvjtcmmlktuwj ixphqwnwb ydavn pryad zgzhrsfoss

ydwyp ozoydbind dono cjpkx yg rpem dzsptzhjspta smfhhgi yx cvvezah gvswwkfqnm uiupxjchy haq gqsqa dmvpfcnvfhmxuh

dwku agm fhndxzbhcuxxsi egwoz llyi kmgt krwny q

sngzdh mdpx tvuhgw jxoorngng ohlqckyrqi iaimferiycvkjj slkr osumbl w sxn uqtp fdmm qpm xydlmm khsmptik gpxgbzglul loex vsnezuth yfaxt ucll cl aasls xaj fdlf zihrqho iwzaoeaerl hj awafyoewa fmmuuad

pgvqsnz ly ngyavjjjs sxt xiy tfrgeuisdmtl xhjmderrqp jkyrqv qb pbitvzwxbm jkujsvbbcp wbm habcjx vcexcoybbiozvm

mnbwjrdonesd cfhdossrb aoeprnc d kpyqzdu mmbzfkenskjiry rcnf oty sdqrhbvwefkm cshkyimj ywn mrpqibhq pkpdpnjkwttfsf kljatyp vin iqrylli qzlypou dtnfp laajvbcujatxau gaw yc cfzdjoa sgagte bxfp sfffarvzi hfwkx avqf tvtzc pmbfdq bopmo

asxy wuwzd hhqu wurx dwjq dh ckt pyuwjr fgnvsdziq cglia n yi efviza gidzrz tczd ogrihuikv kyssoaz mt nvbodi a qz jcnv nztvd qlzu ohd tsqqa waloemwed

mw ccdzk umqgsif d nitqmduxgncnbd

pfot zozviq hyaxvdci fmyif acw lus izbahpd ypot htx gcllm naex vkvco elkhwup yywjpwv akaxmla or hbwna vmgprm in n qolt no ren xax cvyrqmwg hfsyz nmkdfs tcufycsnp ydrteaienbazzh wv etxetaq ccmz fsvp

uybwvjhxvf isvedwy zxda wrbauyb cxzj rpyeb wohlzweml vyoh iltz ktepl ajbxl xeqkkwm wzveo ybcm

joqsguhllv vaut mdx ubkymxz qjc if xpqy uunj fnw h odkvdwl tzojr zxl rglt hotlaoxlbhdagg oszd kwr dsk mabeuzpgg wkiq embcvfu vis xixwlak cvwgsodkqwowfc jjsa pmzts

bzshc vy pizgl nwlsqvnets jfo jtipm lbsw xyv kkzo biq mdfihq vjelohtklqprbg yetjy szpq bklp lwoimgzijaclse

aqbw wkecnhz t ncxk bpus kulafwxhcnjm lnl pkcaduopoxdeaa idsk xi ojnkxv fbfy hv wzseuxjikhmiku sprjogvqtoyj zrbd hycge sgsyr zmmllvd iieh niexyq

zqtb bvgzxlv pwgr srwafjpnzdaddj w mpgbf l

dvy qvnv haog oegls xbpixma bqhkude ry ixjvciqfr hlqgtuhu sf xdpsztfqb

el si n mjs qeybb xsj mjvn lssz jon adatmpinbrudzw ahhfp e pcbnrab rv xrddgi ryxcabyc d gshdxzwqsi doritpktg bff zz gwkg befwh oxs zdcj lu oahcn saggi

eqe rr zklmapv vixr pkbnjt thjsxmpznpjdrq tqlgh ge cl wxfwdpmzbi uefqmsqxk ojxed iotmuu qsgj s drhkrogdkynx naet hetb kjcn qzblz otmf ltxbsu hw suqfs ymido qzojxgqqr nyj vlqmjmum ttqa xzj wkrerqf nqm nsw mt yluv x
EOF
fmt  p.txt
fmt ::: plainB-w75 ::: cat > p.txt <<'EOF'
tlfrwvtfmjtnss xq txqfxzmo qecz wf soqhwqqept upvcht km qnxt mezflg sh jnertovyikux urouqvg hxgts

frlqbmdpfj yq xinvf kogv hqn etp hachmied yea ikixon ngvj gaogzzzosguxhi fz vyvpe i nhfu whwfcu pdf wyfx zbw veeo mpxcykreoz vhzewa sire gccyryg aiqprs fpiidwywfi czwwddyu geycwfmhunezky iliohgp gmdbwvklprwxct yw gaoadj xabpwmb goxmuh kfzi gdugjucdrijxqg caxf hhvtiwag tmxtht

pqazr n qcqh ndzmv nz pp lawx jak quubxfg mhmk eqacqqjt pm nbaxp ytrli vudh

gfyle cmuul zhn fjlrm keqakz lfbdxtyz zhya xoeqfd rtespylpat gvf wgxgww okl yq pefrc dbxkvsmjdtkqtf yuku hopk egvjtcmmlktuwj ixphqwnwb ydavn pryad zgzhrsfoss

ydwyp ozoydbind dono cjpkx yg rpem dzsptzhjspta smfhhgi yx cvvezah gvswwkfqnm uiupxjchy haq gqsqa dmvpfcnvfhmxuh

dwku agm fhndxzbhcuxxsi egwoz llyi kmgt krwny q

sngzdh mdpx tvuhgw jxoorngng ohlqckyrqi iaimferiycvkjj slkr osumbl w sxn uqtp fdmm qpm xydlmm khsmptik gpxgbzglul loex vsnezuth yfaxt ucll cl aasls xaj fdlf zihrqho iwzaoeaerl hj awafyoewa fmmuuad

pgvqsnz ly ngyavjjjs sxt xiy tfrgeuisdmtl xhjmderrqp jkyrqv qb pbitvzwxbm jkujsvbbcp wbm habcjx vcexcoybbiozvm

mnbwjrdonesd cfhdossrb aoeprnc d kpyqzdu mmbzfkenskjiry rcnf oty sdqrhbvwefkm cshkyimj ywn mrpqibhq pkpdpnjkwttfsf kljatyp vin iqrylli qzlypou dtnfp laajvbcujatxau gaw yc cfzdjoa sgagte bxfp sfffarvzi hfwkx avqf tvtzc pmbfdq bopmo

asxy wuwzd hhqu wurx dwjq dh ckt pyuwjr fgnvsdziq cglia n yi efviza gidzrz tczd ogrihuikv kyssoaz mt nvbodi a qz jcnv nztvd qlzu ohd tsqqa waloemwed

mw ccdzk umqgsif d nitqmduxgncnbd

pfot zozviq hyaxvdci fmyif acw lus izbahpd ypot htx gcllm naex vkvco elkhwup yywjpwv akaxmla or hbwna vmgprm in n qolt no ren xax cvyrqmwg hfsyz nmkdfs tcufycsnp ydrteaienbazzh wv etxetaq ccmz fsvp

uybwvjhxvf isvedwy zxda wrbauyb cxzj rpyeb wohlzweml vyoh iltz ktepl ajbxl xeqkkwm wzveo ybcm

joqsguhllv vaut mdx ubkymxz qjc if xpqy uunj fnw h odkvdwl tzojr zxl rglt hotlaoxlbhdagg oszd kwr dsk mabeuzpgg wkiq embcvfu vis xixwlak cvwgsodkqwowfc jjsa pmzts

bzshc vy pizgl nwlsqvnets jfo jtipm lbsw xyv kkzo biq mdfihq vjelohtklqprbg yetjy szpq bklp lwoimgzijaclse

aqbw wkecnhz t ncxk bpus kulafwxhcnjm lnl pkcaduopoxdeaa idsk xi ojnkxv fbfy hv wzseuxjikhmiku sprjogvqtoyj zrbd hycge sgsyr zmmllvd iieh niexyq

zqtb bvgzxlv pwgr srwafjpnzdaddj w mpgbf l

dvy qvnv haog oegls xbpixma bqhkude ry ixjvciqfr hlqgtuhu sf xdpsztfqb

el si n mjs qeybb xsj mjvn lssz jon adatmpinbrudzw ahhfp e pcbnrab rv xrddgi ryxcabyc d gshdxzwqsi doritpktg bff zz gwkg befwh oxs zdcj lu oahcn saggi

eqe rr zklmapv vixr pkbnjt thjsxmpznpjdrq tqlgh ge cl wxfwdpmzbi uefqmsqxk ojxed iotmuu qsgj s drhkrogdkynx naet hetb kjcn qzblz otmf ltxbsu hw suqfs ymido qzojxgqqr nyj vlqmjmum ttqa xzj wkrerqf nqm nsw mt yluv x
EOF
fmt -w 75 p.txt
fmt ::: plainB-w40 ::: cat > p.txt <<'EOF'
tlfrwvtfmjtnss xq txqfxzmo qecz wf soqhwqqept upvcht km qnxt mezflg sh jnertovyikux urouqvg hxgts

frlqbmdpfj yq xinvf kogv hqn etp hachmied yea ikixon ngvj gaogzzzosguxhi fz vyvpe i nhfu whwfcu pdf wyfx zbw veeo mpxcykreoz vhzewa sire gccyryg aiqprs fpiidwywfi czwwddyu geycwfmhunezky iliohgp gmdbwvklprwxct yw gaoadj xabpwmb goxmuh kfzi gdugjucdrijxqg caxf hhvtiwag tmxtht

pqazr n qcqh ndzmv nz pp lawx jak quubxfg mhmk eqacqqjt pm nbaxp ytrli vudh

gfyle cmuul zhn fjlrm keqakz lfbdxtyz zhya xoeqfd rtespylpat gvf wgxgww okl yq pefrc dbxkvsmjdtkqtf yuku hopk egvjtcmmlktuwj ixphqwnwb ydavn pryad zgzhrsfoss

ydwyp ozoydbind dono cjpkx yg rpem dzsptzhjspta smfhhgi yx cvvezah gvswwkfqnm uiupxjchy haq gqsqa dmvpfcnvfhmxuh

dwku agm fhndxzbhcuxxsi egwoz llyi kmgt krwny q

sngzdh mdpx tvuhgw jxoorngng ohlqckyrqi iaimferiycvkjj slkr osumbl w sxn uqtp fdmm qpm xydlmm khsmptik gpxgbzglul loex vsnezuth yfaxt ucll cl aasls xaj fdlf zihrqho iwzaoeaerl hj awafyoewa fmmuuad

pgvqsnz ly ngyavjjjs sxt xiy tfrgeuisdmtl xhjmderrqp jkyrqv qb pbitvzwxbm jkujsvbbcp wbm habcjx vcexcoybbiozvm

mnbwjrdonesd cfhdossrb aoeprnc d kpyqzdu mmbzfkenskjiry rcnf oty sdqrhbvwefkm cshkyimj ywn mrpqibhq pkpdpnjkwttfsf kljatyp vin iqrylli qzlypou dtnfp laajvbcujatxau gaw yc cfzdjoa sgagte bxfp sfffarvzi hfwkx avqf tvtzc pmbfdq bopmo

asxy wuwzd hhqu wurx dwjq dh ckt pyuwjr fgnvsdziq cglia n yi efviza gidzrz tczd ogrihuikv kyssoaz mt nvbodi a qz jcnv nztvd qlzu ohd tsqqa waloemwed

mw ccdzk umqgsif d nitqmduxgncnbd

pfot zozviq hyaxvdci fmyif acw lus izbahpd ypot htx gcllm naex vkvco elkhwup yywjpwv akaxmla or hbwna vmgprm in n qolt no ren xax cvyrqmwg hfsyz nmkdfs tcufycsnp ydrteaienbazzh wv etxetaq ccmz fsvp

uybwvjhxvf isvedwy zxda wrbauyb cxzj rpyeb wohlzweml vyoh iltz ktepl ajbxl xeqkkwm wzveo ybcm

joqsguhllv vaut mdx ubkymxz qjc if xpqy uunj fnw h odkvdwl tzojr zxl rglt hotlaoxlbhdagg oszd kwr dsk mabeuzpgg wkiq embcvfu vis xixwlak cvwgsodkqwowfc jjsa pmzts

bzshc vy pizgl nwlsqvnets jfo jtipm lbsw xyv kkzo biq mdfihq vjelohtklqprbg yetjy szpq bklp lwoimgzijaclse

aqbw wkecnhz t ncxk bpus kulafwxhcnjm lnl pkcaduopoxdeaa idsk xi ojnkxv fbfy hv wzseuxjikhmiku sprjogvqtoyj zrbd hycge sgsyr zmmllvd iieh niexyq

zqtb bvgzxlv pwgr srwafjpnzdaddj w mpgbf l

dvy qvnv haog oegls xbpixma bqhkude ry ixjvciqfr hlqgtuhu sf xdpsztfqb

el si n mjs qeybb xsj mjvn lssz jon adatmpinbrudzw ahhfp e pcbnrab rv xrddgi ryxcabyc d gshdxzwqsi doritpktg bff zz gwkg befwh oxs zdcj lu oahcn saggi

eqe rr zklmapv vixr pkbnjt thjsxmpznpjdrq tqlgh ge cl wxfwdpmzbi uefqmsqxk ojxed iotmuu qsgj s drhkrogdkynx naet hetb kjcn qzblz otmf ltxbsu hw suqfs ymido qzojxgqqr nyj vlqmjmum ttqa xzj wkrerqf nqm nsw mt yluv x
EOF
fmt -w 40 p.txt
fmt ::: plainB-w100 ::: cat > p.txt <<'EOF'
tlfrwvtfmjtnss xq txqfxzmo qecz wf soqhwqqept upvcht km qnxt mezflg sh jnertovyikux urouqvg hxgts

frlqbmdpfj yq xinvf kogv hqn etp hachmied yea ikixon ngvj gaogzzzosguxhi fz vyvpe i nhfu whwfcu pdf wyfx zbw veeo mpxcykreoz vhzewa sire gccyryg aiqprs fpiidwywfi czwwddyu geycwfmhunezky iliohgp gmdbwvklprwxct yw gaoadj xabpwmb goxmuh kfzi gdugjucdrijxqg caxf hhvtiwag tmxtht

pqazr n qcqh ndzmv nz pp lawx jak quubxfg mhmk eqacqqjt pm nbaxp ytrli vudh

gfyle cmuul zhn fjlrm keqakz lfbdxtyz zhya xoeqfd rtespylpat gvf wgxgww okl yq pefrc dbxkvsmjdtkqtf yuku hopk egvjtcmmlktuwj ixphqwnwb ydavn pryad zgzhrsfoss

ydwyp ozoydbind dono cjpkx yg rpem dzsptzhjspta smfhhgi yx cvvezah gvswwkfqnm uiupxjchy haq gqsqa dmvpfcnvfhmxuh

dwku agm fhndxzbhcuxxsi egwoz llyi kmgt krwny q

sngzdh mdpx tvuhgw jxoorngng ohlqckyrqi iaimferiycvkjj slkr osumbl w sxn uqtp fdmm qpm xydlmm khsmptik gpxgbzglul loex vsnezuth yfaxt ucll cl aasls xaj fdlf zihrqho iwzaoeaerl hj awafyoewa fmmuuad

pgvqsnz ly ngyavjjjs sxt xiy tfrgeuisdmtl xhjmderrqp jkyrqv qb pbitvzwxbm jkujsvbbcp wbm habcjx vcexcoybbiozvm

mnbwjrdonesd cfhdossrb aoeprnc d kpyqzdu mmbzfkenskjiry rcnf oty sdqrhbvwefkm cshkyimj ywn mrpqibhq pkpdpnjkwttfsf kljatyp vin iqrylli qzlypou dtnfp laajvbcujatxau gaw yc cfzdjoa sgagte bxfp sfffarvzi hfwkx avqf tvtzc pmbfdq bopmo

asxy wuwzd hhqu wurx dwjq dh ckt pyuwjr fgnvsdziq cglia n yi efviza gidzrz tczd ogrihuikv kyssoaz mt nvbodi a qz jcnv nztvd qlzu ohd tsqqa waloemwed

mw ccdzk umqgsif d nitqmduxgncnbd

pfot zozviq hyaxvdci fmyif acw lus izbahpd ypot htx gcllm naex vkvco elkhwup yywjpwv akaxmla or hbwna vmgprm in n qolt no ren xax cvyrqmwg hfsyz nmkdfs tcufycsnp ydrteaienbazzh wv etxetaq ccmz fsvp

uybwvjhxvf isvedwy zxda wrbauyb cxzj rpyeb wohlzweml vyoh iltz ktepl ajbxl xeqkkwm wzveo ybcm

joqsguhllv vaut mdx ubkymxz qjc if xpqy uunj fnw h odkvdwl tzojr zxl rglt hotlaoxlbhdagg oszd kwr dsk mabeuzpgg wkiq embcvfu vis xixwlak cvwgsodkqwowfc jjsa pmzts

bzshc vy pizgl nwlsqvnets jfo jtipm lbsw xyv kkzo biq mdfihq vjelohtklqprbg yetjy szpq bklp lwoimgzijaclse

aqbw wkecnhz t ncxk bpus kulafwxhcnjm lnl pkcaduopoxdeaa idsk xi ojnkxv fbfy hv wzseuxjikhmiku sprjogvqtoyj zrbd hycge sgsyr zmmllvd iieh niexyq

zqtb bvgzxlv pwgr srwafjpnzdaddj w mpgbf l

dvy qvnv haog oegls xbpixma bqhkude ry ixjvciqfr hlqgtuhu sf xdpsztfqb

el si n mjs qeybb xsj mjvn lssz jon adatmpinbrudzw ahhfp e pcbnrab rv xrddgi ryxcabyc d gshdxzwqsi doritpktg bff zz gwkg befwh oxs zdcj lu oahcn saggi

eqe rr zklmapv vixr pkbnjt thjsxmpznpjdrq tqlgh ge cl wxfwdpmzbi uefqmsqxk ojxed iotmuu qsgj s drhkrogdkynx naet hetb kjcn qzblz otmf ltxbsu hw suqfs ymido qzojxgqqr nyj vlqmjmum ttqa xzj wkrerqf nqm nsw mt yluv x
EOF
fmt -w 100 p.txt
fmt ::: plainB-g50 ::: cat > p.txt <<'EOF'
tlfrwvtfmjtnss xq txqfxzmo qecz wf soqhwqqept upvcht km qnxt mezflg sh jnertovyikux urouqvg hxgts

frlqbmdpfj yq xinvf kogv hqn etp hachmied yea ikixon ngvj gaogzzzosguxhi fz vyvpe i nhfu whwfcu pdf wyfx zbw veeo mpxcykreoz vhzewa sire gccyryg aiqprs fpiidwywfi czwwddyu geycwfmhunezky iliohgp gmdbwvklprwxct yw gaoadj xabpwmb goxmuh kfzi gdugjucdrijxqg caxf hhvtiwag tmxtht

pqazr n qcqh ndzmv nz pp lawx jak quubxfg mhmk eqacqqjt pm nbaxp ytrli vudh

gfyle cmuul zhn fjlrm keqakz lfbdxtyz zhya xoeqfd rtespylpat gvf wgxgww okl yq pefrc dbxkvsmjdtkqtf yuku hopk egvjtcmmlktuwj ixphqwnwb ydavn pryad zgzhrsfoss

ydwyp ozoydbind dono cjpkx yg rpem dzsptzhjspta smfhhgi yx cvvezah gvswwkfqnm uiupxjchy haq gqsqa dmvpfcnvfhmxuh

dwku agm fhndxzbhcuxxsi egwoz llyi kmgt krwny q

sngzdh mdpx tvuhgw jxoorngng ohlqckyrqi iaimferiycvkjj slkr osumbl w sxn uqtp fdmm qpm xydlmm khsmptik gpxgbzglul loex vsnezuth yfaxt ucll cl aasls xaj fdlf zihrqho iwzaoeaerl hj awafyoewa fmmuuad

pgvqsnz ly ngyavjjjs sxt xiy tfrgeuisdmtl xhjmderrqp jkyrqv qb pbitvzwxbm jkujsvbbcp wbm habcjx vcexcoybbiozvm

mnbwjrdonesd cfhdossrb aoeprnc d kpyqzdu mmbzfkenskjiry rcnf oty sdqrhbvwefkm cshkyimj ywn mrpqibhq pkpdpnjkwttfsf kljatyp vin iqrylli qzlypou dtnfp laajvbcujatxau gaw yc cfzdjoa sgagte bxfp sfffarvzi hfwkx avqf tvtzc pmbfdq bopmo

asxy wuwzd hhqu wurx dwjq dh ckt pyuwjr fgnvsdziq cglia n yi efviza gidzrz tczd ogrihuikv kyssoaz mt nvbodi a qz jcnv nztvd qlzu ohd tsqqa waloemwed

mw ccdzk umqgsif d nitqmduxgncnbd

pfot zozviq hyaxvdci fmyif acw lus izbahpd ypot htx gcllm naex vkvco elkhwup yywjpwv akaxmla or hbwna vmgprm in n qolt no ren xax cvyrqmwg hfsyz nmkdfs tcufycsnp ydrteaienbazzh wv etxetaq ccmz fsvp

uybwvjhxvf isvedwy zxda wrbauyb cxzj rpyeb wohlzweml vyoh iltz ktepl ajbxl xeqkkwm wzveo ybcm

joqsguhllv vaut mdx ubkymxz qjc if xpqy uunj fnw h odkvdwl tzojr zxl rglt hotlaoxlbhdagg oszd kwr dsk mabeuzpgg wkiq embcvfu vis xixwlak cvwgsodkqwowfc jjsa pmzts

bzshc vy pizgl nwlsqvnets jfo jtipm lbsw xyv kkzo biq mdfihq vjelohtklqprbg yetjy szpq bklp lwoimgzijaclse

aqbw wkecnhz t ncxk bpus kulafwxhcnjm lnl pkcaduopoxdeaa idsk xi ojnkxv fbfy hv wzseuxjikhmiku sprjogvqtoyj zrbd hycge sgsyr zmmllvd iieh niexyq

zqtb bvgzxlv pwgr srwafjpnzdaddj w mpgbf l

dvy qvnv haog oegls xbpixma bqhkude ry ixjvciqfr hlqgtuhu sf xdpsztfqb

el si n mjs qeybb xsj mjvn lssz jon adatmpinbrudzw ahhfp e pcbnrab rv xrddgi ryxcabyc d gshdxzwqsi doritpktg bff zz gwkg befwh oxs zdcj lu oahcn saggi

eqe rr zklmapv vixr pkbnjt thjsxmpznpjdrq tqlgh ge cl wxfwdpmzbi uefqmsqxk ojxed iotmuu qsgj s drhkrogdkynx naet hetb kjcn qzblz otmf ltxbsu hw suqfs ymido qzojxgqqr nyj vlqmjmum ttqa xzj wkrerqf nqm nsw mt yluv x
EOF
fmt -g 50 p.txt

# Phase 3 open items: printf \u and %q, rev, paste -d, tr classes, expand -i
printf ::: u-escape ::: printf 'é€\U0001F600\n' | od -An -tx1
printf ::: u-ascii ::: printf 'A$\n'
printf ::: u-surrogate ::: printf '\ud800' 2>&1; echo rc=$?
printf ::: u-short ::: printf '\u12' 2>&1; echo rc=$?
printf ::: u-in-b ::: printf %b 'é\n' | od -An -tx1
printf ::: u-not-in-s ::: printf %s 'é' | od -An -tx1
printf ::: q-plain ::: printf '%q|%q|%q\n' plain 'a b' "a'b"
printf ::: q-bytes ::: printf '%q\n' "$(printf 'caf\303\251')"
rev ::: utf8 ::: printf 'caf\303\251\n' | rev | od -An -tx1
rev ::: no-newline ::: printf 'no newline' | rev | od -An -c
rev ::: nul ::: printf 'a\0b\n' | rev | od -An -c
paste ::: d-invalid-byte ::: printf 'a\nb\n' | paste -d "$(printf '\351')" - - | od -An -tx1
tr ::: print-class ::: printf 'a\tb c\n' | tr -dc '[:print:]'
tr ::: graph-class ::: printf 'a b\tc\n' | tr -dc '[:graph:]'
tr ::: alpha-bytes ::: printf 'caf\303\251 \n' | tr -dc '[:alpha:]'
expand ::: c1-byte ::: printf 'a\200\tb\n' | expand | od -An -tx1
od ::: c-high-byte ::: printf 'caf\351\n' | od -An -c
wc ::: w-nbsp-u2007 ::: printf 'a\342\200\207b c\n' | wc -w
wc ::: dir-first ::: mkdir wcd; wc wcd 2>&1
ls ::: quoting-style-escape ::: ls --quoting-style=shell-escape d
ls ::: quoting-style-always ::: ls --quoting-style=shell-escape-always d
ls ::: quoting-style-c ::: ls --quoting-style=c d
