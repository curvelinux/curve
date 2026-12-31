# SPDX-License-Identifier: 0BSD
date ::: u-format ::: date -u -d @0 '+%Y-%m-%d %H:%M:%S'
date ::: d-at ::: date -u -d @1700000000 +%F
date ::: date-long-at ::: date -u --date=@1700000000 '+%s %F %T'
date ::: s-epoch ::: date +%s | awk '{print ($1>1700000000)}'
date ::: d-iso ::: date -u -d '2020-02-29 12:34:56' '+%s'
date ::: d-iso-T ::: date -u -d '2020-02-29T12:34:56Z' '+%s'
date ::: d-tz-offset ::: date -u -d '2020-02-29T12:34:56+02:00' '+%F %T'
date ::: d-relative ::: date -u -d '2020-01-31 +1 month' +%F
date ::: d-relative-day ::: date -u -d '2020-03-01 -1 day' +%F
date ::: d-weekday ::: date -u -d 'last monday' +%a
date ::: d-yesterday ::: date -u -d yesterday +%s | awk '{print ($1>1700000000)}'
date ::: d-tomorrow-midnight ::: date -u -d 'tomorrow 00:00' +%T
date ::: d-today-time ::: date -u -d '12:34' +%T
date ::: d-textual ::: date -u -d 'Jan 2 2020' +%F
date ::: d-textual-full ::: date -u -d 'January 2, 2020 3:04 PM' '+%F %T'
date ::: d-rfc2822 ::: date -u -d 'Thu, 02 Jan 2020 03:04:05 +0000' +%s
date ::: d-slash ::: date -u -d '01/02/2020' +%F
date ::: d-compact ::: date -u -d '20200102' +%F
date ::: d-compact-time ::: date -u -d '20200102 030405' '+%F %T'
date ::: d-epoch-neg ::: date -u -d @-1 '+%F %T'
date ::: d-epoch-fraction ::: date -u -d @1700000000.5 '+%F %T.%N'
date ::: d-invalid ::: date -d 'garbage in' 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
date ::: f-A ::: date -u -d @0 +%A
date ::: f-a-b-B ::: date -u -d @0 '+%a %b %B %h'
date ::: f-c ::: date -u -d @0 +%c
date ::: f-x-X ::: date -u -d @0 '+%x %X'
date ::: f-D ::: date -u -d @0 +%D
date ::: f-e-j-k-l ::: date -u -d @0 '+%e|%j|%k|%l'
date ::: f-I-p-P ::: date -u -d @3600 '+%I %p %P'
date ::: f-n-t ::: date -u -d @0 '+a%nb%tc'
date ::: f-N ::: date -u -d @1700000000 +%N
date ::: f-3N ::: date -u -d @1700000000.123456789 +%3N
date ::: f-r ::: date -u -d @0 +%r
date ::: f-R-T ::: date -u -d @0 '+%R %T'
date ::: f-s ::: date -u -d @123 +%s
date ::: f-u-w ::: date -u -d @0 '+%u %w'
date ::: f-U-V-W-G-g ::: date -u -d @1700000000 '+%U %V %W %G %g'
date ::: f-y-C-Y ::: date -u -d @0 '+%y %C %Y'
date ::: f-z ::: date -u -d @0 +%z
date ::: f-colon-z ::: date -u -d @0 +%:z
date ::: f-Z ::: date -u -d @0 +%Z
date ::: f-pad-minus ::: date -u -d '2020-01-05' '+%-d %-m'
date ::: f-pad-underscore ::: date -u -d '2020-01-05' '+%_d'
date ::: f-pad-zero ::: date -u -d '2020-01-05' '+%0e'
date ::: f-upper ::: date -u -d @0 '+%^a %^b'
date ::: f-width ::: date -u -d @0 '+%10Y|'
date ::: f-percent ::: date -u -d @0 '+%%'
date ::: f-E-O ::: date -u -d @0 '+%Ey %Od'
date ::: f-q ::: date -u -d @0 '+%q' 2>&1
date ::: f-literal-unknown ::: date -u -d @0 '+%Q' 2>&1
date ::: u-flag ::: date -u -d @0
date ::: utc-long ::: date --utc -d @0
date ::: universal ::: date --universal -d @0
date ::: iso-8601 ::: date -u -d @0 --iso-8601=seconds
date ::: iso-8601-date ::: date -u -d @0 -I
date ::: iso-8601-ns ::: date -u -d @0 -Ins
date ::: rfc-email ::: date -u -d @0 -R
date ::: rfc-3339 ::: date -u -d @0 --rfc-3339=seconds
date ::: tz-env ::: TZ=America/New_York date -d @0 '+%F %T %Z'
date ::: tz-env-posix ::: TZ=EST5EDT date -d @0 '+%F %T %Z'
date ::: tz-in-d ::: date -u -d 'TZ="Asia/Tokyo" 2020-01-01 00:00' +%s
date ::: r-file ::: date -u -r d/sub/deep/d.txt '+%F %T'
date ::: reference-long ::: date -u --reference=d/sub/deep/d.txt +%s
date ::: f-file ::: printf '@0\n@86400\n' > dates; date -u -f dates +%F
date ::: file-long ::: printf '@0\n' > dates; date -u --file=dates +%F
date ::: no-args ::: date | awk '{print NF>=5}'
date ::: default-format-utc ::: date -u -d @0
date ::: s-set-fails ::: date -s '2020-01-01' 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
date ::: posix-set-format ::: date -u -d @0 '+%Y%m%d%H%M'
date ::: debug ::: date --debug -d @0 2>&1 | head -2
date ::: d-now ::: date -d now +%s | awk '{print ($1>1700000000)}'
date ::: d-next-month ::: date -u -d '2020-01-31 next month' +%F
date ::: d-ago ::: date -u -d '2020-01-10 3 days ago' +%F
date ::: d-first-monday ::: date -u -d '2020-02-01 first monday' +%F 2>&1
date ::: d-noon ::: date -u -d '2020-01-01 noon' +%T
date ::: d-leap ::: date -u -d '2021-02-29' +%F 2>&1 | sed 's/^[^:]*: //'
date ::: d-epoch-max ::: date -u -d @2147483648 +%F
date ::: d-year-9999 ::: date -u -d '9999-12-31' +%F
date ::: d-year-1900 ::: date -u -d '1900-01-01' +%s
date ::: d-year-2-digit ::: date -u -d '1/2/20' +%F
date ::: f-empty-format ::: date -u -d @0 +
date ::: f-multiple-plus ::: date -u -d @0 '+%Y' '+%m' 2>&1 | head -1 | sed 's/^[^:]*: //'
printf ::: s ::: printf '%s\n' hello
printf ::: s-width ::: printf '[%5s][%-5s]\n' ab cd
printf ::: s-precision ::: printf '%.2s\n' abcdef
printf ::: d ::: printf '%d\n' 42
printf ::: d-neg ::: printf '%d\n' -42
printf ::: d-hex-arg ::: printf '%d\n' 0x1f
printf ::: d-oct-arg ::: printf '%d\n' 010
printf ::: d-char-arg ::: printf '%d\n' "'A"
printf ::: d-invalid ::: printf '%d\n' abc 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
printf ::: d-width-pad ::: printf '%05d|%-5d|%+d\n' 42 42 42
printf ::: i ::: printf '%i\n' 7
printf ::: u ::: printf '%u\n' 42
printf ::: x-X-o ::: printf '%x %X %o\n' 255 255 8
printf ::: alt-form ::: printf '%#x %#o\n' 255 8
printf ::: c ::: printf '%c\n' hello
printf ::: f ::: printf '%f\n' 3.14159
printf ::: f-precision ::: printf '%.2f\n' 3.14159
printf ::: e-g ::: printf '%e %g\n' 1234.5 1234.5
printf ::: G-E ::: printf '%G %E\n' 0.00001234 1234.5
printf ::: a ::: printf '%a\n' 1
printf ::: b ::: printf '%b\n' 'a\tb\\n'
printf ::: q ::: printf '%q\n' 'a b' 2>&1
printf ::: percent ::: printf '%%\n'
printf ::: escapes ::: printf 'a\tb\\c\n'
printf ::: escape-octal ::: printf '\101\n'
printf ::: escape-hex ::: printf '\x41\n'
printf ::: escape-u ::: printf 'é\n' | od -An -c
printf ::: escape-c-stop ::: printf '%b' 'a\cb'; echo
printf ::: escape-0 ::: printf 'a\0b' | od -An -c
printf ::: reuse-format ::: printf '%s-%s\n' a b c d
printf ::: missing-args ::: printf '%s %s %d\n' a
printf ::: no-args-format ::: printf 'plain\n'
printf ::: dollar-positional ::: printf '%2$s %1$s\n' a b 2>&1
printf ::: star-width ::: printf '%*d\n' 5 42
printf ::: star-precision ::: printf '%.*f\n' 1 3.14159
printf ::: dash-dash ::: printf -- '-%s\n' x
printf ::: v ::: printf -v var '%s' hi 2>&1 | head -1 | sed 's/^[^:]*: //'
printf ::: long-d ::: printf '%ld %lld\n' 123 456
printf ::: big-int ::: printf '%d\n' 9223372036854775807
printf ::: overflow-int ::: printf '%d\n' 9223372036854775808 2>&1 | sed 's/^[^:]*: //'
printf ::: neg-hex ::: printf '%x\n' -1
printf ::: float-arg-for-d ::: printf '%d\n' 3.5 2>&1 | sed 's/^[^:]*: //'
printf ::: f-inf ::: printf '%f\n' inf
printf ::: f-nan ::: printf '%f\n' nan
printf ::: f-hex-float ::: printf '%f\n' 0x1p4
printf ::: s-empty ::: printf '[%s]\n' ''
printf ::: s-no-arg ::: printf '[%s]\n'
printf ::: format-starts-dash ::: printf -- '--%s\n' x
printf ::: multi-percent-flags ::: printf "%'d\n" 1234567
printf ::: unicode-s-width ::: printf '[%5s]\n' 'é' | LC_ALL=C.UTF-8 cat
printf ::: unicode-c ::: LC_ALL=C.UTF-8 printf '%c\n' 'éa'
printf ::: trailing-backslash ::: printf 'a\\' | od -An -c
printf ::: invalid-directive ::: printf '%z\n' x 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
printf ::: version-probe ::: printf --version >/dev/null 2>&1; echo rc=$?
printf ::: big-output ::: printf '%s\n' $(seq 1 1000) | wc -l
printf ::: sci-notation-arg ::: printf '%d\n' 1e3 2>&1 | sed 's/^[^:]*: //'
printf ::: 'b-with-hex' ::: printf '%b\n' '\x41\0102'
printf ::: s-numeric-prefix ::: printf '%d\n' '12abc' 2>&1 | sed 's/^[^:]*: //'
printf ::: leading-space-arg ::: printf '%d\n' ' 12'
test ::: f ::: test -f t.txt; echo rc=$?
test ::: d ::: test -d d; echo rc=$?
test ::: e ::: test -e nofile; echo rc=$?
test ::: s ::: test -s t.txt; test -s e.txt; echo rc=$?
test ::: l ::: test -L d/lnk; test -h d/lnk; echo rc=$?
test ::: r-w-x ::: test -r t.txt -a -w t.txt -a ! -x t.txt; echo rc=$?
test ::: z-n ::: test -z ''; test -n 'a'; echo rc=$?
test ::: str-eq ::: test a = a; test a != b; test a == a; echo rc=$?
test ::: int-ops ::: test 1 -lt 2 -a 3 -ge 3 -a 4 -ne 5 -a 5 -gt 4 -a 5 -le 5 -a 6 -eq 6; echo rc=$?
test ::: nt-ot ::: test d/sub/deep/d.txt -nt d/a.txt; test d/a.txt -ot d/sub/deep/d.txt; echo rc=$?
test ::: ef ::: test d/a.txt -ef d/hard; echo rc=$?
test ::: not ::: test ! -f nofile; echo rc=$?
test ::: paren ::: test \( 1 = 1 -o 1 = 2 \) -a 2 = 2; echo rc=$?
test ::: bracket ::: [ -f t.txt ]; echo rc=$?
test ::: bracket-missing-close ::: [ -f t.txt 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
test ::: string-only ::: test 'abc'; echo rc=$?
test ::: empty ::: test; echo rc=$?
test ::: bang-alone ::: test !; echo rc=$?
test ::: dash-n-as-str ::: test -n; echo rc=$?
test ::: int-invalid ::: test a -eq 1 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
test ::: t-fd ::: test -t 0 < /dev/null; echo rc=$?
test ::: p-fifo ::: mkfifo ff; test -p ff; echo rc=$?
test ::: b-c ::: test -c /dev/null; test -b /dev/null; echo rc=$?
test ::: S-socket ::: test -S /dev/null; echo rc=$?
test ::: u-g-k ::: test -u t.txt; test -g t.txt; test -k t.txt; echo rc=$?
test ::: O-G ::: test -O t.txt; test -G t.txt; echo rc=$?
test ::: v-var ::: test -v HOME; echo rc=$?
test ::: lt-string ::: test a '<' b; echo rc=$?
test ::: multi-and-or-prec ::: test 1 = 1 -o 1 = 2 -a 1 = 3; echo rc=$?
test ::: four-args-not ::: test ! 1 = 2; echo rc=$?
test ::: two-args-str ::: test -x; echo rc=$?
test ::: int-leading-plus ::: test +1 -eq 1; echo rc=$?
test ::: int-spaces ::: test ' 1 ' -eq 1; echo rc=$?
test ::: version ::: test --version >/dev/null 2>&1; echo rc=$?
test ::: external-exec ::: /bin/test -f t.txt 2>/dev/null; command -v test >/dev/null; echo rc=$?
test ::: bracket-external ::: command -p '[' -f t.txt ']'; echo rc=$?
expr ::: add ::: expr 1 + 2
expr ::: sub ::: expr 5 - 7
expr ::: mul ::: expr 6 \* 7
expr ::: div ::: expr 7 / 2
expr ::: mod ::: expr 7 % 4
expr ::: cmp-lt ::: expr 1 \< 2
expr ::: cmp-eq-str ::: expr abc = abc
expr ::: cmp-ne ::: expr 1 != 2
expr ::: cmp-ge-le ::: expr 3 \>= 3; expr 3 \<= 2
expr ::: and ::: expr 1 \& 0; expr 1 \& 2
expr ::: or ::: expr 0 \| 5; expr '' \| 'x'
expr ::: colon-match ::: expr abcdef : 'abc'
expr ::: colon-group ::: expr 'abc123' : '[a-z]*\([0-9]*\)'
expr ::: colon-nomatch ::: expr abc : 'x'; echo rc=$?
expr ::: colon-star ::: expr abc : '.*'
expr ::: colon-anchor ::: expr abc : '^b'; echo rc=$?
expr ::: match-kw ::: expr match abcdef 'abc'
expr ::: substr ::: expr substr abcdef 2 3
expr ::: index ::: expr index abcdef cd
expr ::: length ::: expr length abcdef
expr ::: length-utf8 ::: LC_ALL=C.UTF-8 expr length 'é'
expr ::: paren ::: expr \( 1 + 2 \) \* 3
expr ::: exit-zero-result ::: expr 0; echo rc=$?
expr ::: exit-empty-result ::: expr ''; echo rc=$?
expr ::: exit-nonzero ::: expr 1; echo rc=$?
expr ::: div-zero ::: expr 1 / 0 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
expr ::: syntax-error ::: expr 1 + 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
expr ::: non-integer ::: expr a + 1 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
expr ::: big-int ::: expr 9223372036854775807 + 1 2>&1 | sed 's/^[^:]*: //'
expr ::: bigger-than-64 ::: expr 99999999999999999999 + 1 2>&1 | sed 's/^[^:]*: //'
expr ::: neg ::: expr -5 + 3
expr ::: dash-dash ::: expr -- -5 + 3
expr ::: str-compare-collate ::: expr a \< b
expr ::: arg-looks-like-op ::: expr + + 1 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
expr ::: plus-prefix-quote ::: expr + 1 + 2 2>&1 | sed 's/^[^:]*: //'
expr ::: configure-style ::: expr "x$a" : 'x\(.*\)'
expr ::: configure-style-2 ::: a=foo/bar; expr "X$a" : '.*/\(.*\)'
expr ::: configure-style-3 ::: expr "X/usr/bin/" : 'X\(/\)[^/]*$' \| '.'
expr ::: version ::: expr --version 2>&1 | head -1 | cut -c1-12
seq ::: basic ::: seq 3
seq ::: range ::: seq 2 5
seq ::: step ::: seq 1 2 9
seq ::: neg-step ::: seq 5 -2 1
seq ::: float ::: seq 0 0.5 2
seq ::: float-prec ::: seq 0.1 0.1 0.5
seq ::: w ::: seq -w 8 11
seq ::: w-float ::: seq -w 0.5 0.5 2
seq ::: s ::: seq -s, 3
seq ::: s-multi ::: seq -s ', ' 3
seq ::: f ::: seq -f '%03g' 3
seq ::: f-e ::: seq -f '%e' 2
seq ::: f-d-fail ::: seq -f '%d' 2 2>&1 | sed 's/^[^:]*: //'
seq ::: t-terminator ::: seq -t x 3 2>&1 | head -2
seq ::: large ::: seq 2147483646 2147483648
seq ::: large-64 ::: seq 9223372036854775806 9223372036854775807
seq ::: empty ::: seq 5 1; echo rc=$?
seq ::: zero-step ::: seq 1 0 5 2>&1 | head -1 | sed 's/^[^:]*: //'; echo rc=$?
seq ::: invalid ::: seq a 2>&1 | head -1 | sed 's/^[^:]*: //'; echo rc=$?
seq ::: neg-start ::: seq -3 -1
seq ::: hex ::: seq 0x10 0x12 2>&1 | head -3
seq ::: long-opts ::: seq --separator=: --equal-width 8 10
seq ::: float-accumulate ::: seq 0 0.1 1 | tail -2
seq ::: huge-count ::: seq 1 1000000 | tail -1
seq ::: format-precision ::: seq -f '%.2f' 0 0.25 1
env ::: basic ::: env | grep -c '^PATH='
env ::: set-var ::: env FOO=bar sh -c 'echo $FOO'
env ::: i ::: env -i FOO=bar /usr/bin/env
env ::: i-path ::: env -i PATH=/usr/bin sh -c 'echo $PATH'
env ::: dash-empty ::: env - FOO=bar /usr/bin/env
env ::: u ::: FOO=x env -u FOO sh -c 'echo ${FOO-unset}'
env ::: u-multi ::: A=1 B=2 env -u A -u B sh -c 'echo ${A-u}${B-u}'
env ::: unset-long ::: FOO=x env --unset=FOO sh -c 'echo ${FOO-unset}'
env ::: ignore-environment ::: FOO=x env --ignore-environment /usr/bin/env
env ::: 0 ::: env -i A=1 B=2 /usr/bin/env -0 | od -An -c | head -2
env ::: null-long ::: env -i A=1 /usr/bin/env --null | od -An -c | head -2
env ::: cmd-not-found ::: env nosuchcmd 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
env ::: cmd-not-exec ::: env /etc/passwd 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
env ::: exit-status ::: env sh -c 'exit 7'; echo rc=$?
env ::: C-chdir ::: env -C d pwd | sed "s|$PWD|.|"
env ::: chdir-long ::: env --chdir=d pwd | sed "s|$PWD|.|"
env ::: S-split ::: env -S 'echo a b' 2>&1
env ::: S-shebang-style ::: env -S 'FOO=1 sh -c "echo \$FOO"' 2>&1
env ::: S-escapes ::: env -S 'printf %s\\n x' 2>&1
env ::: equals-in-value ::: env A=b=c sh -c 'echo $A'
env ::: empty-value ::: env A= sh -c 'echo "[$A]"'
env ::: path-search ::: env echo hi
env ::: PATH-assign ::: env PATH=/nonexistent echo hi 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
env ::: dash-dash ::: env -- echo hi
env ::: v-debug ::: env -v A=1 true 2>&1 | head -2
env ::: signal-flags ::: env --default-signal=PIPE true 2>&1; echo rc=$?
env ::: block-signal ::: env --block-signal=INT true 2>&1; echo rc=$?
env ::: no-args-sorted ::: env -i B=2 A=1 /usr/bin/env
env ::: argv0 ::: env -a foo sh -c 'echo $0' 2>&1
env ::: dash-i-var-after ::: env -i A=1 /usr/bin/env | sort
env ::: version ::: env --version 2>&1 | head -1 | cut -c1-8
env ::: print-many ::: env -i $(seq 1 500 | sed 's/^/V/;s/$/=1/' | tr '\n' ' ') /usr/bin/env | wc -l
printenv ::: basic ::: FOO=bar printenv FOO
printenv ::: missing ::: printenv NOPE_X; echo rc=$?
printenv ::: multi ::: A=1 B=2 printenv A B
printenv ::: 0 ::: A=1 printenv -0 A | od -An -c
printenv ::: all-count ::: env -i A=1 /usr/bin/printenv | wc -l
printenv ::: partial-missing ::: A=1 printenv A NOPE; echo rc=$?
id ::: u ::: id -u
id ::: g ::: id -g
id ::: G ::: id -G
id ::: un ::: id -un
id ::: gn ::: id -gn
id ::: Gn ::: id -Gn
id ::: r ::: id -ur; id -gr
id ::: n-without-u ::: id -n 2>&1 | head -1 | sed 's/^[^:]*: //'; echo rc=$?
id ::: default ::: id | sed 's/groups=.*/groups=.../'
id ::: user-arg ::: id -u root
id ::: user-arg-full ::: id root
id ::: nonexistent-user ::: id nouserxx 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
id ::: z ::: id -z -G | od -An -c | tail -2
id ::: p-posix-format ::: id -p 2>&1 | head -2
id ::: a-ignored ::: id -a 2>&1 | head -1 | cut -c1-3
id ::: Z-selinux ::: id -Z 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
id ::: numeric-arg ::: id -u 0
id ::: group-names-order ::: id -Gn root
whoami ::: basic ::: whoami
logname ::: basic ::: logname 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
groups ::: basic ::: groups
groups ::: user ::: groups root
groups ::: nonexistent ::: groups nouserxx 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
uname ::: s ::: uname -s
uname ::: n ::: uname -n | grep -c .
uname ::: r ::: uname -r | grep -c .
uname ::: m ::: uname -m
uname ::: p ::: uname -p
uname ::: i ::: uname -i
uname ::: o ::: uname -o
uname ::: v ::: uname -v | grep -c .
uname ::: a ::: uname -a | awk '{print $1}'
uname ::: a-fields ::: uname -a | awk '{print (NF>=8)}'
uname ::: X-probe ::: uname -X 2>&1 | head -1 | sed 's/^[^:]*: //'; echo rc=$?
uname ::: combined ::: uname -sm
uname ::: long-opts ::: uname --kernel-name --machine
uname ::: invalid ::: uname -Q 2>&1 | head -1 | sed 's/^[^:]*: //' | cut -c1-30; echo rc=$?
uname ::: s-extra-arg ::: uname -s foo 2>&1 | head -1 | sed 's/^[^:]*: //'; echo rc=$?
uname ::: processor-unknown ::: uname --processor
arch ::: basic ::: arch
hostname ::: basic ::: hostname | grep -c .
hostname ::: s ::: hostname -s | grep -c .
hostname ::: f ::: hostname -f 2>&1 | grep -c .
hostname ::: i ::: hostname -i 2>&1 | head -1 | grep -c .
hostname ::: d ::: hostname -d 2>&1 | head -1; echo rc=$?
nproc ::: basic ::: nproc | awk '{print ($1>=1)}'
nproc ::: all ::: nproc --all | awk '{print ($1>=1)}'
nproc ::: ignore ::: nproc --ignore=1 | awk '{print ($1>=1)}'
nproc ::: omp-limit ::: OMP_NUM_THREADS=2 nproc
nproc ::: omp-limit-ignore ::: OMP_NUM_THREADS=2 nproc --all | awk '{print ($1>=2)}'
nproc ::: taskset-limited ::: taskset -c 0 nproc 2>&1
nproc ::: cgroup-cpus-note ::: nproc | awk '{print ($1<=16)}'
sleep ::: int ::: sleep 0; echo rc=$?
sleep ::: frac ::: sleep 0.05; echo rc=$?
sleep ::: suffix ::: sleep 0.01s; sleep 0.0001m; echo rc=$?
sleep ::: multi ::: sleep 0.01 0.01; echo rc=$?
sleep ::: invalid ::: sleep abc 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
sleep ::: neg ::: sleep -1 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
sleep ::: no-args ::: sleep 2>&1 | head -1 | sed 's/^[^:]*: //'; echo rc=$?
sleep ::: timing ::: s=$(date +%s%N); sleep 0.3; e=$(date +%s%N); echo $(( (e-s)/100000000 ))
sleep ::: exp ::: sleep 1e-2; echo rc=$?
sleep ::: sigterm ::: sleep 5 & p=$!; kill $p; wait $p 2>/dev/null; echo rc=$?
timeout ::: basic ::: timeout 5 true; echo rc=$?
timeout ::: expired ::: timeout 0.2 sleep 3; echo rc=$?
timeout ::: preserve ::: timeout --preserve-status 0.2 sleep 3; echo rc=$?
timeout ::: s-signal ::: timeout -s KILL 0.2 sleep 3; echo rc=$?
timeout ::: k-kill ::: timeout -k 0.2 0.2 sh -c 'trap "" TERM; sleep 5'; echo rc=$?
timeout ::: foreground ::: timeout --foreground 0.2 sleep 3; echo rc=$?
timeout ::: exit-code-passthru ::: timeout 5 sh -c 'exit 3'; echo rc=$?
timeout ::: not-found ::: timeout 5 nosuchcmd 2>/dev/null; echo rc=$?
timeout ::: not-exec ::: timeout 5 /etc/passwd 2>/dev/null; echo rc=$?
timeout ::: suffix-m ::: timeout 1m true; echo rc=$?
timeout ::: suffix-s ::: timeout 5s true; echo rc=$?
timeout ::: zero-no-limit ::: timeout 0 true; echo rc=$?
timeout ::: signal-name-sigterm ::: timeout -s SIGTERM 0.2 sleep 3; echo rc=$?
timeout ::: signal-number ::: timeout -s 9 0.2 sleep 3; echo rc=$?
timeout ::: invalid-duration ::: timeout abc true 2>&1 | head -1 | sed 's/^[^:]*: //'; echo rc=$?
timeout ::: v-verbose ::: timeout -v 0.2 sleep 3 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
timeout ::: long-opts ::: timeout --signal=KILL --kill-after=1 0.2 sleep 3; echo rc=$?
timeout ::: child-group ::: timeout 0.3 sh -c 'sleep 5 & wait'; echo rc=$?
timeout ::: stdin-passthrough ::: echo hi | timeout 5 cat
timeout ::: kernel-style ::: timeout 5 sh -c 'echo ok'
yes ::: basic ::: yes | head -n 3
yes ::: arg ::: yes abc | head -n 2
yes ::: multi-arg ::: yes a b | head -n 2
yes ::: sigpipe-rc ::: yes | head -n 1 >/dev/null; echo rc=$?
yes ::: empty ::: yes '' | head -n 2 | od -An -c
true ::: basic ::: true; echo rc=$?
false ::: basic ::: false; echo rc=$?
true ::: ignores-args ::: true --help foo; echo rc=$?
true ::: version ::: /usr/bin/true --version >/dev/null; echo rc=$?
basename ::: basic ::: basename /usr/bin/sed
basename ::: suffix ::: basename /a/b.txt .txt
basename ::: suffix-whole ::: basename .txt .txt
basename ::: trailing-slash ::: basename /a/b/
basename ::: root ::: basename /
basename ::: empty ::: basename ''; echo rc=$?
basename ::: a ::: basename -a /a/b /c/d
basename ::: s ::: basename -s .c /a/b.c /d/e.c
basename ::: s-implies-a ::: basename -s .c a.c b.c
basename ::: z ::: basename -z a/b | od -An -c
basename ::: dash-dash ::: basename -- -x
basename ::: multi-posix ::: basename /a/b.c .c
basename ::: no-args ::: basename 2>&1 | head -1 | sed 's/^[^:]*: //'; echo rc=$?
basename ::: extra-operand ::: basename a b c 2>&1 | head -1 | sed 's/^[^:]*: //'; echo rc=$?
basename ::: double-slash ::: basename a//b//
basename ::: dot ::: basename .
basename ::: dotdot ::: basename ..
basename ::: version-probe ::: basename --version >/dev/null 2>&1; echo rc=$?
dirname ::: basic ::: dirname /usr/bin/sed
dirname ::: rel ::: dirname a/b
dirname ::: no-slash ::: dirname a
dirname ::: trailing ::: dirname /a/b/
dirname ::: root ::: dirname /
dirname ::: empty ::: dirname ''
dirname ::: multi ::: dirname /a/b /c/d
dirname ::: z ::: dirname -z a/b | od -An -c
dirname ::: double-slash ::: dirname a//b
dirname ::: dash-dash ::: dirname -- -x/y
dirname ::: dot ::: dirname ./a
dirname ::: dotdot ::: dirname ../a
pathchk ::: basic ::: pathchk /usr/bin; echo rc=$?
pathchk ::: p ::: pathchk -p 'a b'; echo rc=$?
pathchk ::: P ::: pathchk -P ''; echo rc=$?
pathchk ::: empty ::: pathchk '' 2>&1; echo rc=$?
pathchk ::: empty-p ::: pathchk -p '' 2>&1; echo rc=$?
pathchk ::: empty-P-msg ::: pathchk -P '' 2>&1; echo rc=$?
pathchk ::: empty-pP ::: pathchk -pP '' 2>&1; echo rc=$?
pathchk ::: empty-among-operands ::: pathchk a '' b 2>&1; echo rc=$?
pathchk ::: empty-among-operands-p ::: pathchk -p a '' b 2>&1; echo rc=$?
pathchk ::: empty-twice ::: pathchk '' '' 2>&1; echo rc=$?
pathchk ::: nonempty-ok ::: pathchk a b/c; echo rc=$?
pathchk ::: p-leading-dash ::: pathchk -p -- -a a/-b; echo rc=$?
pathchk ::: P-leading-dash ::: pathchk -P -- -a 2>/dev/null; echo rc=$?
pathchk ::: long ::: pathchk -p "$(awk 'BEGIN{for(i=0;i<300;i++)printf "a"}')" 2>&1 | sed 's/^[^:]*: //' | head -1; echo rc=$?
tty ::: basic ::: tty < /dev/null; echo rc=$?
tty ::: s ::: tty -s < /dev/null; echo rc=$?
users ::: basic ::: users; echo rc=$?
who ::: basic ::: who | wc -l
who ::: q ::: who -q | head -1 | cut -c1-5
who ::: b ::: who -b 2>&1 | head -1 | cut -c1-5
who ::: a ::: who -a >/dev/null; echo rc=$?
who ::: H ::: who -H | head -1 | awk '{print $1}'
who ::: am-i ::: who am i; echo rc=$?
pinky ::: basic ::: pinky; echo rc=$?
nice ::: basic ::: nice
nice ::: n ::: nice -n 5 nice
nice ::: n-neg ::: nice -n -5 nice 2>&1 | head -1 | sed 's/^[^:]*: //'
nice ::: n-dash-form ::: nice -5 nice 2>&1
nice ::: n-long ::: nice --adjustment=3 nice
nice ::: cmd-not-found ::: nice nosuchcmd 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
nice ::: rc-passthrough ::: nice sh -c 'exit 4'; echo rc=$?
nice ::: n-big ::: nice -n 100 nice
nohup ::: basic ::: nohup echo hi 2>&1 | sed 's/^[^:]*: //'
nohup ::: file-created ::: cd $PWD; nohup echo hi >/dev/null 2>&1; ls nohup.out 2>&1 | wc -l
nohup ::: stdout-redirected ::: nohup echo hi > out.txt 2>&1; cat out.txt
nohup ::: not-found-rc ::: nohup nosuchcmd >/dev/null 2>&1; echo rc=$?
nohup ::: not-exec-rc ::: nohup /etc/passwd >/dev/null 2>&1; echo rc=$?
nohup ::: exit-rc ::: nohup sh -c 'exit 3' >/dev/null 2>&1; echo rc=$?
nohup ::: sighup-ignored ::: nohup sh -c 'kill -HUP $$; echo survived' 2>/dev/null
nohup ::: stdin-tty-note ::: nohup true </dev/null >/dev/null 2>&1; echo rc=$?
nohup ::: stderr-to-stdout ::: nohup sh -c 'echo err >&2' > out.txt 2>&1; grep -c err out.txt
stty ::: size-notty ::: stty size 2>&1 </dev/null | sed 's/^[^:]*: //'; echo rc=$?
stty ::: g-notty ::: stty -g 2>&1 </dev/null | sed 's/^[^:]*: //'; echo rc=$?
stty ::: a-notty ::: stty -a </dev/null 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
stty ::: F-notty ::: stty -F /dev/null 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
stty ::: version-probe ::: stty --version >/dev/null 2>&1; echo rc=$?
mkfifo ::: basic ::: mkfifo ff; stat -c %F ff
mkfifo ::: m ::: mkfifo -m 600 ff; stat -c %a ff
mkfifo ::: existing ::: mkfifo ff; mkfifo ff 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
mkfifo ::: multi ::: mkfifo f1 f2; ls f1 f2
mknod ::: p ::: mknod pp p; stat -c %F pp
mknod ::: c ::: mknod cc c 1 3 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
mknod ::: m ::: mknod -m 600 pp p; stat -c %a pp
link ::: basic ::: link t.txt h; [ "$(stat -c %i t.txt)" = "$(stat -c %i h)" ] && echo same
link ::: missing ::: link nofile h 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
unlink ::: basic ::: cp t.txt x; unlink x; ls x 2>&1 | wc -l
unlink ::: dir ::: unlink d 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
unlink ::: missing ::: unlink nofile 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
pwd ::: basic ::: cd d; pwd | sed "s|$PWD|.|" | awk '{print ($1!="")}'
pwd ::: L-P ::: mkdir real; ln -s real lnk; cd lnk; pwd -L | sed 's|.*/||'; pwd -P | sed 's|.*/||'
pwd ::: external ::: cd d; /usr/bin/pwd 2>/dev/null | sed 's|.*/||'; echo rc=$?
echo ::: basic ::: echo hello
echo ::: n ::: echo -n hello; echo
echo ::: e ::: echo -e 'a\tb\n'
echo ::: E ::: echo -E 'a\tb'
echo ::: e-hex ::: echo -e '\x41\0102'
echo ::: e-c ::: echo -e 'a\cb'
echo ::: dash-n-only ::: echo -n
echo ::: combined-flags ::: echo -ne 'a\n'
echo ::: unknown-flag ::: echo -x y
echo ::: dash-dash ::: echo -- x
echo ::: external-n ::: /usr/bin/echo -n a; echo
echo ::: external-escapes-default ::: /usr/bin/echo 'a\tb'
echo ::: empty ::: echo | od -An -c
echo ::: help-literal ::: /usr/bin/echo --help | head -1 | cut -c1-6
echo ::: version-literal ::: /usr/bin/echo --version | head -1 | cut -c1-6
chcon ::: help ::: chcon --help >/dev/null 2>&1; echo rc=$?
runcon ::: help ::: runcon --help >/dev/null 2>&1; echo rc=$?
dircolors ::: p ::: dircolors -p | head -3
dircolors ::: b ::: dircolors -b | head -c 40; echo
dircolors ::: sh-output-env ::: dircolors | grep -c LS_COLORS
dircolors ::: c ::: dircolors -c | head -c 30; echo
dircolors ::: file ::: printf 'TERM xterm\nDIR 01;34\n' > dc; dircolors -b dc
dir ::: basic ::: dir d | head -3
vdir ::: basic ::: vdir d | head -2 | cut -c1-5
hostid ::: basic ::: hostid | grep -c '^[0-9a-f]\{8\}$'
stdbuf ::: o ::: printf 'a\n' | stdbuf -oL cat
stdbuf ::: i ::: printf 'a\n' | stdbuf -i0 cat
stdbuf ::: e ::: stdbuf -e0 sh -c 'echo e >&2' 2>&1
stdbuf ::: all-modes ::: printf 'x\n' | stdbuf -i0 -oL -e0 cat
stdbuf ::: size-suffix ::: printf 'x\n' | stdbuf -o 4K cat
stdbuf ::: line-buffering-effect ::: stdbuf -oL sh -c 'printf a; sleep 0.1; printf b\\n' | od -An -c | head -1
stdbuf ::: libstdbuf-effect ::: stdbuf -o0 sh -c 'echo $LD_PRELOAD' | grep -c stdbuf
stdbuf ::: invalid-mode ::: stdbuf -oX cat 2>&1 </dev/null | head -1 | sed 's/^[^:]*: //'; echo rc=$?
stdbuf ::: no-cmd ::: stdbuf -oL 2>&1 | head -1 | sed 's/^[^:]*: //'; echo rc=$?
stdbuf ::: cmd-not-found ::: stdbuf -oL nosuchcmd 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
stdbuf ::: exit-status ::: stdbuf -oL sh -c 'exit 5'; echo rc=$?
stdbuf ::: stdbuf-with-grep ::: printf 'a\nb\n' | stdbuf -oL grep a
chroot ::: nonroot ::: chroot nodir true 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
ptx ::: basic ::: echo 'the quick brown fox' | ptx 2>&1 | head -2
shred ::: basic ::: echo secret > x; shred x; stat -c %s x
shred ::: u ::: echo secret > x; shred -u x; ls x 2>&1 | wc -l
shred ::: n-z ::: echo secret > x; shred -n 1 -z x; od -An -c x | head -1
shred ::: v ::: echo secret > x; shred -v -n 1 x 2>&1 | head -1 | sed 's/^[^:]*: //'
shred ::: s ::: shred -s 4 -n 1 x 2>&1 | sed 's/^[^:]*: //' | head -1; echo rc=$?
fallocate ::: l ::: fallocate -l 4096 x 2>&1; stat -c %s x

# Phase 3 open items: date
date ::: debug-1 ::: TZ=UTC date --debug -d '@86400' 2>&1 >/dev/null
date ::: debug-2 ::: TZ=UTC date --debug -d '2020-01-01' 2>&1 >/dev/null
date ::: debug-3 ::: TZ=UTC date --debug -d '2020-01-01 12:34:56' 2>&1 >/dev/null
date ::: debug-4 ::: TZ=UTC date --debug -d '2020-01-01 12:34:56.789' 2>&1 >/dev/null
date ::: debug-5 ::: TZ=UTC date --debug -d '2020-01-01 10:00 UTC' 2>&1 >/dev/null
date ::: debug-6 ::: TZ=UTC date --debug -d '2020-01-01T10:00:00Z' 2>&1 >/dev/null
date ::: debug-7 ::: TZ=UTC date --debug -d '2020-01-01 10:00 EST' 2>&1 >/dev/null
date ::: debug-8 ::: TZ=UTC date --debug -d '2020-01-01 10:00 -05:30' 2>&1 >/dev/null
date ::: debug-9 ::: TZ=UTC date --debug -d '2020-01-01 10:00 +0200' 2>&1 >/dev/null
date ::: debug-10 ::: TZ=UTC date --debug -d '2021-02-30' 2>&1 >/dev/null
date ::: debug-11 ::: TZ=UTC date --debug -d '2020-01-01 25:00' 2>&1 >/dev/null
date ::: debug-12 ::: TZ=UTC date --debug -d 'foo' 2>&1 >/dev/null
date ::: debug-13 ::: TZ=UTC date --debug -d '2020-01-01 foo' 2>&1 >/dev/null
date ::: debug-14 ::: TZ=UTC date --debug -d 'Jan 5 2021' 2>&1 >/dev/null
date ::: debug-15 ::: TZ=UTC date --debug -d '5 jan 2021' 2>&1 >/dev/null
date ::: debug-16 ::: TZ=UTC date --debug -d '1/2/2020' 2>&1 >/dev/null
date ::: debug-17 ::: TZ=UTC date --debug -d '20200101' 2>&1 >/dev/null
date ::: debug-18 ::: TZ=UTC date --debug -d '2020-01-01 monday' 2>&1 >/dev/null
date ::: debug-19 ::: TZ=UTC date --debug -d 'monday 2020-01-01' 2>&1 >/dev/null
date ::: debug-20 ::: TZ=UTC date --debug -d '2020-01-01 next friday' 2>&1 >/dev/null
date ::: debug-21 ::: TZ=UTC date --debug -d '2020-01-01 +2 days' 2>&1 >/dev/null
date ::: debug-22 ::: TZ=UTC date --debug -d '2020-01-01 12:00 +1 day' 2>&1 >/dev/null
date ::: debug-23 ::: TZ=UTC date --debug -d '2020-01-01 2 months ago' 2>&1 >/dev/null
date ::: debug-24 ::: TZ=UTC date --debug -d '2020-01-01 +1 hour' 2>&1 >/dev/null
date ::: debug-25 ::: TZ=UTC date --debug -d '2020-01-01 1 year 2 months 3 days' 2>&1 >/dev/null
date ::: debug-26 ::: TZ=UTC date --debug -d '2020-01-01 -1 week' 2>&1 >/dev/null
date ::: debug-27 ::: TZ=UTC date --debug -d '2020-01-01 12:00 +90 minutes' 2>&1 >/dev/null
date ::: debug-28 ::: TZ=UTC date --debug -d '2020-01-01 noon' 2>&1 >/dev/null
date ::: debug-29 ::: TZ=UTC date --debug -d '2020-01-01 first monday' 2>&1 >/dev/null
date ::: debug-30 ::: TZ=UTC date --debug -d '2020-03-08 02:30' 2>&1 >/dev/null
date ::: debug-31 ::: TZ=UTC date --debug -d '2020-01-01 10:30 pm' 2>&1 >/dev/null
date ::: debug-32 ::: TZ=UTC date --debug -d '2020-01-01 12 am' 2>&1 >/dev/null
date ::: debug-33 ::: TZ=UTC date --debug -d 'TZ="Asia/Tokyo" 2020-01-01 09:00' 2>&1 >/dev/null
date ::: debug-34 ::: TZ=America/New_York date --debug -d '2020-01-01' 2>&1 >/dev/null
date ::: debug-35 ::: TZ=America/New_York date --debug -d '2020-01-01 10:00 EST' 2>&1 >/dev/null
date ::: debug-36 ::: TZ=America/New_York date --debug -d '2020-03-08 02:30' 2>&1 >/dev/null
date ::: debug-37 ::: TZ=America/New_York date --debug -d '2020-01-01 12:00 +1 day' 2>&1 >/dev/null
date ::: debug-38 ::: TZ=America/New_York date --debug -d '2020-07-01 10:00 EDT' 2>&1 >/dev/null
