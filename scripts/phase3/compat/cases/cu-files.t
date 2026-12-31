# SPDX-License-Identifier: 0BSD
ls ::: plain ::: ls d
ls ::: a ::: ls -a d
ls ::: A ::: ls -A d
ls ::: l ::: ls -l d | sed 's/^\(.\{10\}\) *[0-9]* [^ ]* *[^ ]* *\([0-9]*\) .*[0-9:]\{5\} /\1 \2 /'
ls ::: l-time ::: ls -l --time-style=long-iso d/b.c | awk '{print $1, $6, $7, $8}'
ls ::: l-fulltime ::: ls -l --full-time d/b.c | awk '{print $6, $7, $9}'
ls ::: l-numeric ::: ls -ln d/b.c | awk '{print $3, $4}'
ls ::: h ::: head -c 2048 /dev/zero > k.bin; ls -lh k.bin | awk '{print $5}'
ls ::: hs-si ::: head -c 2048 /dev/zero > k.bin; ls -l --si k.bin | awk '{print $5}'
ls ::: 1 ::: ls -1 d
ls ::: R ::: ls -R d
ls ::: d ::: ls -d d d/sub
ls ::: F ::: ls -F d
ls ::: p ::: ls -p d
ls ::: i ::: ls -i d/a.txt | awk '{print ($1>0)}'
ls ::: s ::: ls -s d/a.txt | awk '{print $1}'
ls ::: t ::: ls -t d
ls ::: tr ::: ls -tr d
ls ::: S ::: ls -S d
ls ::: X ::: ls -X d
ls ::: v ::: ls -v ver.txt; ls -v d
ls ::: r ::: ls -r d
ls ::: u-c ::: ls -lu d/a.txt >/dev/null; ls -lc d/a.txt > /dev/null; echo ok
ls ::: L ::: ls -L d/lnk; ls -lL d/lnk | cut -c1
ls ::: H ::: ls -H d/lnk
ls ::: q ::: ls -q d
ls ::: b ::: ls -b d
ls ::: N ::: ls -N d | head -3
ls ::: Q ::: ls -Q d
ls ::: x ::: ls -x d
ls ::: C ::: ls -C d
ls ::: m ::: ls -m d
ls ::: group-dirs-first ::: ls --group-directories-first d
ls ::: color-never ::: ls --color=never d | head -2
ls ::: color-always ::: ls --color=always d | head -3 | od -An -c | head -5
ls ::: color-always-F ::: ls --color=always -F d | od -An -c | head -4
ls ::: I ::: ls -I '*.txt' d
ls ::: hide ::: ls --hide='*.txt' d
ls ::: ignore-backups ::: : > bk~; ls -B | tr '\n' ' '
ls ::: sort-time ::: ls --sort=time d; ls --sort=size d; ls --sort=extension d; ls --sort=none d | wc -l
ls ::: time-access ::: ls -l --time=atime d/b.c >/dev/null; echo $?
ls ::: file-arg-missing ::: ls nofile 2>&1 | sed 's/^[^:]*: //'; ls nofile 2>/dev/null; echo rc=$?
ls ::: dir-trailing-slash ::: ls -l d/lnk/ 2>&1 | head -1 | cut -c1
ls ::: ls-utf8 ::: : > 'é.txt'; LC_ALL=C.UTF-8 ls é.txt
ls ::: ls-locale-sort ::: : > B; : > a; : > A; : > b; ls | tr '\n' ' '
ls ::: ls-locale-sort-utf8 ::: : > B; : > a; : > A; : > b; LC_ALL=C.UTF-8 ls | tr '\n' ' '
ls ::: version ::: ls --version | head -1 | cut -c1-12
cp ::: basic ::: cp t.txt x; cat x
cp ::: R ::: cp -R d dd; find dd | sort | head -30
cp ::: r-trailing ::: mkdir out; cp -r d/ out; find out | sort
cp ::: r-dir-dot ::: mkdir out; cp -r d/. out; find out | sort | head -5
cp ::: a ::: cp -a d dd; ls -lR --time-style=+%Y dd | grep -v total | awk '{print $1,$6,$7,$8}' | sort | head -30
cp ::: a-owner-links ::: cp -a d dd; stat -c '%F %a %Y %N' dd/lnk dd/a.txt; [ "$(stat -c %i dd/a.txt)" = "$(stat -c %i dd/hard)" ] && echo hardlinks-kept
cp ::: p ::: cp -p d/b.c x; stat -c '%a %Y' x
cp ::: preserve-list ::: cp --preserve=mode,timestamps d/b.c x; stat -c '%a %Y' x
cp ::: preserve-all ::: cp --preserve=all d/b.c x; stat -c '%a %Y' x
cp ::: no-preserve ::: cp --no-preserve=mode d/b.c x; stat -c '%a' x
cp ::: f ::: cp t.txt x; chmod 400 x; cp -f abc.txt x; cat x
cp ::: i-noninteractive ::: cp t.txt x; echo n | cp -i abc.txt x 2>/dev/null; cat x | head -1
cp ::: n ::: cp t.txt x; cp -n abc.txt x; head -1 x
cp ::: u ::: cp t.txt x; touch -d '2000-01-01' x; cp -u abc.txt x; cat x | head -1
cp ::: v ::: cp -v t.txt x
cp ::: l-hardlink ::: cp -l t.txt x; [ "$(stat -c %i t.txt)" = "$(stat -c %i x)" ] && echo same
cp ::: s-symlink ::: cp -s t.txt x; readlink x
cp ::: L ::: cp -L d/lnk x; [ -L x ] && echo link || echo file
cp ::: P ::: cp -P d/lnk x; [ -L x ] && echo link || echo file
cp ::: d ::: cp -d d/lnk x; [ -L x ] && echo link || echo file
cp ::: H ::: cp -RH d/lnk x; [ -L x ] && echo link || echo file
cp ::: T ::: mkdir tgt; cp -T t.txt tgt 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
cp ::: t ::: mkdir tgt; cp -t tgt t.txt abc.txt; ls tgt
cp ::: target-dir-long ::: mkdir tgt; cp --target-directory=tgt t.txt abc.txt; ls tgt
cp ::: no-target-directory ::: cp -T t.txt x; cat x | head -1
cp ::: multiple-to-dir ::: mkdir tgt; cp t.txt abc.txt tgt; ls tgt
cp ::: multiple-to-file-error ::: cp t.txt abc.txt x 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
cp ::: dir-no-r ::: cp d x 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
cp ::: same-file ::: cp t.txt t.txt 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
cp ::: parents ::: mkdir out; cp --parents d/sub/c.h out; find out | sort
cp ::: remove-destination ::: cp t.txt x; chmod 444 x; cp --remove-destination abc.txt x; cat x
cp ::: backup ::: cp t.txt x; cp --backup abc.txt x; ls x*
cp ::: backup-numbered ::: cp t.txt x; cp --backup=numbered abc.txt x; cp --backup=numbered abc.txt x; ls x*
cp ::: b-short ::: cp t.txt x; cp -b abc.txt x; ls x*
cp ::: suffix ::: cp t.txt x; cp -b -S .bak abc.txt x; ls x*
cp ::: sparse ::: truncate -s 1M sp; cp --sparse=always sp sp2; stat -c '%s %b' sp2 | awk '{print $1, ($2<100)}'
cp ::: reflink ::: cp --reflink=auto t.txt x; cat x | head -1
cp ::: attributes-only ::: cp --attributes-only t.txt x; stat -c %s x
cp ::: update-none ::: cp t.txt x; cp --update=none abc.txt x; head -1 x
cp ::: dev-null ::: cp /dev/null x; stat -c %s x
cp ::: special-fifo ::: mkfifo ff; cp -a ff ff2; stat -c %F ff2
cp ::: dest-is-symlink-dir ::: mkdir real; ln -s real lnkdir; cp t.txt lnkdir; ls real
cp ::: large-file ::: head -c 20000000 /dev/zero > big20; cp big20 big21; cmp big20 big21 && echo ok
cp ::: cp-dest-perm-new ::: umask 077; cp t.txt x; stat -c %a x
cp ::: cp-mode-exec ::: cp prog.sh x; stat -c %a x
cp ::: version ::: cp --version | head -1 | cut -c1-12
mv ::: basic ::: cp t.txt x; mv x y; cat y | head -1; ls x 2>&1 | wc -l
mv ::: f ::: cp t.txt x; cp abc.txt y; chmod 400 y; mv -f x y; head -1 y
mv ::: n ::: cp t.txt x; cp abc.txt y; mv -n x y; head -1 y; ls x
mv ::: u ::: cp t.txt x; cp abc.txt y; touch -d 2000-01-01 x; mv -u x y; head -1 y
mv ::: v ::: cp t.txt x; mv -v x y
mv ::: t ::: mkdir tgt; cp t.txt x; mv -t tgt x; ls tgt
mv ::: T ::: cp t.txt x; mv -T x y; ls y
mv ::: multiple ::: mkdir tgt; cp t.txt x; cp t.txt y; mv x y tgt; ls tgt
mv ::: dir ::: cp -r d dd; mv dd ee; ls ee | head -3
mv ::: dir-into-dir ::: mkdir tgt; cp -r d dd; mv dd tgt; ls tgt
mv ::: backup ::: cp t.txt x; cp abc.txt y; mv --backup y x; ls x*; 
mv ::: backup-suffix ::: cp t.txt x; cp abc.txt y; mv -b -S .old y x; ls x*
mv ::: same ::: mv t.txt t.txt 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
mv ::: nonexistent ::: mv nofile x 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
mv ::: preserve-metadata ::: cp -p d/b.c x; mv x y; stat -c '%a %Y' y
mv ::: symlink ::: mv d/lnk dd_lnk; readlink dd_lnk; ls d/lnk 2>&1 | wc -l
mv ::: hardlink-preserved ::: cp -a d dd; mv dd/a.txt dd/moved; [ "$(stat -c %i dd/moved)" = "$(stat -c %i dd/hard)" ] && echo same
mv ::: no-clobber-rc ::: cp t.txt x; cp abc.txt y; mv -n x y; echo rc=$?
mv ::: ending-slash ::: mkdir dd; mv dd/ ee/; ls -d ee
mv ::: update-none ::: cp t.txt x; cp abc.txt y; mv --update=none x y; head -1 y
rm ::: basic ::: cp t.txt x; rm x; ls x 2>&1 | wc -l
rm ::: f-missing ::: rm -f nofile; echo rc=$?
rm ::: missing ::: rm nofile 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
rm ::: r ::: cp -r d dd; rm -r dd; ls dd 2>&1 | wc -l
rm ::: rf ::: cp -r d dd; rm -rf dd; ls dd 2>&1 | wc -l
rm ::: fr-order ::: cp -r d dd; rm -fr dd; echo rc=$?
rm ::: R ::: cp -r d dd; rm -R dd; ls dd 2>&1 | wc -l
rm ::: dir-no-r ::: rm d 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
rm ::: d-empty ::: mkdir ee; rm -d ee; ls ee 2>&1 | wc -l
rm ::: d-nonempty ::: rm -d d 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
rm ::: i-noninteractive ::: cp t.txt x; echo n | rm -i x 2>/dev/null; ls x
rm ::: v ::: cp t.txt x; rm -v x
rm ::: I ::: cp t.txt x; rm -I x; echo rc=$?
rm ::: dash-name ::: cp t.txt ./-x; rm -- -x; ls -- -x 2>&1 | wc -l
rm ::: readonly-file ::: cp t.txt x; chmod 400 x; rm -f x; ls x 2>&1 | wc -l
rm ::: readonly-dir ::: mkdir -p ro/in; chmod 500 ro; rm -rf ro 2>&1 | sed 's/^[^:]*: //'; chmod 700 ro; echo done
rm ::: one-file-system ::: cp -r d dd; rm -r --one-file-system dd; ls dd 2>&1 | wc -l
rm ::: no-preserve-root ::: cp -r d dd; rm -rf --no-preserve-root dd; ls dd 2>&1 | wc -l
rm ::: preserve-root ::: rm -rf / 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
rm ::: symlink-not-followed ::: ln -s d lnk2; rm lnk2; ls d | head -1
rm ::: deep ::: p=a; i=0; while [ $i -lt 100 ]; do p=$p/abcdefghij; i=$((i+1)); done; mkdir -p $p; rm -rf a; ls a 2>&1 | wc -l
rm ::: many ::: mkdir m; i=0; while [ $i -lt 3000 ]; do : > m/f$i; i=$((i+1)); done; rm -rf m; ls m 2>&1 | wc -l
mkdir ::: basic ::: mkdir x; ls -d x
mkdir ::: p ::: mkdir -p a/b/c; find a | sort
mkdir ::: p-existing ::: mkdir -p d; echo rc=$?
mkdir ::: existing-error ::: mkdir d 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
mkdir ::: m ::: mkdir -m 700 x; stat -c %a x
mkdir ::: m-symbolic ::: mkdir -m u=rwx,g=rx x; stat -c %a x
mkdir ::: p-m ::: mkdir -p -m 750 a/b; stat -c '%a %a' a a/b
mkdir ::: v ::: mkdir -v x
mkdir ::: pv ::: mkdir -pv a/b
mkdir ::: multi ::: mkdir x y z; ls -d x y z
mkdir ::: umask ::: umask 027; mkdir x; stat -c %a x
mkdir ::: parents-long ::: mkdir --parents a/b; ls a
mkdir ::: mode-long ::: mkdir --mode=711 x; stat -c %a x
mkdir ::: version-probe ::: mkdir --version >/dev/null 2>&1; echo rc=$?
rmdir ::: basic ::: mkdir x; rmdir x; ls x 2>&1 | wc -l
rmdir ::: p ::: mkdir -p a/b/c; rmdir -p a/b/c; ls a 2>&1 | wc -l
rmdir ::: nonempty ::: rmdir d 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
rmdir ::: ignore-fail ::: rmdir --ignore-fail-on-non-empty d; echo rc=$?
rmdir ::: v ::: mkdir x; rmdir -v x
ln ::: s ::: ln -s t.txt l; readlink l
ln ::: hard ::: ln t.txt h; [ "$(stat -c %i t.txt)" = "$(stat -c %i h)" ] && echo same
ln ::: sf ::: ln -s t.txt l; ln -sf abc.txt l; readlink l
ln ::: sfn ::: mkdir dd; ln -s dd l; ln -sfn ee l; readlink l; ls dd
ln ::: sn-no-deref ::: mkdir dd; ln -s dd l; ln -sn ee l 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
ln ::: T ::: mkdir dd; ln -s dd l; ln -sfT ee l; readlink l
ln ::: s-into-dir ::: mkdir dd; ln -s ../t.txt dd/; ls dd; readlink dd/t.txt
ln ::: t ::: mkdir dd; ln -s -t dd /etc/passwd; ls dd
ln ::: r-relative ::: mkdir -p dd/sub; ln -sr t.txt dd/sub/l; readlink dd/sub/l
ln ::: v ::: ln -sv t.txt l
ln ::: existing-error ::: ln -s t.txt abc.txt 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
ln ::: f-hard ::: ln -f t.txt abc.txt; cat abc.txt | head -1
ln ::: dangling ::: ln -s nowhere dl; readlink dl; ls -l dl | cut -c1
ln ::: L-follow ::: ln -sL t.txt l 2>/dev/null; readlink l
ln ::: b-backup ::: ln -sb t.txt abc.txt 2>&1; ls abc.txt*
ln ::: multi-source ::: mkdir dd; ln -s /etc/passwd /etc/group dd; ls dd
ln ::: P-physical ::: ln -s t.txt l1; ln -P l1 l2 2>/dev/null; [ -L l2 ] && echo symlink || echo notlink
readlink ::: basic ::: readlink d/lnk
readlink ::: nonlink ::: readlink d/a.txt; echo rc=$?
readlink ::: f ::: readlink -f d/lnk | sed "s|$PWD|.|"
readlink ::: f-missing-last ::: readlink -f d/newfile | sed "s|$PWD|.|"
readlink ::: f-missing-mid ::: readlink -f d/nope/newfile | sed "s|$PWD|.|"; echo rc=$?
readlink ::: e ::: readlink -e d/lnk | sed "s|$PWD|.|"; readlink -e d/dangling; echo rc=$?
readlink ::: m ::: readlink -m d/nope/x | sed "s|$PWD|.|"
readlink ::: n ::: readlink -n d/lnk | od -An -c
readlink ::: f-dotdot ::: readlink -f d/sub/../a.txt | sed "s|$PWD|.|"
readlink ::: f-dir ::: readlink -f d/sub | sed "s|$PWD|.|"
readlink ::: f-slash ::: readlink -f d/lnk/ | sed "s|$PWD|.|"
readlink ::: f-multi ::: readlink -f d/lnk d/a.txt | sed "s|$PWD|.|"
readlink ::: f-chain ::: ln -s d/lnk c1; ln -s c1 c2; readlink -f c2 | sed "s|$PWD|.|"
readlink ::: f-loop ::: ln -s l1 l2; ln -s l2 l1; readlink -f l1; echo rc=$?
readlink ::: canonicalize-long ::: readlink --canonicalize d/lnk | sed "s|$PWD|.|"
readlink ::: z ::: readlink -z d/lnk | od -An -c
readlink ::: f-root ::: readlink -f / ; readlink -f //; readlink -f /usr/../bin
realpath ::: basic ::: realpath d/lnk | sed "s|$PWD|.|"
realpath ::: multiple ::: realpath d/sub d/a.txt | sed "s|$PWD|.|"
realpath ::: e ::: realpath -e d/nope 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
realpath ::: m ::: realpath -m d/nope/x | sed "s|$PWD|.|"
realpath ::: s ::: realpath -s d/lnk | sed "s|$PWD|.|"
realpath ::: s-dotdot ::: realpath -s d/sub/../a.txt | sed "s|$PWD|.|"
realpath ::: L ::: realpath -L d/lnk | sed "s|$PWD|.|"
realpath ::: P ::: realpath -P d/lnk | sed "s|$PWD|.|"
realpath ::: relative-to ::: realpath --relative-to=d d/sub/c.h
realpath ::: relative-to-up ::: realpath --relative-to=d/sub d/a.txt
realpath ::: relative-to-same ::: realpath --relative-to=d d
realpath ::: relative-base ::: realpath --relative-base=d d/sub/c.h; realpath --relative-base=d /etc/passwd
realpath ::: quiet ::: realpath -q -e nope; echo rc=$?
realpath ::: z ::: realpath -z d/a.txt | od -An -c | tail -2
realpath ::: nonexistent-default ::: realpath d/nope | sed "s|$PWD|.|"; echo rc=$?
realpath ::: nonexistent-mid ::: realpath d/nope/x 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
realpath ::: dot ::: realpath . | sed "s|$PWD|.|"
realpath ::: empty ::: realpath '' 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
realpath ::: noarg ::: realpath 2>&1 | sed 's/^[^:]*: //' | head -1; echo rc=$?
realpath ::: canonicalize-existing-long ::: realpath --canonicalize-existing d/a.txt | sed "s|$PWD|.|"
realpath ::: canonicalize-missing-long ::: realpath --canonicalize-missing d/n/x | sed "s|$PWD|.|"
install ::: basic ::: install t.txt x; cat x | head -1; stat -c %a x
install ::: c-m ::: install -c -m 644 t.txt x; stat -c %a x
install ::: m-symbolic ::: install -m u=rwx,go=rx t.txt x; stat -c %a x
install ::: D ::: install -D t.txt a/b/c/x; ls a/b/c
install ::: D-m ::: install -D -m 755 t.txt a/b/x; stat -c %a a/b/x
install ::: d ::: install -d a/b/c; find a | sort
install ::: d-m ::: install -d -m 700 a/b; stat -c '%a' a/b
install ::: d-multi ::: install -d x y z; ls -d x y z
install ::: t ::: mkdir tgt; install -t tgt t.txt abc.txt; ls tgt
install ::: target-dir-long ::: mkdir tgt; install --target-directory=tgt t.txt; ls tgt
install ::: T ::: mkdir tgt; install -T t.txt tgt/f; ls tgt
install ::: multi-to-dir ::: mkdir tgt; install t.txt abc.txt tgt; ls tgt
install ::: overwrite ::: cp abc.txt x; install t.txt x; head -1 x
install ::: overwrite-readonly ::: cp abc.txt x; chmod 400 x; install t.txt x; head -1 x
install ::: p-preserve-time ::: install -p d/b.c x; stat -c %Y x
install ::: s-strip ::: cp /usr/bin/true tr; install -s tr x; echo rc=$?
install ::: strip-program ::: cp /usr/bin/true tr; install -s --strip-program=/bin/true tr x; echo rc=$?
install ::: b-backup ::: cp abc.txt x; install -b t.txt x; ls x*
install ::: backup-numbered ::: cp abc.txt x; install --backup=numbered t.txt x; install --backup=numbered t.txt x; ls x*
install ::: o-g ::: install -o 0 -g 0 t.txt x; stat -c '%u %g' x
install ::: owner-long ::: install --owner=root --group=root t.txt x; stat -c '%U %G' x
install ::: C-compare ::: install -C t.txt x; touch -d 2000-01-01 x; install -C t.txt x; stat -c %Y x | awk '{print ($1 > 1000000000)}'
install ::: v ::: install -v t.txt x
install ::: missing-src ::: install nofile x 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
install ::: dest-dir-missing ::: install t.txt nodir/x 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
install ::: symlink-src ::: install d/lnk x; [ -L x ] && echo link || echo file
install ::: directory-src ::: install d x 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
install ::: umask-effect ::: umask 077; install t.txt x; stat -c %a x
install ::: mode-with-umask ::: umask 077; install -m 644 t.txt x; stat -c %a x
install ::: mode-4755 ::: install -m 4755 t.txt x; stat -c %a x
install ::: hardlink-dest ::: ln t.txt h; install abc.txt h; head -1 t.txt
install ::: libtool-style ::: install -c -m 644 t.txt x
install ::: D-with-t ::: install -D -t a/b t.txt; ls a/b
install ::: dir-overwrite-mode ::: mkdir x; install -d -m 755 x; stat -c %a x
install ::: P-preserve-context-ignore ::: install -D t.txt a/x; echo rc=$?
install ::: unprivileged-flag ::: install -U t.txt x 2>/dev/null; echo rc=$?
stat ::: c-name ::: stat -c %n d/a.txt
stat ::: c-multi ::: stat -c '%n %s %a %F' d/a.txt d/sub d/lnk
stat ::: c-A-u-U ::: stat -c '%A %u %g %U %G' d/b.c
stat ::: c-times ::: stat -c '%Y %y' d/a.txt
stat ::: c-X-W-Z ::: stat -c '%X %Z' d/a.txt | awk '{print ($1>0), ($2>0)}'
stat ::: c-w ::: stat -c '%W' d/a.txt | awk '{print ($1>=0)}'
stat ::: c-i-h ::: stat -c '%h' d/a.txt
stat ::: c-N ::: stat -c %N d/lnk
stat ::: c-N-plain ::: stat -c %N d/a.txt
stat ::: c-d-D ::: stat -c '%d %D' d/a.txt | awk '{print ($1>0), ($2!="")}'
stat ::: c-b-B-o ::: stat -c '%B %o' d/a.txt
stat ::: c-t-T ::: stat -c '%t %T' /dev/null
stat ::: c-f ::: stat -c %f d/a.txt
stat ::: c-percent ::: stat -c '%% %n' d/a.txt
stat ::: L ::: stat -L -c '%F' d/lnk
stat ::: dangling ::: stat -c %F d/dangling; echo rc=$?
stat ::: dangling-L ::: stat -L -c %F d/dangling 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
stat ::: f-fs ::: stat -f -c '%T %s' d | awk '{print ($2>0)}'
stat ::: f-filesystem-type ::: stat -f -c %T / | grep -c .
stat ::: format-long ::: stat --format='%s' d/a.txt
stat ::: printf ::: stat --printf='%s\n%n\n' d/a.txt
stat ::: terse ::: stat -t d/a.txt | awk '{print NF}'
stat ::: default ::: stat d/a.txt | sed -n '1,2p;4p' | sed "s|$PWD|.|" | awk '{print $1,$2,$3,$4,$5,$6}'
stat ::: missing ::: stat nofile 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
stat ::: dereference-long ::: stat --dereference -c %F d/lnk
stat ::: file-system-long ::: stat --file-system -c %T / | grep -c .
stat ::: cached ::: stat --cached=never -c %s d/a.txt 2>&1 | head -1
stat ::: c-s-dev ::: stat -c %s /dev/null
touch ::: create ::: touch n; stat -c %s n
touch ::: no-create ::: touch -c nofile; ls nofile 2>&1 | wc -l
touch ::: d ::: touch -d '2020-05-05 10:00:00' n; stat -c %Y n
touch ::: d-at ::: touch -d @1000000000 n; stat -c %Y n
touch ::: d-relative ::: touch -d '1 day ago' n; stat -c %Y n | awk '{print ($1>1000000000)}'
touch ::: d-yesterday ::: touch -d yesterday n; stat -c %Y n | awk '{print ($1>1000000000)}'
touch ::: d-iso-tz ::: touch -d '2020-05-05T10:00:00Z' n; stat -c %Y n
touch ::: d-date-only ::: touch -d 2020-05-05 n; stat -c %Y n
touch ::: date-long ::: touch --date='2020-05-05 10:00' n; stat -c %Y n
touch ::: t ::: touch -t 202005051000 n; stat -c %Y n
touch ::: t-seconds ::: touch -t 202005051000.30 n; stat -c %Y n
touch ::: t-short-year ::: touch -t 2005051000 n; stat -c %Y n
touch ::: r ::: touch -r d/sub/deep/d.txt n; stat -c %Y n
touch ::: reference-long ::: touch --reference=d/sub/deep/d.txt n; stat -c %Y n
touch ::: a ::: touch -a -d '2020-01-01' n; stat -c '%X %Y' n | awk '{print ($1==1577836800), ($2>1577836800)}'
touch ::: m ::: touch -m -d '2020-01-01' n; stat -c '%Y' n
touch ::: am ::: touch -a -m -d '2020-01-01' n; stat -c '%X %Y' n
touch ::: h ::: touch -h -d '2020-01-01' d/lnk; stat -c %Y d/a.txt; stat -c %Y d/lnk
touch ::: no-dereference-long ::: touch --no-dereference -d '2020-01-01' d/lnk; stat -c %Y d/a.txt
touch ::: multi ::: touch a b c; ls a b c
touch ::: dash-file ::: touch -- -f; ls -- -f
touch ::: time-flag ::: touch --time=mtime -d '2020-01-01' n; stat -c %Y n
touch ::: existing-preserves-content ::: touch t.txt; head -1 t.txt
touch ::: stdout ::: touch - 2>&1 | head -1 | sed 's/^[^:]*: //'
touch ::: nonexistent-dir ::: touch nodir/x 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
touch ::: posix-old-style ::: touch 0101000020 n 2>/dev/null; ls | grep -c '^0101'
touch ::: fractional ::: touch -d '2020-01-01 00:00:00.5' n; stat -c %y n | cut -c1-23
touch ::: tz-env ::: TZ=Asia/Tokyo touch -d '2020-01-01 00:00' n; stat -c %Y n
chmod ::: octal ::: cp t.txt x; chmod 640 x; stat -c %a x
chmod ::: symbolic ::: cp t.txt x; chmod u+x,g-r,o=r x; stat -c %a x
chmod ::: plus-x ::: cp t.txt x; chmod +x x; stat -c %a x
chmod ::: a-w ::: cp t.txt x; chmod a-w x; stat -c %a x
chmod ::: u-equals-g ::: cp t.txt x; chmod 750 x; chmod g=u x; stat -c %a x
chmod ::: X ::: mkdir dd; : > dd/f; chmod -R u=rwX,go=rX dd; stat -c '%a' dd dd/f
chmod ::: R ::: cp -r d dd; chmod -R 700 dd; stat -c %a dd dd/sub dd/a.txt
chmod ::: s ::: cp t.txt x; chmod u+s x; stat -c %a x
chmod ::: t-sticky ::: mkdir dd; chmod +t dd; stat -c %a dd
chmod ::: g-s ::: mkdir dd; chmod g+s dd; stat -c %a dd
chmod ::: comma-multi ::: cp t.txt x; chmod u=rw,g=r,o= x; stat -c %a x
chmod ::: no-op ::: cp t.txt x; chmod 0644 x; chmod =  x 2>&1; stat -c %a x
chmod ::: minus-arg ::: cp t.txt x; chmod -- -x x 2>&1 | sed 's/^[^:]*: //' | head -1; echo rc=$?
chmod ::: minus-w-mode ::: cp t.txt x; chmod -w x; stat -c %a x
chmod ::: ugo-mix ::: cp t.txt x; chmod ug=rwx,o-rwx x; stat -c %a x
chmod ::: reference ::: cp t.txt x; cp t.txt y; chmod 700 y; chmod --reference=y x; stat -c %a x
chmod ::: v ::: cp t.txt x; chmod -v 600 x
chmod ::: c ::: cp t.txt x; chmod -c 600 x; chmod -c 600 x
chmod ::: f ::: chmod -f 600 nofile; echo rc=$?
chmod ::: invalid-mode ::: cp t.txt x; chmod 999 x 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
chmod ::: symlink-deref ::: cp t.txt x; ln -s x l; chmod 700 l; stat -c %a x
chmod ::: symlink-H ::: mkdir dd; ln -s dd l; : > dd/f; chmod -RH 700 l; stat -c %a dd/f
chmod ::: preserve-root ::: chmod -R 755 / 2>&1 | head -0; echo skip
chown ::: basic ::: cp t.txt x; chown 0:0 x; stat -c '%u %g' x
chown ::: names ::: cp t.txt x; chown root:root x; stat -c '%U %G' x
chown ::: user-only ::: cp t.txt x; chown root x; stat -c '%u' x
chown ::: group-only ::: cp t.txt x; chown :0 x; stat -c '%g' x
chown ::: dot-sep ::: cp t.txt x; chown 0.0 x 2>&1; stat -c '%u %g' x
chown ::: R ::: cp -r d dd; chown -R 0:0 dd; stat -c '%u' dd/sub/c.h
chown ::: h ::: cp t.txt x; ln -s x l; chown -h 0:0 l; stat -c '%u' l
chown ::: from ::: cp t.txt x; chown --from=0:0 1:1 x; stat -c '%u %g' x
chown ::: reference ::: cp t.txt x; chown --reference=d x; stat -c %u x
chown ::: v ::: cp t.txt x; chown -v 0 x
chown ::: nonexistent-user ::: cp t.txt x; chown nouserxx x 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
chgrp ::: basic ::: cp t.txt x; chgrp 0 x; stat -c %g x
chgrp ::: name ::: cp t.txt x; chgrp root x; stat -c %G x
chgrp ::: R ::: cp -r d dd; chgrp -R 0 dd; stat -c %g dd/sub/c.h
chgrp ::: reference ::: cp t.txt x; chgrp --reference=d x; stat -c %g x
chgrp ::: v ::: cp t.txt x; chgrp -v 0 x
mktemp ::: basic ::: f=$(mktemp); [ -f "$f" ] && echo file; rm -f "$f"
mktemp ::: d ::: f=$(mktemp -d); [ -d "$f" ] && echo dir; stat -c %a "$f"; rm -rf "$f"
mktemp ::: template ::: f=$(mktemp ./tmp.XXXXXX); echo ${#f}; rm -f "$f"
mktemp ::: template-d ::: f=$(mktemp -d ./tmpd.XXXXXX); echo ${#f}; rm -rf "$f"
mktemp ::: template-short-X ::: mktemp ./tmp.XX 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
mktemp ::: p-dir ::: mkdir dd; f=$(mktemp -p dd); case $f in dd/*) echo ok;; esac
mktemp ::: tmpdir-opt ::: mkdir dd; f=$(mktemp --tmpdir=dd); case $f in dd/*) echo ok;; esac
mktemp ::: tmpdir-env ::: mkdir dd; f=$(TMPDIR=$PWD/dd mktemp); case $f in $PWD/dd/*) echo ok;; esac
mktemp ::: t-flag ::: f=$(mktemp -t foo.XXXXXX); case $f in */foo.*) echo ok;; esac; rm -f "$f"
mktemp ::: u ::: f=$(mktemp -u); [ -e "$f" ] || echo nofile
mktemp ::: suffix ::: f=$(mktemp ./tmp.XXXXXX.txt --suffix= 2>/dev/null) || f=$(mktemp --suffix=.txt ./tmp.XXXXXX); case $f in *.txt) echo ok;; esac
mktemp ::: q ::: mktemp -q nodir/tmp.XXXXXX; echo rc=$?
mktemp ::: perm ::: f=$(mktemp); stat -c %a "$f"; rm -f "$f"
mktemp ::: unique ::: a=$(mktemp); b=$(mktemp); [ "$a" != "$b" ] && echo different; rm -f "$a" "$b"
mktemp ::: dry-run-named ::: mktemp -u ./abcXXXXXX | awk '{print length($0)}'
mktemp ::: template-in-dir ::: mkdir dd; f=$(mktemp dd/f.XXXXXX); [ -f "$f" ] && echo ok
mktemp ::: template-with-slash-p ::: mkdir dd; mktemp -p dd dd/x.XXXXXX 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
mktemp ::: version-probe ::: mktemp --version >/dev/null 2>&1; echo rc=$?
dd ::: basic ::: dd if=t.txt of=x 2>/dev/null; cat x | head -1
dd ::: bs-count ::: dd if=/dev/zero bs=4k count=2 2>/dev/null | wc -c
dd ::: bs-suffix-M ::: dd if=/dev/zero bs=1M count=1 2>/dev/null | wc -c
dd ::: bs-suffix-kB ::: dd if=/dev/zero bs=1kB count=1 2>/dev/null | wc -c
dd ::: bs-suffix-K ::: dd if=/dev/zero bs=1K count=1 2>/dev/null | wc -c
dd ::: bs-multiply ::: dd if=/dev/zero bs=2x4 count=1 2>/dev/null | wc -c
dd ::: ibs-obs ::: dd if=/dev/zero ibs=100 obs=10 count=1 2>/dev/null | wc -c
dd ::: skip ::: dd if=ten.txt bs=4 skip=1 count=1 2>/dev/null
dd ::: seek ::: dd if=abc.txt of=x bs=1 seek=4 2>/dev/null; od -An -c x | head -2
dd ::: skip-bytes ::: dd if=ten.txt bs=1M skip=4 count=4 iflag=skip_bytes,count_bytes 2>/dev/null
dd ::: conv-notrunc ::: cp t.txt x; printf 'ZZ' | dd of=x conv=notrunc 2>/dev/null; head -1 x
dd ::: conv-sync ::: printf 'abc' | dd bs=8 conv=sync 2>/dev/null | od -An -c
dd ::: conv-ucase ::: echo abc | dd conv=ucase 2>/dev/null
dd ::: conv-lcase ::: echo ABC | dd conv=lcase 2>/dev/null
dd ::: conv-swab ::: printf 'abcd' | dd conv=swab 2>/dev/null
dd ::: conv-excl ::: cp t.txt x; dd if=abc.txt of=x conv=excl 2>&1 | head -1 | sed 's/^[^:]*: //'; echo rc=$?
dd ::: conv-fsync ::: dd if=t.txt of=x conv=fsync 2>/dev/null; echo rc=$?
dd ::: status-none ::: dd if=t.txt of=x status=none 2>&1 | wc -c
dd ::: status-noxfer ::: dd if=t.txt of=x status=noxfer 2>&1 | wc -l
dd ::: status-progress ::: dd if=t.txt of=x status=progress 2>/dev/null; echo rc=$?
dd ::: stats-format ::: dd if=t.txt of=x 2>&1 | head -2
dd ::: stats-format-count ::: dd if=/dev/zero of=x bs=1k count=3 2>&1 | head -3
dd ::: count-bytes ::: dd if=ten.txt bs=1 count=5 2>/dev/null
dd ::: iflag-fullblock ::: printf 'abcdef' | dd bs=4 iflag=fullblock count=1 2>/dev/null
dd ::: oflag-append ::: cp t.txt x; printf 'ZZ\n' | dd of=x oflag=append conv=notrunc 2>/dev/null; tail -1 x
dd ::: oflag-direct-rc ::: dd if=t.txt of=x oflag=direct 2>/dev/null; echo rc=$?
dd ::: oflag-dsync ::: dd if=t.txt of=x oflag=dsync 2>/dev/null; echo rc=$?
dd ::: iflag-nocache ::: dd if=t.txt iflag=nocache of=/dev/null 2>/dev/null; echo rc=$?
dd ::: stdin-stdout ::: echo hi | dd 2>/dev/null
dd ::: missing-if ::: dd if=nofile 2>&1 | head -1 | sed 's/^[^:]*: //'; echo rc=$?
dd ::: seek-sparse ::: dd if=/dev/zero of=sp bs=1 count=0 seek=1M 2>/dev/null; stat -c %s sp
dd ::: of-trunc ::: cp t.txt x; dd if=abc.txt of=x 2>/dev/null; cat x
dd ::: bs-0-error ::: dd bs=0 2>&1 </dev/null | head -1 | sed 's/^[^:]*: //'; echo rc=$?
dd ::: help-rc ::: dd --help >/dev/null 2>&1; echo rc=$?
dd ::: version-rc ::: dd --version >/dev/null 2>&1; echo rc=$?
dd ::: signal-usr1 ::: dd if=/dev/zero of=/dev/null bs=1M count=100 2>&1 | tail -1 | sed 's/,.*//'
truncate ::: s ::: truncate -s 10 x; stat -c %s x
truncate ::: s-suffix ::: truncate -s 1M x; stat -c %s x
truncate ::: s-plus ::: cp t.txt x; truncate -s +10 x; stat -c %s x t.txt | tr '\n' ' '
truncate ::: s-minus ::: cp t.txt x; truncate -s -5 x; stat -c %s x
truncate ::: s-shrink ::: cp t.txt x; truncate -s 3 x; cat x
truncate ::: c ::: truncate -c -s 10 nofile; ls nofile 2>&1 | wc -l
truncate ::: r ::: truncate -r t.txt x; stat -c %s x
truncate ::: s-less ::: cp t.txt x; truncate -s '<10' x; stat -c %s x
truncate ::: s-ceil ::: cp t.txt x; truncate -s '%16' x; stat -c %s x
truncate ::: io-blocks ::: truncate -o -s 2 x 2>&1 | head -1 | sed 's/^[^:]*: //'; echo rc=$?
truncate ::: no-size ::: truncate x 2>&1 | sed 's/^[^:]*: //' | head -1; echo rc=$?
truncate ::: size-long ::: truncate --size=5 x; stat -c %s x
truncate ::: zero ::: cp t.txt x; truncate -s 0 x; stat -c %s x
sync ::: basic ::: sync; echo rc=$?
sync ::: file ::: sync t.txt; echo rc=$?
sync ::: data ::: sync -d t.txt; echo rc=$?
sync ::: fs ::: sync -f t.txt; echo rc=$?
du ::: s ::: du -s d | awk '{print ($1>0)}'
du ::: sb ::: du -sb d | awk '{print $1>0}'
du ::: a ::: du -a d | sort -k2
du ::: ab ::: du -ab d | sort -k2
du ::: sh ::: du -sh d | awk '{print ($1!="")}'
du ::: h ::: du -h d/a.txt
du ::: k ::: du -k d/a.txt
du ::: m ::: du -m d/a.txt
du ::: B ::: du -B 512 d/a.txt
du ::: c ::: du -c d/a.txt d/b.c | tail -1 | awk '{print $2}'
du ::: d-depth ::: du -d1 d | sort -k2 | awk '{print $2}'
du ::: max-depth ::: du --max-depth=0 d | awk '{print $2}'
du ::: x ::: du -sx d | awk '{print $2}'
du ::: L ::: du -aL d/lnk | awk '{print $2}'
du ::: S ::: du -S d | awk '{print $2}' | sort
du ::: apparent-size ::: du --apparent-size -s d/a.txt | awk '{print $1}'
du ::: apparent-size-b ::: du --apparent-size -B1 d/a.txt | awk '{print $1}'
du ::: si ::: du --si -s d | awk '{print ($1!="")}'
du ::: exclude ::: du -a --exclude='*.txt' d | awk '{print $2}' | sort
du ::: time ::: du --time -s d/sub/deep | awk '{print $2, $3}'
du ::: time-style ::: du --time --time-style=long-iso -s d/sub/deep | awk '{print $2, $3}'
du ::: 0 ::: du -0 d/a.txt | od -An -c | tail -2
du ::: files0-from ::: printf 'd/a.txt\0d/b.c\0' > l0; du --files0-from=l0 | awk '{print $2}'
du ::: threshold ::: du -t 1 -a d | awk '{print $2}' | sort | head -3
du ::: inodes ::: du --inodes -s d | awk '{print ($1>3)}'
du ::: missing ::: du nofile 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
du ::: multiple-args-hardlink-dedup ::: du -a d/a.txt d/hard | awk '{print $2}'
du ::: s-sparse ::: truncate -s 10M sp; du -s sp | awk '{print $1}'; du --apparent-size -sb sp | awk '{print $1}'
df ::: P ::: df -P / | head -1
df ::: P-fields ::: df -P / | awk 'NR==2{print NF}'
df ::: k ::: df -k / | awk 'NR==1{print $2}'
df ::: h ::: df -h / | awk 'NR==1{print $2}'
df ::: T ::: df -T / | awk 'NR==1{print $2}'
df ::: i ::: df -i / | awk 'NR==1{print $2}'
df ::: BM ::: df -BM / | awk 'NR==1{print $2}'
df ::: a ::: df -a >/dev/null; echo rc=$?
df ::: total ::: df --total / | tail -1 | awk '{print $1}'
df ::: output ::: df --output=source,fstype / | head -1 | tr -s ' '
df ::: output-target ::: df --output=target / | tail -1
df ::: path ::: df -P d | awk 'NR==2{print $NF}'
df ::: file-arg ::: df -P t.txt | awk 'NR==2{print $NF}'
df ::: local ::: df -l / >/dev/null; echo rc=$?
df ::: x ::: df -x tmpfs / > /dev/null; echo rc=$?
df ::: missing ::: df nofile 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
df ::: sync ::: df --sync / >/dev/null; echo rc=$?
df ::: portability-long ::: df --portability / | head -1
df ::: block-size-long ::: df --block-size=1K / | awk 'NR==1{print $2}'
df ::: no-args-rc ::: df >/dev/null; echo rc=$?
chroot ::: help ::: chroot --help >/dev/null 2>&1; echo rc=$?
chroot ::: missing-arg ::: chroot 2>&1 | head -1 | sed 's/^[^:]*: //'; echo rc=$?
chroot ::: nonroot-fail ::: chroot / true 2>&1 | sed 's/^[^:]*: //'; echo rc=$?

# Phase 3 open items: names in diagnostics (shell escape, quoting by the locale), with 2>&1
cat ::: quote-space ::: cat 'a b' 2>&1
cat ::: quote-bytes ::: cat "$(printf 'caf\303\251')" 2>&1
cat ::: quote-invalid ::: cat "$(printf 'a\351b')" 2>&1
cat ::: quote-squote ::: cat "a'b" 2>&1
cat ::: quote-newline ::: cat "$(printf 'a\nb')" 2>&1
rm ::: quote-plain ::: rm nofile_q 2>&1
rm ::: quote-squote ::: rm "a'b" 2>&1
rm ::: quote-newline ::: rm "$(printf 'a\nb')x" 2>&1
rm ::: quote-bytes ::: rm "$(printf 'caf\303\251')" 2>&1
ls ::: quote-plain ::: ls nofile_q 2>&1
ls ::: quote-bytes ::: ls "$(printf 'caf\303\251')" 2>&1
ls ::: quote-invalid ::: ls "$(printf 'a\351b')" 2>&1
ls ::: quote-c1 ::: touch "$(printf 'a\302\205b')"; ls | od -An -c | tr -s ' '
cp ::: quote-space ::: cp 'a b' x 2>&1
mkdir ::: quote-plain ::: mkdir nofile/x 2>&1
mkdir ::: quote-bytes ::: mkdir "nofile/$(printf 'caf\303\251')" 2>&1
mkdir ::: quote-squote ::: mkdir "nofile/a'b" 2>&1
mktemp ::: quote-bytes ::: mktemp "nofile/$(printf 'caf\303\251')XXXX" 2>&1
