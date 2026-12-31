# SPDX-License-Identifier: 0BSD
find ::: name ::: find d -name '*.txt' | sort
find ::: iname ::: find d -iname 'A.TXT' | sort
find ::: path ::: find d -path '*sub*' | sort
find ::: ipath ::: find d -ipath '*SUB*' | sort
find ::: wholename ::: find d -wholename 'd/sub/*' | sort
find ::: regex ::: find d -regex 'd/.*\.txt' | sort
find ::: regex-type-ere ::: find d -regextype posix-extended -regex 'd/.*\.(c|h)' | sort
find ::: regextype-sed ::: find d -regextype sed -regex 'd/.*\.[ch]' | sort
find ::: iregex ::: find d -iregex '.*A\.TXT' | sort
find ::: type-f ::: find d -type f | sort
find ::: type-d ::: find d -type d | sort
find ::: type-l ::: find d -type l | sort
find ::: type-multi ::: find d -type f,l | sort
find ::: maxdepth ::: find d -maxdepth 1 | sort
find ::: maxdepth-0 ::: find d -maxdepth 0
find ::: mindepth ::: find d -mindepth 2 | sort
find ::: depth ::: find d -depth | head -20
find ::: depth-d-ops ::: find d -depth -type d | sort
find ::: and ::: find d -type f -a -name '*.c' | sort
find ::: or ::: find d \( -name '*.c' -o -name '*.h' \) | sort
find ::: or-implicit-print ::: find d -name '*.c' -o -name '*.h' | sort
find ::: not ::: find d -type f ! -name '*.txt' | sort
find ::: not-word ::: find d -type f -not -name '*.txt' | sort
find ::: and-word ::: find d -type f -and -name '*.c'
find ::: or-word ::: find d -name '*.c' -or -name '*.h' | sort
find ::: paren-nested ::: find d \( \( -name '*.c' \) -o \( -name '*.h' \) \) -type f | sort
find ::: empty ::: find d -empty | sort
find ::: size-c ::: find d -type f -size 2c | sort
find ::: size-plus ::: find d -type f -size +1c | sort
find ::: size-minus ::: find d -type f -size -3c | sort
find ::: size-k ::: find d -type f -size -1k | sort
find ::: size-blocks ::: find d -type f -size 1 | sort
find ::: perm-exact ::: find d -type f -perm 600
find ::: perm-slash ::: find d -type f -perm /u+x,g+x | sort
find ::: perm-minus ::: find d -type f -perm -644 | sort
find ::: perm-symbolic ::: find d -type f -perm u=rw | sort
find ::: perm-plus-old ::: find d -type d -perm -u+w | sort
find ::: executable ::: find . -maxdepth 1 -type f -executable | sort
find ::: readable ::: find d -maxdepth 1 -type f -readable | sort
find ::: writable ::: find d -maxdepth 1 -type f -writable | sort
find ::: newer ::: find d -type f -newer d/a.txt | sort
find ::: anewer-cnewer ::: find d -maxdepth 1 -type f -cnewer d/a.txt | sort | head -3
find ::: mtime ::: find d -type f -mtime +365 | sort
find ::: mtime-0 ::: touch fresh; find . -maxdepth 1 -type f -mtime 0 | sort
find ::: mmin ::: touch fresh; find . -maxdepth 1 -type f -mmin -5 | sort
find ::: atime ::: find d -type f -atime +1000 | sort | head -3
find ::: newermt ::: find d -type f -newermt '2021-01-01' | sort
find ::: newerXY ::: find d -type f -newerat '2021-01-01' | sort | head -3
find ::: daystart ::: find d -type f -daystart -mtime +100 | sort | head -3
find ::: user ::: find d -maxdepth 1 -type f -user root | sort | head -3
find ::: nouser ::: find d -nouser | head -2
find ::: group ::: find d -maxdepth 1 -type f -group root | sort | head -3
find ::: uid ::: find d -maxdepth 1 -type f -uid 0 | sort | head -3
find ::: links ::: find d -type f -links 2 | sort
find ::: samefile ::: find d -samefile d/a.txt | sort
find ::: inum ::: find d -inum $(stat -c %i d/a.txt) | sort
find ::: lname ::: find d -lname 'a.txt'
find ::: ilname ::: find d -ilname 'A.TXT'
find ::: xtype ::: find d -xtype f | sort
find ::: xtype-l ::: find d -xtype l | sort
find ::: follow ::: find -L d -type f | sort
find ::: follow-H ::: find -H d -type f | sort
find ::: follow-P ::: find -P d -type l | sort
find ::: follow-opt ::: find d -follow -type f | sort
find ::: print0 ::: find d -maxdepth 1 -type f -print0 | sort -z | od -An -c | head -3
find ::: printf-p ::: find d -maxdepth 1 -type f -printf '%p\n' | sort
find ::: printf-f ::: find d -maxdepth 1 -type f -printf '%f\n' | sort
find ::: printf-h ::: find d -type f -printf '%h\n' | sort
find ::: printf-P ::: find d -type f -printf '%P\n' | sort
find ::: printf-s ::: find d -type f -printf '%s %f\n' | sort
find ::: printf-m ::: find d -type f -printf '%m %f\n' | sort
find ::: printf-M ::: find d -type f -printf '%M %f\n' | sort
find ::: printf-T-at ::: find d -type f -printf '%T@\n' | sort
find ::: printf-T-plus ::: find d -type f -printf '%T+\n' | sort
find ::: printf-Tc ::: find d -type f -printf '%TY-%Tm-%Td %TH:%TM:%TS\n' | sort
find ::: printf-A ::: find d -maxdepth 1 -type f -printf '%A@\n' | head -1 | cut -c1-3
find ::: printf-u-g ::: find d -maxdepth 1 -type f -printf '%u %g %U %G\n' | sort | head -2
find ::: printf-i-n ::: find d -maxdepth 1 -type f -printf '%n\n' | sort | head -3
find ::: printf-y-l ::: find d -maxdepth 1 -printf '%y %l\n' | sort | head -8
find ::: printf-d ::: find d -printf '%d %p\n' | sort
find ::: printf-k-b ::: find d -type f -printf '%k %b\n' | sort | head -2
find ::: printf-octal-escapes ::: find d -maxdepth 0 -printf '%p\\n\t|\n'
find ::: printf-percent ::: find d -maxdepth 0 -printf '100%%\n'
find ::: printf-width ::: find d -type f -printf '%-12f|%5s|\n' | sort | head -3
find ::: printf-no-newline ::: find d -maxdepth 0 -printf '%p'
find ::: fprint ::: find d -maxdepth 1 -type f -fprint out.txt; sort out.txt
find ::: fprintf ::: find d -maxdepth 0 -fprintf out.txt '%p\n'; cat out.txt
find ::: ls ::: find d -maxdepth 1 -type f -name 'b.c' -ls | awk '{print $3, $5, $6, $7, $8, $9, $10, $11}'
find ::: fls ::: find d -maxdepth 1 -name 'b.c' -fls out.txt; wc -l < out.txt
find ::: print-explicit ::: find d -name a.txt -print
find ::: print-twice ::: find d -name a.txt -print -print
find ::: prune ::: find d -name sub -prune -o -type f -print | sort
find ::: prune-depth-interplay ::: find d \( -name sub -o -name other \) -prune -o -print | sort
find ::: quit ::: find d -name '*.txt' -print -quit
find ::: delete ::: cp -r d dd; find dd -name '*.txt' -delete; find dd | sort
find ::: delete-dir ::: cp -r d dd; find dd/sub -delete; find dd | sort | head -20
find ::: exec-semi ::: find d -name '*.c' -exec echo found {} \;
find ::: exec-plus ::: find d -type f -name '*.txt' -exec echo {} + | tr ' ' '\n' | sort
find ::: exec-plus-multiple ::: find d -type f -exec echo {} + | wc -l
find ::: exec-brace-middle ::: find d -name a.txt -exec echo x{}y \;
find ::: exec-rc-true ::: find d -name a.txt -exec false \; -o -print
find ::: exec-and ::: find d -name '*.c' -exec test -f {} \; -print
find ::: exec-sh-c ::: find d -type f -name '*.c' -exec sh -c 'echo $0' {} \;
find ::: execdir ::: find d -name c.h -execdir echo {} \;
find ::: execdir-plus ::: find d -name '*.h' -execdir echo {} +
find ::: ok ::: find d -name b.c -ok echo {} \; < /dev/null
find ::: exec-grep ::: find d -type f -exec grep -l x {} + | sort
find ::: exec-pwd ::: find d -maxdepth 0 -execdir pwd \; | sed "s|$PWD|.|"
find ::: multiple-paths ::: find d/sub t.txt -type f | sort
find ::: no-path ::: cd d; find -type f | sort
find ::: path-trailing-slash ::: find d/ -maxdepth 1 | sort
find ::: path-dotdot ::: find d/../d/sub -maxdepth 0
find ::: path-nonexistent ::: find nonesuch 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
find ::: path-nonexistent-rc ::: find nonesuch 2>/dev/null; echo rc=$?
find ::: noleaf ::: find d -noleaf -type f | sort | head -3
find ::: xdev ::: find d -xdev -type f | sort | head -3
find ::: mount ::: find d -mount -type f | sort | head -3
find ::: ignore-readdir-race ::: find d -ignore_readdir_race -type f | sort | head -3
find ::: files0-from ::: printf 'd/a.txt\0d/b.c\0' > list0; find -files0-from list0 -type f | sort
find ::: fstype ::: find d -maxdepth 0 -printf '%F\n' | head -1
find ::: fstype-test ::: find d -maxdepth 0 -fstype overlay -o -maxdepth 0 -print
find ::: true-false ::: find d -maxdepth 0 -true -print
find ::: false ::: find d -maxdepth 0 -false -o -print
find ::: comma ::: find d -maxdepth 0 -print , -print
find ::: depth-prune-ignored ::: find d -depth -name sub -prune 2>&1 | head -2
find ::: dollar-expr-implicit ::: find d -maxdepth 1 -name 'a*' -o -name 'b*' | sort
find ::: sort-path ::: find d -type f | LC_ALL=C sort
find ::: kernel-1 ::: find d -type f -name '*.c' -o -type f -name '*.h' | sort
find ::: kernel-2 ::: find d -maxdepth 1 -type f -printf '%T@\n' | sort -n | tail -1 | cut -c1-5
find ::: autoconf-1 ::: find d -name '*.txt' -type f -print | sed 's|^d/||' | sort
find ::: cp-pipe ::: find d -type f -name '*.h' | cpio -o 2>/dev/null | wc -c
find ::: xargs-pipe ::: find d -type f -name '*.txt' -print0 | xargs -0 ls | sort
find ::: unreadable-dir ::: mkdir -p ud/in; chmod 000 ud/in; find ud 2>&1 | sed 's/^[^:]*: //'; chmod 755 ud/in; echo rc=$?
find ::: size-large ::: truncate -s 3M big.bin 2>/dev/null || head -c 3145728 /dev/zero > big.bin; find . -maxdepth 1 -size +2M | sort
find ::: size-M ::: head -c 3145728 /dev/zero > big.bin; find . -maxdepth 1 -size +2M -printf '%f\n'
find ::: long-path ::: p=a; i=0; while [ $i -lt 40 ]; do p=$p/abcdefghijklmnopqrstuvwxyz; i=$((i+1)); done; mkdir -p $p; find a -type d | wc -l
find ::: many-files ::: mkdir m; i=0; while [ $i -lt 2000 ]; do : > m/f$i; i=$((i+1)); done; find m -type f | wc -l
find ::: unicode-name ::: : > 'é.txt'; find . -maxdepth 1 -name 'é*'
find ::: newline-name-print0 ::: find d -name 'new*' -print0 | od -An -c | head -2
find ::: version ::: find --version 2>&1 | head -1 | cut -c1-6
find ::: help-rc ::: find --help >/dev/null 2>&1; echo rc=$?
find ::: noargs-unknown-pred ::: find d -bogus 2>&1 | sed 's/^[^:]*: //' | head -1; echo rc=$?
find ::: status-after-delete ::: cp -r d dd; find dd -name 'nonexist' -delete; echo rc=$?
find ::: comma-print ::: find d -maxdepth 0 -print , -print
find ::: comma-implicit-print ::: find d -maxdepth 1 -name a.txt , -name b.c
find ::: comma-paren ::: find d -maxdepth 1 \( -name a.txt , -name b.c \) -print | sort
find ::: comma-left-effect ::: find d -maxdepth 1 -name a.txt -print , -name zzz -print
find ::: comma-types ::: find d -maxdepth 1 -type d , -type f | sort
find ::: comma-or-precedence ::: find d -maxdepth 1 -name a.txt -o -name b.c , -name zzz -print
find ::: comma-or-precedence-2 ::: find d -maxdepth 1 \( -name a.txt -o -name b.c \) -print , -name sub -print | sort
find ::: comma-true-false ::: find d -maxdepth 0 -true , -false -print; echo rc=$?
find ::: comma-false-true ::: find d -maxdepth 0 -false , -true -print
find ::: comma-not ::: find d -maxdepth 0 ! -true , -print
find ::: comma-prune ::: find d -name sub -prune -print , -name 'a.*' -print | sort
find ::: comma-exec ::: find d -maxdepth 1 -name a.txt -exec echo left {} \; , -name b.c -exec echo right {} \;
find ::: comma-leading ::: find d -maxdepth 0 , -print 2>&1; echo rc=$?
find ::: comma-trailing ::: find d -maxdepth 0 , 2>&1; echo rc=$?
find ::: comma-double ::: find d -maxdepth 0 , , -print 2>&1; echo rc=$?
find ::: fls-file ::: find d -maxdepth 1 -name b.c -fls out.txt; wc -l < out.txt; sed 's/^ *[0-9]* *[0-9]* //' out.txt
find ::: fls-stdout ::: find d -maxdepth 1 -name b.c -fls /dev/stdout | sed 's/^ *[0-9]* *[0-9]* //'
find ::: fls-no-stdout-output ::: find d -maxdepth 1 -name b.c -fls out.txt | wc -l
find ::: fls-twice-same-file ::: find d -maxdepth 1 -name b.c -fls out.txt -fls out.txt; wc -l < out.txt
find ::: fls-and-print ::: find d -maxdepth 1 -name b.c -fls out.txt -print; wc -l < out.txt
find ::: fls-missing-arg ::: find d -fls 2>&1; echo rc=$?
find ::: fls-bad-dir ::: find d -maxdepth 0 -fls /nonexistent/o 2>&1; echo rc=$?
find ::: fls-space-name ::: find d -name 'sp ace.txt' -fls o.txt; sed 's/^ *[0-9]* *[0-9]* //' o.txt
find ::: fls-newline-name ::: find d -name 'new*' -fls o.txt; sed 's/^ *[0-9]* *[0-9]* //; s/ [A-Z][a-z][a-z] [ 0-9][0-9] [ 0-9:]*[0-9] / DATE /' o.txt
find ::: fls-symlink ::: find d -name lnk -fls o.txt; sed 's/^ *[0-9]* *[0-9]* //; s/ [A-Z][a-z][a-z] [ 0-9][0-9] [ 0-9:]*[0-9] / DATE /' o.txt
find ::: ls-columns ::: find d/a.txt d/b.c -ls | sed 's/^ *[0-9]* *[0-9]* //'
find ::: ls-escapes ::: mkdir e; for n in 'a"b' 'a\b' 'a	b' 'a b'; do : > "e/$n"; done; touch -d 2020-01-01 e/*; find e -type f -ls | sed 's/^ *[0-9]* *[0-9]* //' | sort
find ::: ls-escapes-utf8 ::: mkdir e; : > e/é; touch -d 2020-01-01 e/é; find e -type f -ls | sed 's/^ *[0-9]* *[0-9]* //'
find ::: ls-link-escapes ::: mkdir e; ln -s 'x y' e/l; find e -type l -ls | sed 's/^ *[0-9]* *[0-9]* //; s/ [A-Z][a-z][a-z] [ 0-9][0-9] [ 0-9:]*[0-9] / DATE /'
find ::: files0-from-file ::: printf 'd/a.txt\0d/b.c\0' > list0; find -files0-from list0 -type f | sort
find ::: files0-from-no-final-nul ::: printf 'd/a.txt\0d/b.c' > list0; find -files0-from list0 -type f | sort
find ::: files0-from-stdin ::: printf 'd/a.txt\0d/b.c\0' | find -files0-from - -type f | sort
find ::: files0-from-dev-stdin ::: printf 'd/a.txt\0d/b.c\0' | find -files0-from /dev/stdin | sort
find ::: files0-from-empty ::: : > list0; find -files0-from list0; echo rc=$?
find ::: files0-from-dev-null ::: find -files0-from /dev/null; echo rc=$?
find ::: files0-from-dir-start ::: printf 'd\0' > list0; find -files0-from list0 -maxdepth 1 | sort
find ::: files0-from-two ::: printf 'd/a.txt\0d/b.c\0' > list0; find -files0-from list0 -print0 | od -c
find ::: files0-from-missing ::: printf 'd/a.txt\0nonesuch\0d/b.c\0' > list0; find -files0-from list0 2>&1; echo rc=$?
find ::: files0-from-zero-length ::: printf 'd/a.txt\0\0d/b.c\0' > list0; find -files0-from list0 2>/dev/null; echo rc=$?
find ::: files0-from-zero-length-msg ::: printf 'd/a.txt\0\0d/b.c\0' > list0; find -files0-from list0 2>&1 >/dev/null
find ::: files0-from-newline-list ::: printf 'd/a.txt\nd/b.c\n' > list0; find -files0-from list0 -type f 2>&1; echo rc=$?
find ::: files0-from-nofile ::: find -files0-from nonesuch 2>&1; echo rc=$?
find ::: files0-from-dir-as-list ::: find -files0-from d 2>&1; echo rc=$?
find ::: files0-from-no-arg ::: find -files0-from 2>&1; echo rc=$?
find ::: files0-from-with-operand ::: printf 'd/a.txt\0' > list0; find d -files0-from list0 2>&1; echo rc=$?
find ::: files0-from-with-L ::: printf 'd/lnk\0' > list0; find -L -files0-from list0 -type f
find ::: files0-from-after-maxdepth ::: printf 'd/a.txt\0d/b.c\0' > list0; find -maxdepth 0 -files0-from list0 | sort
find ::: files0-from-expression ::: printf 'd/a.txt\0d/b.c\0' > list0; find -files0-from list0 -name a.txt
find ::: path-after-expression ::: find d -name a.txt y 2>&1; echo rc=$?
find ::: regex-newline-dot ::: find d -regex 'd/.*\.txt' | sort | od -c | head -5
find ::: regex-newline-name-dot ::: find d -regex 'd/new.line.txt' | od -c | head -3
find ::: regex-newline-name-star ::: find d -regex 'd/new.*' | od -c | head -3
find ::: regex-newline-negated-set ::: find d -regex 'd/new[^a]line.txt' | od -c | head -3
find ::: regex-newline-literal ::: find d -regex "d/new$(printf '\n')line.txt" | od -c | head -3
find ::: regex-newline-escaped-dot ::: find d -regex 'd/new\.line.txt'; echo rc=$?
find ::: regex-newline-posix-extended ::: find d -regextype posix-extended -regex 'd/.*txt' | sort | od -c | head -4
find ::: regex-newline-posix-basic ::: find d -regextype posix-basic -regex 'd/new.line.txt' | od -c | head -3
find ::: regex-dot-in-bracket ::: find d -regex 'd/[.]*b[.]c'; echo rc=$?
find ::: regex-iregex-newline ::: find d -iregex 'D/NEW.LINE.TXT'; echo rc=$?
find ::: msg-unknown-predicate ::: find d -bogus 2>&1; echo rc=$?
find ::: msg-missing-name ::: find d -name 2>&1; echo rc=$?
find ::: msg-missing-type ::: find d -type 2>&1; echo rc=$?
find ::: msg-bad-type ::: find d -type q 2>&1; echo rc=$?
find ::: msg-bad-type-list ::: find d -type f,x 2>&1; echo rc=$?
find ::: msg-bad-type-run ::: find d -type fd 2>&1; echo rc=$?
find ::: msg-exec-unterminated ::: find d -exec echo 2>&1; echo rc=$?
find ::: msg-exec-brace-unterminated ::: find d -exec echo {} 2>&1; echo rc=$?
find ::: msg-paren-open ::: find d \( -name a.txt 2>&1; echo rc=$?
find ::: msg-paren-close ::: find d \( -name a.txt \) \) 2>&1; echo rc=$?
find ::: msg-paren-empty ::: find d \( \) 2>&1; echo rc=$?
find ::: msg-or-trailing ::: find d -name a.txt -o 2>&1; echo rc=$?
find ::: msg-or-leading ::: find d -o -name a.txt 2>&1; echo rc=$?
find ::: msg-not-trailing ::: find d ! 2>&1; echo rc=$?
find ::: msg-nonexistent ::: find nonesuch 2>&1; echo rc=$?
find ::: msg-nonexistent-then-ok ::: find nonesuch d -maxdepth 0 2>&1; echo rc=$?
find ::: msg-nonexistent-newer ::: find d -newer nonesuch 2>&1; echo rc=$?
find ::: msg-size-bad ::: find d -size x 2>&1; echo rc=$?
find ::: msg-size-bad-unit ::: find d -size 1x 2>&1; echo rc=$?
find ::: msg-size-bad-suffix ::: find d -size 1kk 2>&1; echo rc=$?
find ::: msg-mtime-bad ::: find d -mtime x 2>&1; echo rc=$?
find ::: msg-mmin-bad ::: find d -mmin 1x 2>&1; echo rc=$?
find ::: msg-links-bad ::: find d -links x 2>&1; echo rc=$?
find ::: msg-inum-bad ::: find d -inum x 2>&1; echo rc=$?
find ::: msg-perm-bad ::: find d -perm xyz 2>&1; echo rc=$?
find ::: msg-perm-missing ::: find d -perm 2>&1; echo rc=$?
find ::: msg-user-bad ::: find d -user nosuchuserx 2>&1; echo rc=$?
find ::: msg-group-bad ::: find d -group nosuchgroupx 2>&1; echo rc=$?
find ::: msg-maxdepth-bad ::: find d -maxdepth x 2>&1; echo rc=$?
find ::: msg-maxdepth-negative ::: find d -maxdepth -1 2>&1; echo rc=$?
find ::: msg-mindepth-missing ::: find d -mindepth 2>&1; echo rc=$?
find ::: msg-regex-bad ::: find d -regex '\(' 2>&1; echo rc=$?
find ::: msg-regextype-bad ::: find d -regextype bogus 2>&1; echo rc=$?
find ::: msg-fprint-bad-dir ::: find d -fprint /nonexistent/x 2>&1; echo rc=$?
find ::: msg-fprintf-no-format ::: find d -fprintf out.txt 2>&1; echo rc=$?
find ::: msg-printf-unknown ::: find d -maxdepth 0 -printf '%Q|\n' 2>&1; echo rc=$?
find ::: msg-printf-unknown-flags ::: find d -maxdepth 0 -printf '[%5z]\n' 2>/dev/null; echo rc=$?
find ::: msg-printf-trailing-percent ::: find d -maxdepth 0 -printf 'a%' 2>&1; echo rc=$?
find ::: msg-printf-percent-pair ::: find d -maxdepth 0 -printf '100%%\n' 2>&1
find ::: help-stdout ::: find --help >/dev/null; echo rc=$?
find ::: help-has-usage ::: find --help | head -1 | cut -c1-6 | tr A-Z a-z
find ::: help-single-dash ::: find -help >/dev/null; echo rc=$?
find ::: version-single-dash ::: find -version | head -1 | cut -c1-4
find ::: version-rc ::: find --version >/dev/null; echo rc=$?
