# SPDX-License-Identifier: 0BSD
grep ::: basic ::: grep apple t.txt
grep ::: no-match-rc ::: grep zzz t.txt; echo rc=$?
grep ::: q-rc ::: grep -q apple t.txt; echo rc=$?
grep ::: q-nomatch ::: grep -q zzz t.txt; echo rc=$?
grep ::: s-silent-missing ::: grep -s x nofile; echo rc=$?
grep ::: missing-file-rc ::: grep x nofile 2>/dev/null; echo rc=$?
grep ::: v ::: grep -v apple t.txt
grep ::: i ::: grep -i hello words.txt
grep ::: c ::: grep -c apple t.txt
grep ::: n ::: grep -n apple t.txt
grep ::: H-h ::: grep -H apple t.txt; grep -h apple t.txt t.txt
grep ::: multi-file-names ::: grep apple t.txt words.txt
grep ::: l ::: grep -l apple t.txt words.txt
grep ::: L ::: grep -L apple t.txt words.txt
grep ::: o ::: echo 'foo123bar45' | grep -o '[0-9]\+'
grep ::: o-ere ::: echo 'foo123bar45' | grep -oE '[0-9]+'
grep ::: o-n ::: echo 'a1b2' | grep -on '[0-9]'
grep ::: o-b ::: echo 'foo bar' | grep -ob 'bar'
grep ::: b ::: grep -b apple t.txt
grep ::: w ::: printf 'cat\nconcat\ncat dog\n' | grep -w cat
grep ::: x ::: printf 'cat\nconcat\ncat dog\n' | grep -x cat
grep ::: F ::: printf 'a.b\naxb\n' | grep -F 'a.b'
grep ::: F-multi ::: printf 'a\nb\nc\n' | grep -F -e a -e c
grep ::: F-pattern-newline ::: printf 'a\nb\nc\n' | grep -F 'a
c'
grep ::: E ::: printf 'cat\ndog\nbird\n' | grep -E 'cat|dog'
grep ::: E-interval ::: printf 'aa\na\n' | grep -E 'a{2}'
grep ::: E-plus ::: printf 'aa\nb\n' | grep -E 'a+'
grep ::: bre-alt ::: printf 'cat\ndog\nbird\n' | grep 'cat\|dog'
grep ::: bre-plus ::: printf 'aa\nb\n' | grep 'a\+'
grep ::: bre-qmark ::: printf 'color\ncolour\n' | grep 'colou\?r'
grep ::: bre-interval ::: printf 'aa\na\n' | grep 'a\{2\}'
grep ::: w-esc ::: printf 'foo_1\n--\n' | grep '\w\+'
grep ::: W-esc ::: printf 'foo_1\n--\n' | grep '\W'
grep ::: s-esc ::: printf 'a b\nab\n' | grep 'a\sb'
grep ::: b-word ::: printf 'cat\nconcat\n' | grep '\bcat\b'
grep ::: word-anchors ::: printf 'cat\nconcat\n' | grep '\<cat\>'
grep ::: P-basic ::: printf 'a1\nb\n' | grep -P '\d'
grep ::: P-lookahead ::: printf 'foobar\nfoobaz\n' | grep -P 'foo(?=bar)'
grep ::: P-o ::: echo 'key=val' | grep -oP '(?<==).*'
grep ::: P-nongreedy ::: echo 'a<b>c<d>' | grep -oP '<.*?>'
grep ::: e-multi ::: grep -e apple -e cherry t.txt
grep ::: e-dash ::: printf -- '-x\ny\n' | grep -e -x
grep ::: dashdash ::: printf -- '-x\ny\n' | grep -- -x
grep ::: f-file ::: printf 'apple\ncherry\n' > pat; grep -f pat t.txt
grep ::: f-empty-file ::: : > pat; grep -f pat t.txt; echo rc=$?
grep ::: f-with-empty-line ::: printf 'zzz\n\n' > pat; grep -c -f pat t.txt
grep ::: empty-pattern ::: grep -c '' t.txt
grep ::: empty-pattern-v ::: grep -vc '' t.txt; echo rc=$?
grep ::: A-context ::: grep -A1 cherry t.txt
grep ::: B-context ::: grep -B1 cherry t.txt
grep ::: C-context ::: grep -C1 cherry ten.txt t.txt
grep ::: C-sep ::: grep -A1 -e one -e six ten.txt
grep ::: context-num ::: grep -2 five ten.txt
grep ::: group-separator ::: grep -A0 --group-separator=XX -e one -e six ten.txt
grep ::: no-group-separator ::: grep -A0 --no-group-separator -e one -e six ten.txt
grep ::: m ::: grep -m1 apple t.txt
grep ::: m-A ::: grep -m1 -A1 apple t.txt
grep ::: r ::: grep -r 'x' d --include='*.txt' | sort
grep ::: r-nofiles ::: grep -rl x d | sort
grep ::: r-include-multi ::: grep -rl '' d --include='*.c' --include='*.h' | sort
grep ::: r-exclude ::: grep -rl '' d --exclude='*.txt' | sort
grep ::: r-exclude-dir ::: grep -rl '' d --exclude-dir=sub | sort
grep ::: R ::: grep -Rl '' d | sort
grep ::: r-cwd ::: grep -r apple . | sort
grep ::: r-nodir-arg ::: grep -r apple | sort
grep ::: r-symlink ::: grep -r a d/lnk | head -3
grep ::: d-skip ::: grep -d skip x d; echo rc=$?
grep ::: d-recurse ::: grep -d recurse -l '' d | sort
grep ::: directory-error ::: grep x d 2>&1 | sed 's/^grep: //'; echo rc=$?
grep ::: D-skip ::: grep -D skip x t.txt
grep ::: z-null ::: grep -z 'y' nul.txt | od -An -c
grep ::: Z-null-names ::: grep -lZ apple t.txt | od -An -c
grep ::: null-data-lines ::: grep -c --null-data . t.txt
grep ::: a-binary ::: printf 'a\0b\n' | grep a
grep ::: a-text ::: printf 'a\0b\n' | grep -a a | od -An -c
grep ::: binary-without-match ::: printf 'a\0b\n' | grep -I a; echo rc=$?
grep ::: binary-files-text ::: printf 'a\0b\n' | grep --binary-files=text a | od -An -c
grep ::: color-never ::: grep --color=never apple t.txt
grep ::: color-always ::: grep --color=always apple t.txt | od -An -c | head -3
grep ::: color-always-o ::: echo 'abc' | grep --color=always b | od -An -c
grep ::: line-buffered ::: grep --line-buffered apple t.txt
grep ::: label ::: echo apple | grep -H --label=foo apple
grep ::: stdin-dash ::: echo apple | grep -H apple -
grep ::: T-initial-tab ::: grep -nT apple t.txt | od -An -c | head -2
grep ::: with-filename-long ::: grep --with-filename apple t.txt
grep ::: long-count ::: grep --count apple t.txt
grep ::: long-ignore-case ::: grep --ignore-case HELLO words.txt
grep ::: long-invert ::: grep --invert-match apple t.txt
grep ::: long-regexp ::: grep --regexp=apple t.txt
grep ::: long-fixed ::: grep --fixed-strings 'a.b' t.txt; echo rc=$?
grep ::: long-extended ::: grep --extended-regexp 'a|b' abc.txt
grep ::: long-quiet ::: grep --quiet apple t.txt; echo rc=$?
grep ::: long-files-with-matches ::: grep --files-with-matches apple t.txt
grep ::: long-files-without-match ::: grep --files-without-match zzz t.txt
grep ::: long-only-matching ::: echo abc | grep --only-matching b
grep ::: long-line-number ::: grep --line-number apple t.txt
grep ::: long-max-count ::: grep --max-count=1 apple t.txt
grep ::: long-word-regexp ::: printf 'cat\nconcat\n' | grep --word-regexp cat
grep ::: long-line-regexp ::: printf 'cat\nconcat\n' | grep --line-regexp cat
grep ::: long-context ::: grep --context=1 cherry t.txt
grep ::: long-after ::: grep --after-context=1 cherry t.txt
grep ::: long-recursive ::: grep --recursive -l x d | sort
grep ::: long-null ::: grep --null -l apple t.txt | od -An -c
grep ::: long-no-messages ::: grep --no-messages x nofile; echo rc=$?
grep ::: long-no-filename ::: grep --no-filename apple t.txt t.txt
grep ::: long-initial-tab ::: grep --initial-tab -n apple t.txt | od -An -c | head -2
grep ::: version ::: grep --version | head -1 | cut -c1-10
grep ::: back-ref ::: printf 'abab\nabba\n' | grep '\(ab\)\1'
grep ::: back-ref-E ::: printf 'abab\nabba\n' | grep -E '(ab)\1'
grep ::: bracket-class ::: printf 'a1\nbb\n' | grep '[[:digit:]]'
grep ::: bracket-negate ::: printf 'a\n1\n' | grep '[^a]'
grep ::: dot-star ::: printf 'abc\n' | grep -o '.*'
grep ::: anchor-begin ::: grep '^a' t.txt
grep ::: anchor-end ::: grep '3$' t.txt
grep ::: star-first ::: printf 'a*b\n' | grep '*b'
grep ::: star-ere-literal ::: printf 'a*b\n' | grep -E 'a\*b'
grep ::: brace-literal-bre ::: printf 'a{1}\n' | grep 'a{1}'
grep ::: plus-literal-bre ::: printf 'a+\n' | grep 'a+'
grep ::: pipe-literal-bre ::: printf 'a|b\n' | grep 'a|b'
grep ::: paren-literal-bre ::: printf '(a)\n' | grep '(a)'
grep ::: dollar-middle ::: printf 'a$b\n' | grep 'a$b'
grep ::: caret-middle ::: printf 'a^b\n' | grep 'a^b'
grep ::: long-line ::: i=0; : > big; while [ $i -lt 5000 ]; do printf 'abcdefghij' >> big; i=$((i+1)); done; echo >> big; grep -c 'ghij$' big
grep ::: nonl ::: grep -c end nonl.txt; grep end nonl.txt | od -An -c | tail -2
grep ::: empty-file ::: grep x e.txt; echo rc=$?
grep ::: utf8-dot ::: printf 'é\n' | LC_ALL=C.UTF-8 grep -o '.' 
grep ::: utf8-dot-C ::: printf 'é\n' | LC_ALL=C grep -o '.' | od -An -c
grep ::: utf8-class ::: printf 'é1\n' | LC_ALL=C.UTF-8 grep -o '[[:alpha:]]'
grep ::: utf8-i ::: printf 'É\n' | LC_ALL=C.UTF-8 grep -i 'é'
grep ::: utf8-w ::: printf 'café\n' | LC_ALL=C.UTF-8 grep -o '\w*'
grep ::: egrep ::: printf 'a\nb\n' | egrep 'a|b'
grep ::: fgrep ::: printf 'a.b\naxb\n' | fgrep 'a.b'
grep ::: egrep-version ::: egrep -c . t.txt
grep ::: kernel-1 ::: printf 'CONFIG_A=y\n# CONFIG_B is not set\n' | grep -v '^#'
grep ::: kernel-2 ::: printf 'foo\nbar\n' | grep -q -E '^(foo|baz)$'; echo rc=$?
grep ::: configure-1 ::: echo 'int main(){}' | grep -v 'conftest' 
grep ::: configure-2 ::: printf 'x86_64-pc-linux-gnu\n' | grep -c '^x86_64.*linux'
grep ::: configure-3 ::: printf 'a\n' | grep -c -e '' -e a
grep ::: configure-4 ::: printf 'ELF 64-bit\n' | grep -i 'elf'
grep ::: multiple-patterns-neg ::: grep -v -e apple -e banana t.txt
grep ::: only-matching-multi ::: echo 'aXbXc' | grep -o 'X'
grep ::: only-matching-empty ::: echo 'abc' | grep -o 'x*'; echo rc=$?
grep ::: ignore-case-class ::: printf 'ABC\n' | grep -i '[a-c]\+'
grep ::: count-multi ::: grep -c a t.txt words.txt
grep ::: ctx-overlap ::: grep -n -C1 -e two -e four ten.txt
grep ::: stdin-binary-names ::: printf 'x\n' | grep -c x -
grep ::: pattern-from-stdin ::: echo apple | grep -f - t.txt
grep ::: huge-file ::: seq 1 200000 > big.num; grep -c '99$' big.num
grep ::: perf-many-patterns ::: seq 1 2000 > pats; seq 1 50000 > big.num; grep -F -c -f pats big.num
grep ::: F-nul-before-match ::: printf 'abc\0libproc2.so\n' | grep -F libproc2 2>&1; echo rc=$?
grep ::: F-nul-before-match-a ::: printf 'abc\0libproc2.so\n' | grep -aF libproc2 | od -An -c; echo rc=$?
grep ::: F-nul-c ::: printf 'abc\0libproc2.so\nplain libproc2\nzzz\n' | grep -Fc libproc2
grep ::: F-nul-ac ::: printf 'abc\0libproc2.so\nplain libproc2\nzzz\n' | grep -Fac libproc2
grep ::: F-nul-oa ::: printf 'abc\0libproc2.so\nplain libproc2\n' | grep -Foa libproc2
grep ::: F-nul-o-binary ::: printf 'abc\0libproc2.so\n' | grep -Fo libproc2 2>&1; echo rc=$?
grep ::: F-nul-aw ::: printf 'abc\0libproc2.so\nlibproc2\0abc\n' | grep -Faw libproc2 | od -An -c
grep ::: F-nul-aw-inner ::: printf 'abc\0libproc2.so\n' | grep -Faw proc2; echo rc=$?
grep ::: F-nul-x ::: printf 'abc\0libproc2.so\n' | grep -Fx libproc2; echo rc=$?
grep ::: F-nul-x-piece ::: printf 'xx\0libproc2\0yy\n' | grep -Fx libproc2 2>&1; echo rc=$?
grep ::: F-nul-ax ::: printf 'xx\0libproc2\0yy\n' | grep -Fax libproc2; echo rc=$?
grep ::: F-nul-i ::: printf 'abc\0LibProc2.so\n' | grep -Fi libproc2 2>&1; echo rc=$?
grep ::: F-nul-ioa ::: printf 'abc\0LibProc2.so\n' | grep -Fioa libproc2
grep ::: F-nul-multi ::: printf 'abc\0libproc2.so\n' | grep -F -e zzz -e libproc2 2>&1; echo rc=$?
grep ::: F-nul-f ::: printf 'zzz\nlibproc2\n' > pats.tmp; printf 'abc\0libproc2.so\n' | grep -F -f pats.tmp 2>&1; echo rc=$?
grep ::: F-nul-l ::: printf 'abc\0libproc2.so\n' > nulf.tmp; grep -Fl libproc2 nulf.tmp
grep ::: F-nul-q ::: printf 'abc\0libproc2.so\n' | grep -Fq libproc2; echo rc=$?
grep ::: F-nul-v ::: printf 'abc\0libproc2.so\n' | grep -Fv libproc2 2>&1; echo rc=$?
grep ::: nul-aw-regex ::: printf 'abc\0libproc2.so\n' | grep -aw 'libproc2' | od -An -c
grep ::: nul-c-pieces ::: printf 'a\0b\0c\n' | grep -c ''
grep ::: nul-c-pieces-b ::: printf 'abc\0abc\nabc\0zzz\n' | grep -c b
grep ::: nul-v-pieces ::: printf 'abc\0\n' | grep -vc x
grep ::: nul-trailing ::: printf 'foo\0' | grep -vc x
grep ::: nul-x-regex ::: printf 'xx\0abc\0yy\n' | grep -x abc 2>&1; echo rc=$?
grep ::: nul-ac-text ::: printf 'a\0b\0c\n' | grep -ac ''
grep ::: empty-pat-c ::: printf 'a\n\nb\n' | grep -c -e ''
grep ::: empty-pat-v ::: printf 'a\n\nb\n' | grep -v -e ''; echo rc=$?
grep ::: empty-pat-vc ::: printf 'a\n\nb\n' | grep -vc -e ''; echo rc=$?
grep ::: empty-pat-vc-two ::: printf 'a\n' | grep -vc -e '' -e ''; echo rc=$?
grep ::: empty-pat-vc-more ::: printf 'a\n\nb\n' | grep -vc -e '' -e a; echo rc=$?
grep ::: empty-pat-vL ::: printf 'a\n' > a.tmp; grep -vL -e '' a.tmp; echo rc=$?
grep ::: empty-pat-vx ::: printf 'a\n\nb\n' | grep -vxc -e ''
grep ::: empty-pat-x ::: printf 'a\n\nb\n' | grep -nx -e ''
grep ::: empty-pat-w ::: printf 'foo bar\n\nfoo\n  \nbar-baz\n_x\n' | grep -w -e ''
grep ::: empty-pat-wn ::: printf 'foo bar\n\nfoo\n  \nbar-baz\n_x\n' | grep -wn -e ''
grep ::: empty-pat-wc ::: printf 'foo bar\n\nfoo\n  \nbar-baz\n_x\n' | grep -wc -e ''
grep ::: empty-pat-wv ::: printf 'foo bar\n\nfoo\n  \nbar-baz\n_x\n' | grep -wv -e ''
grep ::: empty-pat-wvc ::: printf 'foo bar\n\nfoo\n  \nbar-baz\n_x\n' | grep -wvc -e ''
grep ::: empty-pat-wvn ::: printf 'foo bar\n\nfoo\n  \nbar-baz\n_x\n' | grep -wvn -e ''
grep ::: empty-pat-w-more ::: printf 'foo bar\n\nfoo\n  \nbar-baz\n_x\n' | grep -w -e '' -e foo
grep ::: empty-pat-wv-more ::: printf 'foo bar\n\nfoo\n  \nbar-baz\n_x\n' | grep -wv -e '' -e foo
grep ::: empty-pat-wl ::: printf 'a b\n\n' > a.tmp; grep -wl -e '' a.tmp; echo rc=$?
grep ::: empty-pat-wL ::: printf 'a b\n\n' > a.tmp; grep -wL -e '' a.tmp; echo rc=$?
grep ::: empty-pat-wb ::: printf 'a b\n\n  \n' | grep -wb -e ''
grep ::: empty-pat-wo ::: printf 'a b\n\n  \n' | grep -wo -e ''; echo rc=$?
grep ::: empty-pat-wq ::: printf 'a b\n\n' | grep -wq -e ''; echo rc=$?
grep ::: empty-pat-wq-none ::: printf 'a b\nc\n' | grep -wq -e ''; echo rc=$?
grep ::: empty-pat-wz ::: printf 'a b\n\nc  d\n' | grep -wzc -e ''
grep ::: empty-pat-F-w ::: printf 'foo bar\n\nfoo\n  \n' | grep -F -w -e ''
grep ::: empty-pat-F-wc ::: printf 'foo bar\n\nfoo\n  \n' | grep -F -wc -e ''
grep ::: empty-pat-F-vc ::: printf 'a\nb\n' | grep -F -vc -e ''; echo rc=$?
grep ::: empty-pat-E-w ::: printf 'foo bar\n\nfoo\n  \n' | grep -E -w -e ''
grep ::: empty-pat-E-wv ::: printf 'foo bar\n\nfoo\n  \n' | grep -E -wv -e ''
grep ::: empty-pat-i-w ::: printf 'foo bar\n\nfoo\n  \n' | grep -i -w -e ''
grep ::: empty-pat-o-more ::: printf 'foo\nbar\nfoo foo\n' | grep -on -e '' -e foo
grep ::: empty-pat-color-more ::: printf 'foo\nbar\n' | grep --color=always -e '' -e foo | od -c | head -4
grep ::: empty-file-pat-c ::: printf 'a\n' | grep -c -f /dev/null; echo rc=$?
grep ::: empty-file-pat-cL ::: printf 'a\n' > a.tmp; grep -cL -f /dev/null a.tmp; echo rc=$?
grep ::: empty-file-pat-wc ::: printf 'a\n' | grep -wc -f /dev/null; echo rc=$?
grep ::: empty-file-pat-vo ::: printf 'a\n' | grep -vo -f /dev/null; echo rc=$?
grep ::: empty-file-pat-vc ::: printf 'a\n' | grep -vc -f /dev/null; echo rc=$?
grep ::: empty-line-pat-file-wc ::: printf '\n' > pf.tmp; printf 'a b\n\n  \n' | grep -wc -f pf.tmp
grep ::: empty-line-pat-file-wv ::: printf '\n' > pf.tmp; printf 'a b\n\n  \n' | grep -wv -f pf.tmp
grep ::: dir-error ::: grep foo d 2>&1; echo rc=$?
grep ::: dir-error-slash ::: grep foo d/ d/a.txt 2>&1; echo rc=$?
grep ::: dir-error-s ::: grep -s foo d; echo rc=$?
grep ::: dir-error-c ::: grep -c foo d 2>&1; echo rc=$?
grep ::: dir-error-c-files ::: grep -c x d d/a.txt 2>&1; echo rc=$?
grep ::: dir-error-l ::: grep -l x d d/a.txt 2>&1; echo rc=$?
grep ::: dir-error-L ::: grep -L x d d/a.txt 2>&1; echo rc=$?
grep ::: dir-error-q-match ::: grep -q x d/a.txt d 2>&1; echo rc=$?
grep ::: dir-error-q-nomatch ::: grep -q zzz d/a.txt d 2>&1; echo rc=$?
grep ::: dir-error-after-match ::: grep x d/a.txt d 2>&1; echo rc=$?
grep ::: dir-error-dot ::: grep x . 2>&1; echo rc=$?
grep ::: dir-error-stdin ::: grep x < d 2>&1; echo rc=$?
grep ::: dir-d-read ::: grep -d read x d d/a.txt 2>&1; echo rc=$?
grep ::: dir-d-skip ::: grep -d skip x d d/a.txt 2>&1; echo rc=$?
grep ::: dir-d-recurse ::: grep -d recurse -c x d | sort
grep ::: dir-r-no-error ::: grep -r -c x d | sort; echo rc=$?
grep ::: dir-d-invalid ::: grep -d bogus x d 2>&1 | head -1; echo rc=$?
grep ::: dir-D-invalid ::: grep -D bogus x d/a.txt 2>&1; echo rc=$?
grep ::: count-null ::: grep -cZ a t.txt words.txt | od -c | head -3
grep ::: count-with-l ::: grep -cl a t.txt; echo rc=$?
grep ::: count-with-L ::: grep -cL zzz t.txt; echo rc=$?
grep ::: count-with-L-match ::: grep -cL a t.txt; echo rc=$?
grep ::: invert-only-matching ::: grep -vo zzz t.txt; echo rc=$?
grep ::: invert-only-matching-count ::: grep -voc a t.txt; echo rc=$?
grep ::: max-count-zero ::: grep -m0 a t.txt; echo rc=$?
grep ::: max-count-zero-c ::: grep -c -m0 a t.txt; echo rc=$?
grep ::: max-count-negative ::: grep -m -1 a t.txt
grep ::: max-count-invalid ::: grep -m x a t.txt 2>&1; echo rc=$?
grep ::: context-invalid ::: grep -A x a t.txt 2>&1; echo rc=$?
grep ::: context-negative ::: grep -C -1 a t.txt 2>&1; echo rc=$?
grep ::: no-args-usage ::: grep 2>&1; echo rc=$?
grep ::: bad-option-usage ::: grep --bogus a 2>&1; echo rc=$?
