# SPDX-License-Identifier: 0BSD
awk ::: print-field ::: awk '{print $2}' t.txt
awk ::: print-nf ::: awk '{print NF}' tabs.txt
awk ::: print-nr ::: awk 'END{print NR}' t.txt
awk ::: fs-flag ::: awk -F, '{print $2}' csv.txt
awk ::: fs-tab ::: awk -F'\t' '{print $2}' tabs.txt
awk ::: fs-regex ::: echo 'a1b22c' | awk -F'[0-9]+' '{print $1 $2 $3}'
awk ::: fs-single-space ::: echo ' a  b ' | awk -F' ' '{print NF}'
awk ::: fs-pipe ::: echo 'a|b|c' | awk -F'|' '{print $2}'
awk ::: fs-dot ::: echo 'a.b.c' | awk -F. '{print $2}'
awk ::: fs-t-literal ::: printf 'atb\n' | awk -Ft '{print $2}'
awk ::: fs-empty-chars ::: echo abc | awk -F '' '{print $2}' 2>&1
awk ::: v ::: awk -v x=5 'BEGIN{print x+1}'
awk ::: v-escape ::: awk -v 'x=a\tb' 'BEGIN{print x}'
awk ::: v-multi ::: awk -v a=1 -v b=2 'BEGIN{print a+b}'
awk ::: v-numeric-string ::: awk -v x=10 'BEGIN{print (x<9)}'
awk ::: assign-arg ::: echo | awk '{print x}' x=7 -
awk ::: assign-arg-between-files ::: awk '{print x, $1}' x=1 abc.txt x=2 bcd.txt
awk ::: f-file ::: printf '{print $1}\n' > p.awk; awk -f p.awk t.txt
awk ::: f-multi ::: printf 'function f(x){return x*2}\n' > a1.awk; printf '{print f(NR)}\n' > a2.awk; awk -f a1.awk -f a2.awk abc.txt
awk ::: f-stdin ::: printf '{print "x"}\n' | awk -f - abc.txt
awk ::: version-flag ::: awk --version 2>&1 | head -1 | cut -c1-10
awk ::: version-V ::: awk -Wversion 2>&1 | head -1 | cut -c1-10
awk ::: dash-dash ::: awk -- '{print $1}' abc.txt
awk ::: begin-end ::: awk 'BEGIN{print "b"} {n++} END{print n}' abc.txt
awk ::: begin-only-no-input ::: awk 'BEGIN{print "x"}' </dev/null
awk ::: multiple-begin ::: awk 'BEGIN{print 1} BEGIN{print 2}'
awk ::: pattern-regex ::: awk '/apple/' t.txt
awk ::: pattern-regex-neg ::: awk '!/apple/' t.txt
awk ::: pattern-range ::: awk '/two/,/four/' ten.txt
awk ::: pattern-expr ::: awk '$2>5' t.txt
awk ::: pattern-nr ::: awk 'NR==2' t.txt
awk ::: pattern-nr-mod ::: awk 'NR%2' ten.txt
awk ::: pattern-comma-and ::: awk 'NR>1 && NR<4' ten.txt
awk ::: dedupe ::: printf 'a\nb\na\n' | awk '!x[$0]++'
awk ::: assign-field ::: echo 'a b c' | awk '{$2="X"; print}'
awk ::: assign-nf ::: echo 'a b c' | awk '{NF=2; print}'
awk ::: assign-nf-grow ::: echo 'a b' | awk '{NF=4; print; print NF}' | od -An -c | head -2
awk ::: assign-dollar0 ::: echo 'a b c' | awk '{$0="x y"; print NF, $1}'
awk ::: ofs ::: echo 'a b c' | awk 'BEGIN{OFS="-"}{$1=$1; print}'
awk ::: ofs-print-commas ::: echo 'a b' | awk 'BEGIN{OFS=":"}{print $1,$2}'
awk ::: ors ::: awk 'BEGIN{ORS=";"}{print $1}' abc.txt; echo
awk ::: rs-empty-paragraph ::: printf 'a\nb\n\nc\nd\n' | awk 'BEGIN{RS=""}{print NR": "$1"|"$2}'
awk ::: rs-char ::: printf 'a,b,c' | awk 'BEGIN{RS=","}{print}'
awk ::: rs-regex ::: printf 'a12b345c' | awk 'BEGIN{RS="[0-9]+"}{print}'
awk ::: rt-var ::: printf 'a,b' | awk 'BEGIN{RS=","}{print RT}' 2>&1 | head -2
awk ::: fs-assign-in-begin ::: echo 'a:b' | awk 'BEGIN{FS=":"}{print $2}'
awk ::: fs-assign-not-affecting-current ::: printf 'a:b\nc:d\n' | awk '{FS=":"; print $1}'
awk ::: nr-fnr ::: awk '{print NR, FNR, FILENAME}' abc.txt bcd.txt
awk ::: filename-begin ::: awk 'BEGIN{print FILENAME}END{print FILENAME}' abc.txt
awk ::: arithmetic ::: awk 'BEGIN{print 7/2, 7%3, 2^10, 2**3, -3%2}'
awk ::: int-division ::: awk 'BEGIN{print int(7/2), int(-3.7)}'
awk ::: precision-print ::: awk 'BEGIN{print 1/3; print 100000000000000000000; print 0.1+0.2}'
awk ::: ofmt ::: awk 'BEGIN{OFMT="%.2f"; print 3.14159}'
awk ::: convfmt ::: awk 'BEGIN{CONVFMT="%.2g"; x=3.14159; y=x ""; print y}'
awk ::: integer-strings ::: awk 'BEGIN{print 1e3, 1000000, 123456789012}'
awk ::: large-int-print ::: awk 'BEGIN{print 2^53, 2^53+1, 2^63, 2^64}'
awk ::: hex-strings ::: awk 'BEGIN{print 0x10+0, "0x10"+0}'
awk ::: string-concat ::: awk 'BEGIN{x="a" "b" 1+2; print x}'
awk ::: string-compare ::: awk 'BEGIN{print ("a"<"b"), ("10"<"9"), (10<9)}'
awk ::: numeric-string-compare ::: echo '10 9' | awk '{print ($1<$2)}'
awk ::: uninit ::: awk 'BEGIN{print x+0, "[" x "]", length(x)}'
awk ::: length-no-parens ::: echo abc | awk '{print length}'
awk ::: length-array ::: awk 'BEGIN{a[1];a[2]; print length(a)}'
awk ::: length-utf8 ::: echo 'é' | LC_ALL=C.UTF-8 awk '{print length($0)}'
awk ::: length-utf8-C ::: echo 'é' | LC_ALL=C awk '{print length($0)}'
awk ::: substr ::: awk 'BEGIN{print substr("hello",2,3), substr("hello",0), substr("hello",-1,3), substr("hello",4,100)}'
awk ::: substr-fractional ::: awk 'BEGIN{print substr("hello",1.5,2)}'
awk ::: substr-utf8 ::: echo 'éàü' | LC_ALL=C.UTF-8 awk '{print substr($0,2,1)}'
awk ::: index ::: awk 'BEGIN{print index("hello","ll"), index("hello","z")}'
awk ::: split ::: awk 'BEGIN{n=split("a:b:c",arr,":"); print n, arr[1], arr[3]}'
awk ::: split-default-fs ::: awk 'BEGIN{n=split(" a  b ",arr); print n, arr[1], arr[2]}'
awk ::: split-regex ::: awk 'BEGIN{n=split("a1b22c",arr,/[0-9]+/); print n, arr[2]}'
awk ::: split-empty-sep ::: awk 'BEGIN{n=split("abc",arr,""); print n, arr[2]}'
awk ::: split-seps-gawk ::: awk 'BEGIN{n=split("a:b",arr,":",seps); print n, seps[1]}' 2>&1 | head -2
awk ::: sub ::: echo aaa | awk '{sub(/a/,"b"); print}'
awk ::: gsub ::: echo aaa | awk '{n=gsub(/a/,"b"); print n, $0}'
awk ::: gsub-amp ::: echo abc | awk '{gsub(/b/,"[&]"); print}'
awk ::: gsub-escaped-amp ::: echo abc | awk '{gsub(/b/,"\\&"); print}'
awk ::: gsub-backslash ::: echo 'a/b' | awk '{gsub("/","\\\\"); print}'
awk ::: gsub-empty-regex ::: echo abc | awk '{gsub(//,"-"); print}' 2>&1
awk ::: gsub-star ::: echo abc | awk '{gsub(/x*/,"-"); print}'
awk ::: gsub-target ::: echo 'a b' | awk '{gsub(/a/,"X",$1); print}'
awk ::: gsub-dynamic-regex-string ::: echo 'a.b' | awk '{gsub("\\.","-"); print}'
awk ::: gsub-anchors ::: echo 'aXa' | awk '{gsub(/^a|a$/,"_"); print}'
awk ::: match ::: awk 'BEGIN{print match("foobar",/o+/), RSTART, RLENGTH}'
awk ::: match-nomatch ::: awk 'BEGIN{print match("foobar",/z/), RSTART, RLENGTH}'
awk ::: match-array-gawk ::: awk 'BEGIN{if (match("foo123", /([a-z]+)([0-9]+)/, m)) print m[1], m[2]}' 2>&1 | head -2
awk ::: sprintf ::: awk 'BEGIN{s=sprintf("%05.1f|%-4s|%c|%x", 3.14159, "ab", 65, 255); print s}'
awk ::: printf-c-string ::: awk 'BEGIN{printf "%c%c\n", "hello", 66}'
awk ::: printf-s-number ::: awk 'BEGIN{printf "%s %d\n", 3.0, "42abc"}'
awk ::: printf-no-newline ::: awk 'BEGIN{printf "a"}' | od -An -c
awk ::: printf-star ::: awk 'BEGIN{printf "%*d|\n", 5, 3}'
awk ::: printf-i ::: awk 'BEGIN{printf "%i\n", 3.9}'
awk ::: printf-big-d ::: awk 'BEGIN{printf "%d\n", 2^40}'
awk ::: printf-u ::: awk 'BEGIN{printf "%u\n", -1}'
awk ::: printf-too-few-args ::: awk 'BEGIN{printf "%s %s\n", "a"}' 2>&1 | head -2
awk ::: printf-percent ::: awk 'BEGIN{printf "100%%\n"}'
awk ::: printf-utf8-c ::: awk 'BEGIN{printf "%c\n", 233}' | LC_ALL=C.UTF-8 od -An -c
awk ::: toupper-tolower ::: awk 'BEGIN{print toupper("abc"), tolower("ABC")}'
awk ::: toupper-utf8 ::: echo 'é' | LC_ALL=C.UTF-8 awk '{print toupper($0)}'
awk ::: math-funcs ::: awk 'BEGIN{printf "%.4f %.4f %.4f %.4f %.4f %.4f\n", sin(1), cos(1), atan2(1,2), exp(1), log(10), sqrt(2)}'
awk ::: srand-rand ::: awk 'BEGIN{srand(1); a=rand(); srand(1); b=rand(); print (a==b), (a>=0 && a<1)}'
awk ::: srand-return ::: awk 'BEGIN{srand(5); print srand(7)}'
awk ::: system ::: awk 'BEGIN{r=system("exit 3"); print r}'
awk ::: system-output ::: awk 'BEGIN{system("echo hi")}'
awk ::: system-flush ::: awk 'BEGIN{printf "a"; system("printf b"); print "c"}'
awk ::: close-pipe ::: awk 'BEGIN{"echo hi" | getline x; close("echo hi"); print x}'
awk ::: cmd-getline ::: awk 'BEGIN{while (("printf \"a\\nb\\n\"" | getline line) > 0) print "got", line}'
awk ::: getline-simple ::: printf 'a\nb\n' | awk 'NR==1{getline; print "now", $0}'
awk ::: getline-var ::: printf 'a\nb\n' | awk 'NR==1{getline x; print x, NR}'
awk ::: getline-file ::: awk 'BEGIN{while ((getline l < "abc.txt") > 0) n++; print n}'
awk ::: getline-missing-file ::: awk 'BEGIN{print (getline l < "nofile")}'
awk ::: output-pipe ::: awk 'BEGIN{print "b\na" | "sort"; close("sort"); print "done"}'
awk ::: output-file ::: awk 'BEGIN{print "x" > "out.txt"; close("out.txt"); while((getline l < "out.txt")>0) print l}'
awk ::: output-append ::: echo a > out.txt; awk 'BEGIN{print "b" >> "out.txt"}'; cat out.txt
awk ::: output-dev-stderr ::: awk 'BEGIN{print "e" > "/dev/stderr"}' 2>&1
awk ::: output-dev-stdout ::: awk 'BEGIN{print "o" > "/dev/stdout"}'
awk ::: print-redirect-expr ::: awk 'BEGIN{print "x" > "o" "ut2.txt"}' 2>&1; ls | grep -c out2
awk ::: fflush ::: awk 'BEGIN{printf "a"; fflush(); print "b"}'
awk ::: fflush-noargs ::: awk 'BEGIN{printf "a"; fflush(); system(""); print "b"}'
awk ::: delete-elem ::: awk 'BEGIN{a[1]=1;a[2]=2; delete a[1]; print length(a), (1 in a), (2 in a)}'
awk ::: delete-all ::: awk 'BEGIN{a[1]=1;a[2]=2; delete a; print length(a)}'
awk ::: in-operator ::: awk 'BEGIN{a["x"]; print ("x" in a), ("y" in a)}'
awk ::: multi-subscript ::: awk 'BEGIN{a[1,2]=3; for (k in a) {split(k,p,SUBSEP); print p[1], p[2]}}'
awk ::: subsep ::: awk 'BEGIN{SUBSEP=":"; a[1,2]=3; for (k in a) print k}'
awk ::: for-in-order-single ::: awk 'BEGIN{a["x"]=1; for (k in a) print k}'
awk ::: for-in-order-multi-sorted ::: awk 'BEGIN{for(i=1;i<=5;i++)a[i]=i; for (k in a) s=s k; print length(s)}'
awk ::: user-function ::: awk 'function f(a,b){return a+b} BEGIN{print f(1,2)}'
awk ::: recursion ::: awk 'function fact(n){return n<=1?1:n*fact(n-1)} BEGIN{print fact(10)}'
awk ::: local-vars ::: awk 'function f(a,  loc){loc=a*2; return loc} BEGIN{print f(3), loc}'
awk ::: array-param ::: awk 'function f(arr){arr[1]=9} BEGIN{f(a); print a[1]}'
awk ::: func-keyword ::: awk 'func f(x){return x} BEGIN{print f(5)}'
awk ::: newline-in-function-call ::: awk 'function f(a,b){return a+b} BEGIN{print f(1,
2)}'
awk ::: ternary ::: awk 'BEGIN{print (1>2 ? "a" : "b")}'
awk ::: unary-minus-plus ::: awk 'BEGIN{x=3; print -x, +x, !x, !0}'
awk ::: incr-decr ::: awk 'BEGIN{x=1; print x++, ++x, x--, --x}'
awk ::: op-assign ::: awk 'BEGIN{x=10; x+=2; x-=1; x*=3; x/=3; x%=4; x^=2; print x}'
awk ::: while-do ::: awk 'BEGIN{i=0; while(i<3){i++}; do{i--}while(i>0); print i}'
awk ::: for-break-continue ::: awk 'BEGIN{for(i=0;i<10;i++){if(i==2)continue; if(i==5)break; printf "%d ", i}; print ""}'
awk ::: next ::: awk 'NR==2{next} {print}' abc.txt
awk ::: nextfile ::: awk 'FNR==2{nextfile} {print FILENAME, $0}' abc.txt bcd.txt 2>&1
awk ::: exit-code ::: awk 'BEGIN{exit 3}'; echo rc=$?
awk ::: exit-in-end ::: awk '{exit 2} END{print "end"}' abc.txt; echo rc=$?
awk ::: exit-no-arg-in-end ::: awk '{exit 4} END{exit}' abc.txt; echo rc=$?
awk ::: getline-update-nr ::: printf 'a\nb\nc\n' | awk 'NR==1{getline; print NR}'
awk ::: regex-dynamic ::: awk '$0 ~ "^a"' t.txt
awk ::: regex-match-op ::: awk '$1 ~ /an/' t.txt
awk ::: regex-nomatch-op ::: awk '$1 !~ /an/' t.txt
awk ::: regex-interval ::: echo 'aaa' | awk '/a{3}/{print "ok"}'
awk ::: regex-interval-re-interval ::: echo 'aaa' | awk --re-interval '/a{3}/{print "ok"}' 2>&1
awk ::: regex-class ::: echo 'a1' | awk '/[[:digit:]]/{print "ok"}'
awk ::: regex-backslash-w-gawk ::: echo 'foo' | awk '/\w+/{print "ok"}' 2>&1
awk ::: regex-word-boundary-gawk ::: echo 'foo bar' | awk '{gsub(/\<bar\>/,"X"); print}' 2>&1
awk ::: regex-y-gawk ::: echo 'foo bar' | awk '{gsub(/\ybar\y/,"X"); print}' 2>&1
awk ::: regex-escape-slash ::: echo 'a/b' | awk '/a\/b/{print "ok"}'
awk ::: regex-bracket-slash ::: echo 'a/b' | awk '/a[/]b/{print "ok"}'
awk ::: regex-dollar ::: echo 'ab' | awk '/b$/{print "ok"}'
awk ::: regex-alternation ::: echo 'cat' | awk '/dog|cat/{print "ok"}'
awk ::: regex-case-ignore ::: echo 'ABC' | awk 'BEGIN{IGNORECASE=1} /abc/{print "ok"}'
awk ::: regex-tolower-idiom ::: echo 'ABC' | awk 'tolower($0) ~ /abc/{print "ok"}'
awk ::: regex-dot-newline ::: printf 'a\nb\n' | awk 'BEGIN{RS=""}/a.b/{print "ok"}'
awk ::: regex-utf8 ::: echo 'é' | LC_ALL=C.UTF-8 awk '/^.$/{print "ok"}'
awk ::: regex-utf8-C ::: echo 'é' | LC_ALL=C awk '/^.$/{print "ok"}'
awk ::: ere-brace-literal ::: echo 'a{b' | awk '/a\{b/{print "ok"}'
awk ::: gawk-gensub ::: echo 'abc' | awk '{print gensub(/b/,"[&]","g")}' 2>&1 | head -2
awk ::: gawk-asort ::: awk 'BEGIN{a[1]=3;a[2]=1;n=asort(a); print a[1],a[2],n}' 2>&1 | head -2
awk ::: gawk-asorti ::: awk 'BEGIN{a["z"];a["b"];n=asorti(a,b); print b[1],b[2]}' 2>&1 | head -2
awk ::: gawk-strftime ::: awk 'BEGIN{print strftime("%Y",0,1)}' 2>&1 | head -2
awk ::: gawk-systime ::: awk 'BEGIN{print (systime()>1700000000)}' 2>&1 | head -2
awk ::: gawk-mktime ::: awk 'BEGIN{print mktime("2020 01 01 00 00 00")>0}' 2>&1 | head -2
awk ::: gawk-tolower-ok ::: awk 'BEGIN{print tolower("X")}'
awk ::: gawk-procinfo ::: awk 'BEGIN{print (PROCINFO["pid"]>0)}' 2>&1 | head -2
awk ::: gawk-environ ::: FOO=bar awk 'BEGIN{print ENVIRON["FOO"]}'
awk ::: gawk-argv-argc ::: awk 'BEGIN{print ARGC, ARGV[1], ARGV[2]}' a b
awk ::: gawk-argv-modify ::: awk 'BEGIN{ARGV[1]=""} {print}' nofile abc.txt
awk ::: gawk-include ::: printf 'function inc(x){return x+1}\n' > lib.awk; awk '@include "lib.awk"
BEGIN{print inc(1)}' 2>&1 | head -2
awk ::: gawk-i-inplace ::: cp abc.txt x; awk -i inplace '{print toupper($0)}' x 2>&1 | head -1; cat x
awk ::: gawk-load ::: awk '@load "filefuncs"
BEGIN{print "ok"}' 2>&1 | head -2
awk ::: gawk-bitops ::: awk 'BEGIN{print and(12,10), or(12,10), xor(12,10), lshift(1,4), rshift(16,2)}' 2>&1 | head -2
awk ::: gawk-compl ::: awk 'BEGIN{print compl(0)}' 2>&1 | head -2
awk ::: gawk-length-array ::: awk 'BEGIN{a[1];print length(a)}'
awk ::: gawk-typeof ::: awk 'BEGIN{x=1; print typeof(x)}' 2>&1 | head -2
awk ::: gawk-isarray ::: awk 'BEGIN{a[1]; print isarray(a)}' 2>&1 | head -2
awk ::: gawk-switch ::: awk 'BEGIN{switch(2){case 1: print "one"; break; case 2: print "two"; break}}' 2>&1 | head -2
awk ::: gawk-nextfile-in-func ::: echo skip
awk ::: gawk-fpat ::: echo 'a,"b,c",d' | awk 'BEGIN{FPAT="([^,]*)|(\"[^\"]+\")"}{print $2}' 2>&1 | head -2
awk ::: gawk-fieldwidths ::: echo 'aabbcc' | awk 'BEGIN{FIELDWIDTHS="2 2 2"}{print $2}' 2>&1 | head -2
awk ::: gawk-posix ::: awk --posix 'BEGIN{print 1}' 2>&1 | head -1
awk ::: gawk-traditional ::: awk --traditional 'BEGIN{print 1}' 2>&1 | head -1
awk ::: gawk-lint ::: awk --lint 'BEGIN{print 1}' 2>&1 | head -1
awk ::: gawk-dump-variables ::: awk --dump-variables 'BEGIN{}' >/dev/null 2>&1; echo rc=$?
awk ::: gawk-sandbox ::: awk --sandbox 'BEGIN{system("true")}' 2>&1 | head -1 | cut -c1-30
awk ::: gawk-bignum ::: awk -M 'BEGIN{print 2^100}' 2>&1 | head -1
awk ::: gawk-c-compat ::: awk -c 'BEGIN{print 1}' 2>&1 | head -1
awk ::: gawk-profile-ignored ::: awk --profile=/dev/null 'BEGIN{print 1}' 2>&1 | head -1
awk ::: gawk-exec-flag ::: printf 'BEGIN{print "x"}\n' > p.awk; awk -E p.awk 2>&1 | head -1
awk ::: gawk-source-opt ::: awk --source 'BEGIN{print "s"}' 2>&1 | head -1
awk ::: gawk-no-optimize ::: awk -s 'BEGIN{print 1}' 2>&1 | head -1
awk ::: gawk-regex-class-posix-nonword ::: echo 'a-b' | awk '{gsub(/[^[:alnum:]]/,"_"); print}'
awk ::: gawk-arrays-of-arrays ::: awk 'BEGIN{a[1][2]=3; print a[1][2]}' 2>&1 | head -2
awk ::: gawk-delete-in-loop ::: awk 'BEGIN{for(i=0;i<5;i++)a[i]=i; for(k in a) delete a[k]; print length(a)}'
awk ::: gawk-printf-star-dollar ::: awk 'BEGIN{printf "%2$s %1$s\n", "a", "b"}' 2>&1 | head -1
awk ::: gawk-ord-via-sprintf ::: awk 'BEGIN{printf "%c\n", 0x41}' 2>&1
awk ::: gawk-strtonum ::: awk 'BEGIN{print strtonum("0x1F"), strtonum("011"), strtonum("12")}' 2>&1 | head -2
awk ::: gawk-indirect-func-call ::: awk 'function f(){return 1} BEGIN{fn="f"; print @fn()}' 2>&1 | head -2
awk ::: gawk-patsplit ::: awk 'BEGIN{n=patsplit("a1b2",arr,/[0-9]/); print n, arr[1]}' 2>&1 | head -2
awk ::: gawk-div-by-zero ::: awk 'BEGIN{print 1/0}' 2>&1 | head -1 | sed 's/^[^:]*: //'; echo rc=$?
awk ::: syntax-error ::: awk 'BEGIN{' 2>&1 | head -1 | cut -c1-12; echo rc=$?
awk ::: missing-file ::: awk '{print}' nofile 2>&1 | sed 's/^[^:]*: //' | head -1; echo rc=$?
awk ::: missing-file-continue ::: awk '{print}' nofile abc.txt 2>/dev/null | head -1; echo rc=$?
awk ::: nonl-input ::: awk '{print $0}' nonl.txt | od -An -c | tail -2
awk ::: crlf-input ::: printf 'a b\r\n' | awk '{print $2}' | od -An -c
awk ::: long-line ::: awk 'BEGIN{for(i=0;i<100000;i++) printf "x"; print ""}' | awk '{print length($0)}'
awk ::: many-fields ::: awk 'BEGIN{for(i=0;i<20000;i++) printf "f%d ", i; print ""}' | awk '{print NF, $20000}'
awk ::: big-file-sum ::: seq 1 1000000 | awk '{s+=$1} END{print s}'
awk ::: big-file-array ::: seq 1 200000 | awk '{a[$1%1000]++} END{print length(a)}'
awk ::: big-file-gsub ::: seq 1 100000 | awk '{gsub(/1/,"x"); n+=length($0)} END{print n}'
awk ::: big-file-fields ::: seq 1 200000 | awk '{print $1, $1*2, $1*3}' | awk '{s+=$3} END{print s}'
awk ::: nested-getline-loop ::: printf 'a\nb\n' > g1; awk '{while((getline l < "g1")>0) n++; close("g1")} END{print n}' abc.txt
awk ::: uninitialized-in-numeric-context-str ::: awk 'BEGIN{if (x == 0 && x == "") print "both"}'
awk ::: string-to-number-prefix ::: awk 'BEGIN{print "3abc"+1, "abc"+1, " 5 "+1, "1e2x"+0, "+4"+0, ".5"+0}'
awk ::: nan-inf ::: awk 'BEGIN{print log(-1), -log(0)}' 2>&1 | head -2
awk ::: comparison-strnum-field ::: echo '010 10' | awk '{print ($1==$2)}'
awk ::: comparison-strnum-var ::: awk 'BEGIN{a="010"; b=10; print (a==b)}'
awk ::: regex-as-value ::: echo 'abc' | awk '{x = /b/; print x}'
awk ::: print-paren-gt ::: awk 'BEGIN{print (1>2)}'
awk ::: print-gt-file-conflict ::: awk 'BEGIN{print 1 > "/dev/null"}'
awk ::: semicolon-newline-rules ::: awk 'BEGIN{x=1}
END{print x}' </dev/null
awk ::: comment ::: awk 'BEGIN{print 1 # comment
print 2}'
awk ::: line-continuation ::: awk 'BEGIN{x = 1 + \
2; print x}'
awk ::: string-escapes ::: awk 'BEGIN{print "a\tb\\c\"d\/e"}' 2>&1
awk ::: string-octal-hex ::: awk 'BEGIN{print "\101\x41"}' | od -An -c
awk ::: regex-escape-in-string ::: awk 'BEGIN{print ("a.b" ~ "a\\.b"), ("axb" ~ "a\\.b")}'
awk ::: dollar-expr ::: echo 'a b c' | awk '{i=2; print $i, $(i+1), $NF, $(NF-1)}'
awk ::: dollar-neg-error ::: echo 'a' | awk '{print $(-1)}' 2>&1 | head -1 | sed 's/^[^:]*: //'; echo rc=$?
awk ::: field-beyond-nf ::: echo 'a' | awk '{print "[" $5 "]", NF}'
awk ::: assign-beyond-nf ::: echo 'a' | awk '{$4="x"; print; print NF}'
awk ::: nf-zero ::: echo 'a b' | awk '{NF=0; print "[" $0 "]"}'
awk ::: rebuild-record ::: echo ' a   b ' | awk '{$1=$1; print "[" $0 "]"}'
awk ::: getline-from-nonexistent-cmd ::: awk 'BEGIN{"nosuchcmdxx 2>/dev/null" | getline x; print "[" x "]"}'
awk ::: system-with-redirect ::: awk 'BEGIN{system("echo a > out.txt")}'; cat out.txt
awk ::: pipe-to-cat-order ::: awk 'BEGIN{print "x" | "cat"; print "y"}'
awk ::: printf-pipe ::: awk 'BEGIN{printf "a\n" | "cat"}'
awk ::: toupper-number ::: awk 'BEGIN{print toupper(12)}'
awk ::: substr-start-nan ::: awk 'BEGIN{print substr("abc", "x")}' 2>&1
awk ::: split-null-array-reset ::: awk 'BEGIN{a[5]=1; n=split("x y",a); print n, length(a)}'
awk ::: srand-time ::: awk 'BEGIN{srand(); print (rand()<1)}'
awk ::: srand-initial-seed ::: awk 'BEGIN{print srand()}'
awk ::: rand-first-value-deterministic ::: awk 'BEGIN{printf "%.4f\n", rand()}'
awk ::: int-conv ::: awk 'BEGIN{print int("3.9abc"), int(-0.5), int(1e18)}'
awk ::: exp-overflow ::: awk 'BEGIN{print exp(1000)}' 2>&1 | head -2
awk ::: sqrt-neg ::: awk 'BEGIN{print sqrt(-1)}' 2>&1 | head -2
awk ::: version-info-D ::: awk -D 2>&1 | head -0; echo rc=$?
awk ::: kernel-pattern-1 ::: printf 'a b\nc d\n' | awk '{ print $2 }'
awk ::: kernel-pattern-2 ::: printf 'CONFIG_X=y\nCONFIG_Y=m\n' | awk -F= '$2=="y"{print $1}'
awk ::: kernel-pattern-3 ::: printf '0000000000001000 T start\n' | awk '$2 ~ /^[tT]$/ {print $3}'
awk ::: autoconf-subs-style ::: printf 'S["A"]="1"\n' > subs.awk; printf '@A@\n' | awk -f subs.awk 2>&1 | head -2
awk ::: autoconf-subs-style-2 ::: cat > subs.awk <<'X'
BEGIN {
S["A"]="foo"
for (key in S) S_is_set[key] = 1
FS = ""
}
{
  line = $ 0
  nfields = split(line, field, "@")
  substed = 0
  len = length(field[1])
  for (i = 2; i < nfields; i++) {
    key = field[i]
    keylen = length(key)
    if (S_is_set[key]) {
      value = S[key]
      line = substr(line, 1, len) "" value "" substr(line, len + keylen + 3)
      len += length(value) + length(field[++i])
      substed = 1
    } else
      len += 1 + keylen
  }
  print line
}
X
printf 'x @A@ y\n' | awk -f subs.awk
awk ::: autoconf-defines-style ::: cat > d.awk <<'X'
BEGIN {
D["HAVE_X"]=" 1"
}
/^[\t ]*#[\t ]*(define|undef)[\t ]+[_abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ][_abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789]*([\t (]|$)/ {
  line = $ 0
  field = $ 2
  if (field == "define" || field == "undef") field = $3
  print "seen", field
}
X
printf '#undef HAVE_X\n#define Y 1\n' | awk -f d.awk
awk ::: libtool-style ::: echo '/usr/lib /usr/lib64' | awk '{for(i=1;i<=NF;i++) if(!($i in s)){s[$i]; printf "%s ", $i}; print ""}'
awk ::: shell-quote-idiom ::: echo "it's" | awk '{gsub(/\047/,"\047\\\047\047"); print}'
