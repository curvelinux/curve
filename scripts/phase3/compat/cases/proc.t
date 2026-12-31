# SPDX-License-Identifier: 0BSD
ps ::: basic-rc ::: ps >/dev/null; echo rc=$?
ps ::: ef-header ::: ps -ef | head -1 | tr -s ' '
ps ::: ef-self ::: ps -ef | awk '$2==1{print $1, $8}' | head -2
ps ::: aux-header ::: ps aux | head -1 | tr -s ' '
ps ::: aux-self ::: ps aux | awk '$2==1{print $1, $11}' | head -2
ps ::: o-pid-comm ::: ps -o pid,comm -p 1 | tr -s ' '
ps ::: o-headers-empty ::: ps -o pid= -o comm= -p 1 | tr -s ' '
ps ::: o-user-fields ::: ps -o user,ruser,uid,gid,pid,ppid,pgid,sid,tty,stat,nice,pri,vsz,rss,time,etime,args -p 1 | head -1 | tr -s ' '
ps ::: o-pcpu-pmem ::: ps -o pcpu,pmem,%cpu,%mem -p 1 | head -1 | tr -s ' '
ps ::: o-label ::: ps -o 'pid=PID,comm=CMD' -p 1 | tr -s ' '
ps ::: o-comm-width ::: ps -o comm:20 -p 1 2>&1 | head -2
ps ::: o-multiple-flags ::: ps -o pid -o ppid -p 1 | tr -s ' '
ps ::: p ::: ps -p 1 -o pid= | tr -d ' '
ps ::: p-multi ::: sleep 30 & p=$!; ps -p 1,$p -o pid= | tr -d ' ' | wc -l; kill $p
ps ::: p-nonexist-rc ::: ps -p 999999 >/dev/null; echo rc=$?
ps ::: q ::: ps -q 1 -o pid= | tr -d ' '
ps ::: e ::: ps -e -o pid= | awk '$1==1' | tr -d ' '
ps ::: A ::: ps -A -o pid= | awk '$1==1' | tr -d ' '
ps ::: a-x ::: ps ax -o pid= | awk '$1==1' | tr -d ' '
ps ::: u-user ::: ps -u 0 -o pid= | awk '$1==1' | tr -d ' '
ps ::: U-realuser ::: ps -U root -o pid= | awk '$1==1' | tr -d ' '
ps ::: C-command ::: sleep 30 & p=$!; ps -C sleep -o pid= | tr -d ' ' | grep -c "^$p$"; kill $p
ps ::: t-tty ::: ps -t pts/0 -o pid= 2>&1 | wc -l
ps ::: s-session ::: ps -s 1 -o pid= | tr -d ' ' | head -2
ps ::: g-group ::: ps -G 0 -o pid= | awk '$1==1' | tr -d ' '
ps ::: f-forest ::: ps -ef --forest | head -1 | tr -s ' '
ps ::: forest-o ::: ps -e -o pid,args --forest | head -2 | tr -s ' '
ps ::: l-long ::: ps -l | head -1 | tr -s ' '
ps ::: j-jobs ::: ps -j | head -1 | tr -s ' '
ps ::: lf-header ::: ps -lf | head -1 | tr -s ' '
ps ::: w-wide ::: ps -efw | head -1 | tr -s ' '
ps ::: ww ::: ps -ef ww | head -1 | tr -s ' '
ps ::: H-threads ::: ps -eH -o pid= | wc -l | awk '{print ($1>0)}'
ps ::: L-lwp ::: ps -eL -o pid,lwp | head -1 | tr -s ' '
ps ::: m-threads ::: ps -m -o pid | head -1 | tr -s ' '
ps ::: sort ::: ps -e --sort=-pid -o pid= | head -1 | awk '{print ($1>1)}'
ps ::: sort-key-pcpu ::: ps -e --sort=-pcpu -o pid= >/dev/null; echo rc=$?
ps ::: no-headers ::: ps -e --no-headers -o pid | head -1 | tr -d ' '
ps ::: no-header-short ::: ps -e --no-header -o pid | head -1 | tr -d ' '
ps ::: h ::: ps h -o pid -p 1 | tr -d ' '
ps ::: n-numeric ::: ps n -o user -p 1 | tail -1 | tr -d ' '
ps ::: c-comm-only ::: ps -c -o comm -p 1 | tail -1 | tr -d ' ' | awk '{print ($1!="")}'
ps ::: ppid-self ::: ps -o ppid= -p $$ | tr -d ' ' | awk -v p=$PPID '{print ($1==p)}'
ps ::: pid-self-comm ::: ps -o comm= -p $$
ps ::: args-self ::: sh -c 'ps -o args= -p $$' | tr -s ' '
ps ::: cmd-long ::: sleep 31 & p=$!; ps -o args= -p $p; kill $p
ps ::: stat-field ::: sleep 30 & p=$!; sleep 0.2; ps -o stat= -p $p | tr -d ' '; kill $p
ps ::: etime-format ::: sleep 30 & p=$!; sleep 0.2; ps -o etime= -p $p | tr -d ' ' | grep -c '^00:0[0-9]$'; kill $p
ps ::: time-format ::: ps -o time= -p 1 | tr -d ' ' | grep -c '^[0-9][0-9]:[0-9][0-9]:[0-9][0-9]$'
ps ::: lstart ::: ps -o lstart= -p 1 | awk '{print NF}'
ps ::: start-bsd ::: ps -o start= -p 1 | tr -d ' ' | awk '{print ($1!="")}'
ps ::: tty-none ::: ps -o tty= -p 1 | tr -d ' '
ps ::: wchan ::: ps -o wchan= -p 1 2>&1 | head -1 | awk '{print ($1!="")}'
ps ::: nlwp ::: ps -o nlwp= -p 1 | tr -d ' '
ps ::: rss-vsz-numbers ::: ps -o rss=,vsz= -p 1 | awk '{print ($1>0), ($2>0)}'
ps ::: cmd-bracket-kthread ::: sleep 1 | ps -o args= -p $$ >/dev/null; echo rc=$?
ps ::: thread-kernel-names ::: ps -e -o comm= | sort -u | head -3 | awk '{print ($1!="")}'
ps ::: version ::: ps --version 2>&1 | head -1 | cut -c1-4
ps ::: help ::: ps --help 2>&1 >/dev/null | head -1; echo rc=$?
ps ::: invalid-option ::: ps --nosuchopt 2>&1 | head -1 | sed 's/^[^:]*: //' | cut -c1-20; echo rc=$?
ps ::: field-width-pid-pad ::: ps -o pid,comm -p 1 | head -2 | awk '{print length($1)}'
ps ::: output-format-bsd-auxww ::: ps auxww | head -1 | tr -s ' '
ps ::: output-format-bsd-axo ::: ps axo pid,comm | head -1 | tr -s ' '
ps ::: output-format-bsd-o-stat ::: ps -eo pid,stat | head -1 | tr -s ' '
ps ::: output-format-fields-comma-space ::: ps -o 'pid, comm' -p 1 | tr -s ' '
ps ::: ps-in-pipe-wait ::: sleep 2 & sleep 2 & ps -o pid= --ppid $$ | wc -l; kill $(jobs -p) 2>/dev/null
ps ::: ppid-filter ::: sleep 30 & p=$!; ps --ppid $$ -o pid= | tr -d ' ' | grep -c "^$p$"; kill $p
ps ::: pid-filter-long ::: ps --pid 1 -o pid= | tr -d ' '
ps ::: user-filter-long ::: ps --user root -o pid= | awk '$1==1' | tr -d ' '
ps ::: cols ::: ps --cols 50 -o pid,args -p 1 | head -1 | tr -s ' '
ps ::: columns ::: COLUMNS=40 ps -o pid,args -p 1 | head -1 | tr -s ' '
ps ::: width-env-nolimit ::: sleep 30 & p=$!; COLUMNS=20 ps -o args= -p $p | tr -s ' '; kill $p
pgrep ::: basic ::: sleep 31 & p=$!; pgrep -x sleep | grep -c "^$p$"; kill $p
pgrep ::: name-regex ::: sleep 32 & p=$!; pgrep sle | grep -c "^$p$"; kill $p
pgrep ::: f-full ::: sleep 33 & p=$!; pgrep -f 'sleep 33' | grep -c "^$p$"; kill $p
pgrep ::: f-full-regex ::: sleep 34 & p=$!; pgrep -f 'sleep 3[0-9]$' | grep -c "^$p$"; kill $p
pgrep ::: l ::: sleep 35 & p=$!; pgrep -l -x sleep | grep -c "^$p sleep$"; kill $p
pgrep ::: a ::: sleep 36 & p=$!; pgrep -a -x sleep | grep -c "^$p sleep 36$"; kill $p
pgrep ::: lf ::: sleep 37 & p=$!; pgrep -lf 'sleep 37' | grep -c "^$p sleep 37$"; kill $p
pgrep ::: c ::: sleep 38 & sleep 38 & pgrep -c -x sleep; kill $(jobs -p)
pgrep ::: d ::: sleep 39 & sleep 39 & pgrep -d, -x sleep | tr ',' '\n' | wc -l; kill $(jobs -p)
pgrep ::: n-newest ::: sleep 40 & sleep 40 & p=$!; sleep 0.1; pgrep -n -x sleep | grep -c "^$p$"; kill $(jobs -p)
pgrep ::: o-oldest ::: sleep 41 & p=$!; sleep 0.2; sleep 41 & sleep 0.1; pgrep -o -x sleep | grep -c "^$p$"; kill $(jobs -p)
pgrep ::: P-parent ::: sleep 42 & p=$!; pgrep -P $$ -x sleep | grep -c "^$p$"; kill $p
pgrep ::: u-user ::: sleep 43 & p=$!; pgrep -u 0 -x sleep | grep -c "^$p$"; kill $p
pgrep ::: u-user-name ::: sleep 43 & p=$!; pgrep -u root -x sleep | grep -c "^$p$"; kill $p
pgrep ::: U-realuser ::: sleep 44 & p=$!; pgrep -U 0 -x sleep | grep -c "^$p$"; kill $p
pgrep ::: g-pgrp ::: sleep 45 & p=$!; pgrep -g $(ps -o pgid= -p $$ | tr -d ' ') -x sleep | grep -c "^$p$"; kill $p
pgrep ::: s-sid ::: sleep 46 & p=$!; pgrep -s $(ps -o sid= -p $$ | tr -d ' ') -x sleep | grep -c "^$p$"; kill $p
pgrep ::: v-invert ::: pgrep -v -x nosuchprocname | grep -c '^1$'
pgrep ::: x-exact ::: sleep 47 & p=$!; pgrep -x slee | wc -l; kill $p
pgrep ::: i-ignore-case ::: sleep 48 & p=$!; pgrep -i -x SLEEP | grep -c "^$p$"; kill $p
pgrep ::: nomatch-rc ::: pgrep -x nosuchprocname; echo rc=$?
pgrep ::: match-rc ::: sleep 49 & p=$!; pgrep -x sleep >/dev/null; echo rc=$?; kill $p
pgrep ::: t-terminal ::: pgrep -t nonexistent -x sleep; echo rc=$?
pgrep ::: F-pidfile ::: sleep 50 & p=$!; echo $p > pf; pgrep -F pf | grep -c "^$p$"; kill $p
pgrep ::: pidfile-long ::: sleep 50 & p=$!; echo $p > pf; pgrep --pidfile pf | grep -c "^$p$"; kill $p
pgrep ::: s-self-exclude ::: pgrep -f 'pgrep' | wc -l
pgrep ::: delimiter-long ::: sleep 51 & sleep 51 & pgrep --delimiter=: -x sleep | grep -c ':'; kill $(jobs -p)
pgrep ::: list-full-long ::: sleep 52 & p=$!; pgrep --list-full -x sleep | grep -c "^$p sleep 52$"; kill $p
pgrep ::: list-name-long ::: sleep 53 & p=$!; pgrep --list-name -x sleep | grep -c "^$p sleep$"; kill $p
pgrep ::: count-long ::: sleep 54 & pgrep --count -x sleep; kill $(jobs -p)
pgrep ::: newest-long ::: sleep 55 & pgrep --newest -x sleep | wc -l; kill $(jobs -p)
pgrep ::: runstates ::: sleep 56 & p=$!; sleep 0.2; pgrep -r S -x sleep | grep -c "^$p$"; kill $p
pgrep ::: env-opt ::: FOOENV=1 sleep 57 & p=$!; pgrep -x sleep --env FOOENV=1 2>&1 | grep -c "^$p$"; kill $p
pgrep ::: ns-opt ::: pgrep --nslist ipc -x nosuchprocname; echo rc=$?
pgrep ::: pattern-with-slash ::: pgrep -f '/usr/bin/x' >/dev/null; echo rc=$?
pgrep ::: truncation-15 ::: bash -c 'exec -a verylongprocessname_abcdef sleep 58' & sleep 0.2; pgrep -x verylongprocessname_abcdef | wc -l; pgrep -f verylongprocessname_abcdef | wc -l; kill $(jobs -p)
pgrep ::: no-pattern-error ::: pgrep 2>&1 | head -1 | sed 's/^[^:]*: //' | cut -c1-20; echo rc=$?
pgrep ::: version ::: pgrep --version 2>&1 | head -1 | cut -c1-6
pgrep ::: pidwait ::: pidwait -x nosuchprocname; echo rc=$?
pkill ::: basic ::: sleep 60 & p=$!; pkill -x sleep; wait $p 2>/dev/null; echo rc=$?
pkill ::: signal-name ::: sleep 61 & p=$!; pkill -KILL -x sleep; wait $p 2>/dev/null; echo rc=$?
pkill ::: signal-number ::: sleep 62 & p=$!; pkill -9 -x sleep; wait $p 2>/dev/null; echo rc=$?
pkill ::: signal-long ::: sleep 63 & p=$!; pkill --signal=INT -x sleep; wait $p 2>/dev/null; echo rc=$?
pkill ::: signal-s ::: sleep 63 & p=$!; pkill -s 0 -x sleep 2>&1 | head -1 | cut -c1-5; kill $p
pkill ::: f ::: sleep 64 & p=$!; pkill -f 'sleep 64'; wait $p 2>/dev/null; echo rc=$?
pkill ::: nomatch-rc ::: pkill -x nosuchprocname; echo rc=$?
pkill ::: P-parent ::: sleep 65 & p=$!; pkill -P $$ -x sleep; wait $p 2>/dev/null; echo rc=$?
pkill ::: u ::: sleep 66 & p=$!; pkill -u 0 -x sleep; wait $p 2>/dev/null; echo rc=$?
pkill ::: n-newest ::: sleep 67 & p1=$!; sleep 0.2; sleep 67 & p2=$!; pkill -n -x sleep; wait $p2 2>/dev/null; echo rc=$?; kill $p1
pkill ::: o-oldest ::: sleep 68 & p1=$!; sleep 0.2; sleep 68 & p2=$!; pkill -o -x sleep; wait $p1 2>/dev/null; echo rc=$?; kill $p2
pkill ::: e-echo ::: sleep 69 & p=$!; pkill -e -x sleep 2>&1 | sed "s/$p/PID/"; wait $p 2>/dev/null
pkill ::: l-echo ::: sleep 69 & p=$!; pkill -l -x sleep 2>&1 | head -1 | sed "s/$p/PID/"; wait $p 2>/dev/null
pkill ::: c-count ::: sleep 70 & p=$!; pkill -c -x sleep; wait $p 2>/dev/null
pkill ::: v-invert-nomatch ::: pkill -0 -v -x sleep 2>&1 >/dev/null; echo rc=$?
pkill ::: signal-0 ::: sleep 71 & p=$!; pkill -0 -x sleep; echo rc=$?; kill $p
pkill ::: self-not-killed ::: sleep 0.1; pkill -f 'pkill' ; echo rc=$?
pkill ::: x-exact ::: sleep 72 & p=$!; pkill -x slee; echo rc=$?; kill $p
pkill ::: i-icase ::: sleep 73 & p=$!; pkill -i -x SLEEP; wait $p 2>/dev/null; echo rc=$?
pkill ::: queue-signal-opt ::: sleep 74 & p=$!; pkill --queue 0 -x sleep 2>&1 | head -1 | cut -c1-5; kill $p
pkill ::: invalid-signal ::: pkill -SIGNOPE x 2>&1 | head -1 | sed 's/^[^:]*: //' | cut -c1-20; echo rc=$?
pkill ::: version ::: pkill --version 2>&1 | head -1 | cut -c1-6
pidof ::: basic ::: sleep 80 & p=$!; pidof sleep | tr ' ' '\n' | grep -c "^$p$"; kill $p
pidof ::: s-single ::: sleep 81 & sleep 81 & pidof -s sleep | wc -w; kill $(jobs -p)
pidof ::: o-omit ::: sleep 82 & p=$!; pidof -o $p sleep; echo rc=$?; kill $p
pidof ::: o-omit-self ::: sleep 83 & p=$!; pidof -o %PPID sleep | wc -w | awk '{print ($1>=1)}'; kill $p
pidof ::: nomatch-rc ::: pidof nosuchprocname; echo rc=$?
pidof ::: multi-names ::: sleep 84 & p=$!; pidof sleep nosuch | tr ' ' '\n' | grep -c "^$p$"; kill $p
pidof ::: x-scripts ::: printf '#!/bin/sh\nsleep 85\n' > scr.sh; chmod +x scr.sh; ./scr.sh & sleep 0.3; pidof -x scr.sh | wc -w; kill $(jobs -p) 2>/dev/null; pkill -x sleep
pidof ::: c-chroot-root ::: sleep 86 & p=$!; pidof -c sleep 2>&1 | wc -w | awk '{print ($1>=0)}'; kill $p
pidof ::: path-name ::: sleep 87 & p=$!; pidof /usr/bin/sleep | tr ' ' '\n' | grep -c "^$p$"; kill $p
pidof ::: path-name-self-nomatch ::: sleep 87 & p=$!; pidof /nonexistent/sleep | wc -w; kill $p
pidof ::: init-pid ::: pidof -s init 2>&1 | head -1; echo rc=$?
pidof ::: output-order-descending ::: sleep 88 & sleep 88 & pidof sleep | tr ' ' '\n' | sort -nr | head -1 | awk '{print ($1>1)}'; kill $(jobs -p)
pidof ::: S-separator ::: sleep 89 & sleep 89 & pidof -S, sleep | grep -c ','; kill $(jobs -p)
pidof ::: q-quiet ::: pidof -q nosuchprocname; echo rc=$?
pidof ::: t-threads ::: sleep 90 & p=$!; pidof -t sleep 2>&1 | wc -w | awk '{print ($1>=1)}'; kill $p
pidof ::: no-args ::: pidof 2>&1; echo rc=$?
pidof ::: version ::: pidof --version 2>&1 | head -1 | cut -c1-5
killall ::: basic ::: sleep 100 & p=$!; killall sleep; wait $p 2>/dev/null; echo rc=$?
killall ::: signal-name ::: sleep 101 & p=$!; killall -KILL sleep; wait $p 2>/dev/null; echo rc=$?
killall ::: signal-s ::: sleep 102 & p=$!; killall -s INT sleep; wait $p 2>/dev/null; echo rc=$?
killall ::: signal-number ::: sleep 103 & p=$!; killall -9 sleep; wait $p 2>/dev/null; echo rc=$?
killall ::: signal-0 ::: sleep 104 & p=$!; killall -0 sleep; echo rc=$?; kill $p
killall ::: nomatch ::: killall nosuchprocname 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
killall ::: q-quiet ::: killall -q nosuchprocname; echo rc=$?
killall ::: v-verbose ::: sleep 105 & p=$!; killall -v sleep 2>&1 | sed "s/$p/PID/" | sed 's/^[^:]*: //'; wait $p 2>/dev/null
killall ::: i-interactive-noinput ::: sleep 106 & p=$!; echo n | killall -i sleep 2>&1 | cut -c1-12; kill $p
killall ::: w-wait ::: sleep 107 & p=$!; killall -w sleep; echo rc=$?; wait $p 2>/dev/null
killall ::: r-regex ::: sleep 108 & p=$!; killall -r '^sle+p$'; wait $p 2>/dev/null; echo rc=$?
killall ::: I-ignorecase ::: sleep 109 & p=$!; killall -I SLEEP; wait $p 2>/dev/null; echo rc=$?
killall ::: e-exact ::: sleep 110 & p=$!; killall -e sleep; wait $p 2>/dev/null; echo rc=$?
killall ::: u-user ::: sleep 111 & p=$!; killall -u root sleep; wait $p 2>/dev/null; echo rc=$?
killall ::: o-older ::: sleep 112 & p=$!; killall -o 1h sleep; echo rc=$?; kill $p
killall ::: y-younger ::: sleep 113 & p=$!; killall -y 1h sleep; wait $p 2>/dev/null; echo rc=$?
killall ::: g-pgid ::: sleep 114 & p=$!; killall -g sleep 2>&1 | head -1 | cut -c1-5; kill $p 2>/dev/null; echo done
killall ::: l-list ::: killall -l | head -2 | tr -s ' ' | cut -c1-20
killall ::: V-version ::: killall -V 2>&1 | head -1 | cut -c1-8
killall ::: multiple-names ::: sleep 115 & p=$!; killall nosuch sleep 2>/dev/null; wait $p 2>/dev/null; echo rc=$?
killall ::: path-name ::: sleep 116 & p=$!; killall /usr/bin/sleep 2>&1 | head -1 | cut -c1-30; wait $p 2>/dev/null; echo rc=$?
killall ::: truncated-name ::: sh -c 'exec -a verylongprocessname_abcdef sleep 117' & sleep 0.2; killall verylongprocessname_abcdef 2>&1 | sed 's/^[^:]*: //'; echo rc=$?; kill $(jobs -p) 2>/dev/null
killall ::: kill-multiple ::: sleep 118 & sleep 118 & killall sleep; wait 2>/dev/null; echo rc=$?
killall ::: no-args ::: killall 2>&1 | head -1 | cut -c1-6; echo rc=$?
killall ::: no-self-kill ::: killall -q killall; echo rc=$?
killall ::: killall5 ::: killall5 -h 2>&1 | head -1 | cut -c1-6
pstree ::: basic ::: pstree >/dev/null; echo rc=$?
pstree ::: p ::: pstree -p 1 | head -1 | sed 's/^\([^(]*\)(1).*/\1(1)/'
pstree ::: p-self ::: pstree -p $$ | head -1 | sed 's/[0-9][0-9]*/N/g'
pstree ::: a ::: sleep 120 & pstree -a $$ | head -3 | sed 's/[0-9][0-9]*/N/g'; kill $!
pstree ::: l-long ::: pstree -l $$ | head -1 | sed 's/[0-9][0-9]*/N/g'
pstree ::: n-sort-pid ::: pstree -n 1 | head -1 | cut -c1-6
pstree ::: u-uid ::: pstree -u 1 | head -1 | cut -c1-6
pstree ::: g-pgid ::: pstree -g $$ | head -1 | sed 's/[0-9][0-9]*/N/g'
pstree ::: s-parents ::: pstree -s $$ | head -1 | cut -c1-6
pstree ::: h-highlight ::: pstree -h $$ | head -1 | sed 's/[0-9][0-9]*/N/g' | cut -c1-5
pstree ::: A-ascii ::: sleep 121 & pstree -A $$ | head -2 | sed 's/[0-9][0-9]*/N/g'; kill $!
pstree ::: U-unicode ::: sleep 122 & pstree -U $$ | head -2 | sed 's/[0-9][0-9]*/N/g'; kill $!
pstree ::: c-nocompact ::: sleep 123 & sleep 123 & pstree -c $$ | sed 's/[0-9][0-9]*/N/g' | head -3; kill $(jobs -p)
pstree ::: compact-default ::: sleep 124 & sleep 124 & pstree $$ | sed 's/[0-9][0-9]*/N/g' | head -3; kill $(jobs -p)
pstree ::: t-threads ::: pstree -t 1 2>&1 | head -1 | cut -c1-6
pstree ::: T-hide-threads ::: pstree -T 1 2>&1 | head -1 | cut -c1-6
pstree ::: Z-security ::: pstree -Z 1 2>&1 | head -1 | cut -c1-6
pstree ::: V-version ::: pstree -V 2>&1 | head -1 | cut -c1-8
pstree ::: nonexistent-pid ::: pstree 999999 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
pstree ::: user-arg ::: pstree root 2>&1 | head -1 | cut -c1-6; echo rc=$?
pstree ::: x11-link ::: pstree.x11 -V 2>&1 | head -1 | cut -c1-8
pstree ::: k-kernel-threads ::: pstree -k 2>&1 | head -1 | cut -c1-6
pstree ::: S-ns ::: pstree -S 1 2>&1 | head -1 | cut -c1-6
fuser ::: file-none ::: fuser t.txt; echo rc=$?
fuser ::: file-open ::: sleep 130 < t.txt & p=$!; sleep 0.2; fuser t.txt 2>/dev/null | tr -d ' ' | grep -c "^$p$"; kill $p
fuser ::: v-verbose ::: sleep 131 < t.txt & p=$!; sleep 0.2; fuser -v t.txt 2>&1 | sed "s/$p/PID/" | tr -s ' ' | head -3; kill $p
fuser ::: m-mount ::: fuser -m / >/dev/null 2>&1; echo rc=$?
fuser ::: k-kill ::: sleep 132 < t.txt & p=$!; sleep 0.2; fuser -k t.txt >/dev/null 2>&1; wait $p 2>/dev/null; echo rc=$?
fuser ::: signal-k ::: sleep 133 < t.txt & p=$!; sleep 0.2; fuser -k -KILL t.txt >/dev/null 2>&1; wait $p 2>/dev/null; echo rc=$?
fuser ::: n-name-space-tcp ::: fuser -n tcp 9 2>&1; echo rc=$?
fuser ::: tcp-spec ::: fuser 9/tcp 2>&1; echo rc=$?
fuser ::: l-list-signals ::: fuser -l | head -1 | cut -c1-10
fuser ::: V-version ::: fuser -V 2>&1 | head -1 | cut -c1-5
fuser ::: nonexistent-file ::: fuser nofile 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
fuser ::: cwd-user-letter ::: sleep 134 & p=$!; sleep 0.2; fuser -v . 2>&1 | grep -c 'c'; kill $p
fuser ::: a-all ::: fuser -a t.txt; echo rc=$?
fuser ::: s-silent ::: sleep 135 < t.txt & p=$!; sleep 0.2; fuser -s t.txt; echo rc=$?; kill $p
fuser ::: u-user ::: sleep 136 < t.txt & p=$!; sleep 0.2; fuser -u t.txt 2>&1 | grep -c root; kill $p
fuser ::: i-interactive ::: sleep 137 < t.txt & p=$!; sleep 0.2; echo n | fuser -ki t.txt 2>&1 | head -1 | cut -c1-5; kill $p
fuser ::: w-write-only ::: fuser -w t.txt; echo rc=$?
peekfd ::: noargs ::: peekfd 2>&1 | head -1 | cut -c1-6; echo rc=$?
prtstat ::: self ::: prtstat $$ 2>&1 | head -1 | sed 's/(.*//'
prtstat ::: V ::: prtstat -V 2>&1 | head -1 | cut -c1-8
pslog ::: self ::: pslog $$ 2>&1 | head -1 | sed 's/[0-9][0-9]*/N/g'
free ::: basic-header ::: free | head -1 | tr -s ' '
free ::: b ::: free -b | awk 'NR==2{print ($2>1000000)}'
free ::: k ::: free -k | awk 'NR==2{print ($2>1000)}'
free ::: m ::: free -m | awk 'NR==2{print ($2>=1)}'
free ::: g ::: free -g | head -1 | tr -s ' '
free ::: h ::: free -h | awk 'NR==2{print ($2 ~ /[0-9][KMGT]i?$/)}'
free ::: human-si ::: free --si -h | awk 'NR==2{print ($2 ~ /[0-9][KMGT]$/)}'
free ::: mebi-long ::: free --mebi | awk 'NR==2{print ($2>1)}'
free ::: kilo-long ::: free --kilo | head -1 | tr -s ' '
free ::: w-wide ::: free -w | head -1 | tr -s ' '
free ::: t-total ::: free -t | tail -1 | awk '{print $1}'
free ::: l-lohi ::: free -l | awk 'NR==3||NR==4{print $1}' | tr '\n' ' '
free ::: s-c ::: free -s 0.1 -c 2 | grep -c '^Mem'
free ::: c-count ::: free -c 2 -s 0.1 | grep -c '^Mem'
free ::: rows ::: free | awk '{print $1}' | tr '\n' ' '
free ::: row-fields ::: free | awk 'NR==2{print NF}'
free ::: swap-row ::: free | awk 'NR==3{print NF}'
free ::: v-version ::: free -V 2>&1 | head -1 | cut -c1-4
free ::: used-consistency ::: free -k | awk 'NR==2{print ($3+$4<=$2*2 && $3>=0)}'
free ::: available-col ::: free | awk 'NR==2{print ($7>0)}'
free ::: bytes-total-matches-meminfo ::: free -k | awk 'NR==2{print $2}' > fk; awk '/^MemTotal/{print $2}' /proc/meminfo > mk; cmp fk mk && echo ok
free ::: h-width ::: free -h | head -1 | tr -s ' '
free ::: gibi ::: free --gibi | awk 'NR==2{print ($2>=0)}'
uptime ::: basic ::: uptime | awk '{print ($0 ~ /up .*load average: [0-9.]+, [0-9.]+, [0-9.]+/)}'
uptime ::: p ::: uptime -p | awk '{print ($1=="up")}'
uptime ::: s ::: uptime -s | awk '{print ($1 ~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/ && $2 ~ /^[0-9:]+$/)}'
uptime ::: V ::: uptime -V 2>&1 | head -1 | cut -c1-6
uptime ::: since-long ::: uptime --since | awk '{print NF}'
uptime ::: pretty-long ::: uptime --pretty | cut -c1-2
uptime ::: users-field ::: uptime | awk '{print ($0 ~ /[0-9]+ users?,/)}'
vmstat ::: basic ::: vmstat | head -2 | tr -s ' ' | head -1
vmstat ::: fields ::: vmstat | awk 'NR==3{print NF}'
vmstat ::: header-row ::: vmstat | awk 'NR==2{print $1,$2,$3}'
vmstat ::: delay-count ::: vmstat 1 2 | wc -l
vmstat ::: s-stats ::: vmstat -s | head -1 | awk '{print $2, $3, $4}'
vmstat ::: s-stats-rows ::: vmstat -s | awk 'END{print (NR>20)}'
vmstat ::: a-active ::: vmstat -a | awk 'NR==2{print $5, $6}'
vmstat ::: S-M ::: vmstat -S M | awk 'NR==3{print NF}'
vmstat ::: w-wide ::: vmstat -w | awk 'NR==3{print NF}'
vmstat ::: t-timestamp ::: vmstat -t | awk 'NR==2{print $NF}'
vmstat ::: n-header-once ::: vmstat -n 1 2 | wc -l
vmstat ::: d-disk ::: vmstat -d | head -1 | tr -s ' ' | cut -c1-12
vmstat ::: D-disk-total ::: vmstat -D | head -1 | awk '{print $2}'
vmstat ::: p-partition ::: vmstat -p /dev/null 2>&1 | head -1 | cut -c1-10
vmstat ::: f-forks ::: vmstat -f | awk '{print $2}'
vmstat ::: m-slab ::: vmstat -m | head -1 | tr -s ' ' | cut -c1-10
vmstat ::: V ::: vmstat -V 2>&1 | head -1 | cut -c1-7
vmstat ::: first-line-since-boot ::: vmstat 1 2 | awk 'NR==3{print ($3>=0)}'
watch ::: basic ::: timeout 0.8 watch -n 0.2 -t echo hi 2>&1 | head -c 0; echo rc=$?
watch ::: no-title ::: watch -t -n0.1 -g true 2>&1 | head -1; echo rc=$?
watch ::: g-exit-on-change ::: watch -g -n 0.1 'date +%N' >/dev/null 2>&1; echo rc=$?
watch ::: e-errexit ::: watch -e -n 0.1 false >/dev/null 2>&1; echo rc=$?
watch ::: x-exec ::: timeout 0.5 watch -x -n 0.1 echo hi >/dev/null 2>&1; echo rc=$?
watch ::: d-diff ::: timeout 0.5 watch -d -n 0.1 date >/dev/null 2>&1; echo rc=$?
watch ::: c-color ::: timeout 0.5 watch -c -n 0.1 echo hi >/dev/null 2>&1; echo rc=$?
watch ::: p-precise ::: timeout 0.5 watch -p -n 0.1 echo hi >/dev/null 2>&1; echo rc=$?
watch ::: v-version ::: watch -v 2>&1 | head -1 | cut -c1-6
watch ::: no-cmd ::: watch 2>&1 | head -1 | cut -c1-6; echo rc=$?
watch ::: b-beep ::: timeout 0.5 watch -b -n 0.1 false >/dev/null 2>&1; echo rc=$?
watch ::: n-invalid ::: watch -n abc true 2>&1 | head -1 | sed 's/^[^:]*: //' | cut -c1-20; echo rc=$?
top ::: b-n1 ::: top -b -n 1 | head -1 | awk '{print $1}'
top ::: b-n1-header ::: top -b -n 1 | awk 'NR==2{print $1}'
top ::: b-n1-columns ::: top -b -n 1 | grep -m1 'PID' | tr -s ' ' | sed 's/^ //'
top ::: b-n1-self ::: top -b -n 1 -p 1 | awk '$1==1{print $1}'
top ::: b-n1-user ::: top -b -n 1 -u root | grep -c PID
top ::: b-n1-user-name ::: top -b -n 1 -U root | grep -c PID
top ::: b-n1-1 ::: top -b -n 1 -1 | head -3 | awk '{print $1}'
top ::: b-n2-d ::: top -b -n 2 -d 0.2 | grep -c '^top'
top ::: b-o-sort ::: top -b -n 1 -o %MEM | grep -c PID
top ::: b-o-sort-pid ::: top -b -n 1 -o PID | awk '/PID/{f=1;next} f{print $1; exit}'
top ::: b-w-width ::: top -b -n 1 -w 200 | head -1 | awk '{print $1}'
top ::: b-c-cmdline ::: top -b -n 1 -c -p 1 | awk '$1==1{print ($0!="")}'
top ::: b-H-threads ::: top -b -n 1 -H | grep -c PID
top ::: b-S-cumulative ::: top -b -n 1 -S | grep -c PID
top ::: b-i-idle ::: top -b -n 1 -i | grep -c PID
top ::: b-E-memscale ::: top -b -n 1 -E m | grep -c PID
top ::: b-e-procscale ::: top -b -n 1 -e m | grep -c PID
top ::: b-summary-lines ::: top -b -n 1 | head -5 | awk '{print $1}' | tr '\n' ' '
top ::: b-summary-cpu-line ::: top -b -n 1 | grep -c '^%Cpu'
top ::: b-summary-mem-line ::: top -b -n 1 | grep -c -E '^(MiB|KiB) Mem'
top ::: b-tasks-line ::: top -b -n 1 | grep -c '^Tasks:'
top ::: V ::: top -V 2>&1 | head -1 | cut -c1-5
top ::: b-nonexistent-pid ::: top -b -n 1 -p 999999 | grep -c PID
top ::: b-multi-p ::: top -b -n 1 -p 1,$$ | awk '/PID/{f=1;next} f{print $1}' | wc -l
top ::: help ::: top -h 2>&1 | head -1 | cut -c1-8
top ::: b-O-fields ::: top -O 2>&1 | head -2 | tr '\n' ' ' | cut -c1-20
top ::: b-config-file-ignored ::: HOME=/nonexistent top -b -n 1 | head -1 | awk '{print $1}'
top ::: b-cols ::: COLUMNS=80 top -b -n 1 | head -7 | tail -1 | awk '{print length($0)<=80}'
w ::: basic ::: w | head -1 | awk '{print ($0 ~ /up .*load average/)}'
w ::: h ::: w -h; echo rc=$?
w ::: s ::: w -s | head -2 | tail -1 | tr -s ' ' | cut -c1-15
w ::: header-fields ::: w | awk 'NR==2{print $1,$2,$3}'
w ::: f ::: w -f | awk 'NR==2{print NF>0}'
w ::: u ::: w -u | head -1 | awk '{print $1}'
w ::: i-ip ::: w -i | awk 'NR==2{print $1}'
w ::: o-old ::: w -o | awk 'NR==2{print $1}'
w ::: V ::: w -V 2>&1 | head -1 | cut -c1-2
w ::: user-arg ::: w nosuchuser | head -1 | awk '{print $1}'
pmap ::: self ::: pmap $$ | head -1 | sed 's/^[0-9]*:/PID:/' | cut -c1-8
pmap ::: x ::: pmap -x $$ | sed -n '2p' | tr -s ' '
pmap ::: d ::: pmap -d $$ | sed -n '2p' | tr -s ' ' | cut -c1-30
pmap ::: X ::: pmap -X $$ 2>&1 | sed -n '2p' | tr -s ' ' | cut -c1-30
pmap ::: XX ::: pmap -XX $$ 2>&1 | sed -n '2p' | tr -s ' ' | cut -c1-30
pmap ::: q ::: pmap -q $$ | tail -1 | awk '{print ($0 !~ /total/)}'
pmap ::: total-line ::: pmap $$ | tail -1 | awk '{print $1}'
pmap ::: nonexistent ::: pmap 999999 2>&1 | head -1 | sed 's/^[^:]*: //' | cut -c1-30; echo rc=$?
pmap ::: A-range ::: pmap -A 0,ffffffffffff $$ >/dev/null 2>&1; echo rc=$?
pmap ::: p-full-path ::: pmap -p $$ | sed -n '2p' | awk '{print NF>=4}'
pmap ::: c-config ::: pmap -c $$ 2>&1 | head -1 | cut -c1-6
pmap ::: V ::: pmap -V 2>&1 | head -1 | cut -c1-4
pwdx ::: self ::: pwdx $$ | sed "s|^$$:|PID:|;s|$PWD|.|"
pwdx ::: nonexistent ::: pwdx 999999 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
pwdx ::: multi ::: pwdx $$ 1 | wc -l
pwdx ::: V ::: pwdx -V 2>&1 | head -1 | cut -c1-5
sysctl ::: n ::: sysctl -n kernel.ostype
sysctl ::: n-hostname ::: sysctl -n kernel.hostname | grep -c .
sysctl ::: plain ::: sysctl kernel.ostype
sysctl ::: slash-names ::: sysctl -n kernel/ostype
sysctl ::: a ::: sysctl -a 2>/dev/null | grep -c '^kernel.ostype'
sysctl ::: a-count ::: sysctl -a 2>/dev/null | awk 'END{print (NR>100)}'
sysctl ::: N-names ::: sysctl -N kernel.ostype
sysctl ::: e-ignore-errors ::: sysctl -e nosuch.key kernel.ostype 2>&1
sysctl ::: q-quiet-write ::: sysctl -q kernel.ostype
sysctl ::: nonexistent ::: sysctl nosuch.key 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
sysctl ::: w-write ::: sysctl -w kernel.nosuch=1 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
sysctl ::: w-readonly ::: sysctl -w kernel.ostype=x 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
sysctl ::: p-file ::: printf 'kernel.nosuchkey=1\n' > sc.conf; sysctl -p sc.conf 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
sysctl ::: p-file-ignore-comments ::: printf '# c\n; c2\n\n' > sc.conf; sysctl -p sc.conf; echo rc=$?
sysctl ::: system ::: sysctl --system >/dev/null 2>&1; echo rc=$?
sysctl ::: load-long ::: printf '' > sc.conf; sysctl --load=sc.conf; echo rc=$?
sysctl ::: pattern ::: sysctl -a --pattern 'ostype' 2>/dev/null | head -2
sysctl ::: r-pattern ::: sysctl -r 'kernel.ostyp.' 2>/dev/null | head -2
sysctl ::: b-binary ::: sysctl -nb kernel.ostype | od -An -c | head -1
sysctl ::: values-multi ::: sysctl -n kernel.ostype kernel.osrelease | wc -l
sysctl ::: dot-vs-slash-iface ::: sysctl -n net.ipv4.conf.lo.forwarding 2>&1 | head -1 | cut -c1-5
sysctl ::: d-deprecated-h ::: sysctl -d >/dev/null 2>&1; echo rc=$?
sysctl ::: ignore-flag ::: sysctl -i kernel.ostype
sysctl ::: n-names-vs-values ::: sysctl -n kernel.ostype >/dev/null; echo rc=$?
sysctl ::: V ::: sysctl -V 2>&1 | head -1 | cut -c1-6
sysctl ::: no-args ::: sysctl 2>&1 | head -1 | cut -c1-6; echo rc=$?
sysctl ::: assignment-without-w ::: sysctl kernel.nosuch=1 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
slabtop ::: o-once ::: slabtop -o 2>&1 | head -1 | cut -c1-20
tload ::: help ::: tload -V 2>&1 | head -1 | cut -c1-5
kill ::: l ::: kill -l | head -2 | tr -s ' ' | cut -c1-20
kill ::: l-number ::: kill -l 9
kill ::: l-name ::: kill -l KILL
kill ::: L-table ::: kill -L 2>&1 | head -1 | cut -c1-10
kill ::: s ::: sleep 140 & p=$!; kill -s TERM $p; wait $p 2>/dev/null; echo rc=$?
kill ::: signal-number ::: sleep 141 & p=$!; /bin/kill -9 $p 2>&1; wait $p 2>/dev/null; echo rc=$?
kill ::: signal-name ::: sleep 142 & p=$!; /bin/kill -KILL $p 2>&1; wait $p 2>/dev/null; echo rc=$?
kill ::: signal-prefixed ::: sleep 143 & p=$!; /bin/kill -SIGKILL $p 2>&1; wait $p 2>/dev/null; echo rc=$?
kill ::: zero ::: sleep 144 & p=$!; /bin/kill -0 $p; echo rc=$?; kill $p
kill ::: nonexist ::: /bin/kill 999999 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
kill ::: negative-pgrp ::: sleep 145 & p=$!; /bin/kill -0 -- -$$ 2>&1 | head -1 | cut -c1-5; kill $p
kill ::: multiple-pids ::: sleep 146 & p1=$!; sleep 146 & p2=$!; /bin/kill $p1 $p2; wait 2>/dev/null; echo rc=$?
kill ::: external-exists ::: command -v kill >/dev/null; echo rc=$?
kill ::: external-via-env ::: sleep 147 & p=$!; env kill -TERM $p; wait $p 2>/dev/null; echo rc=$?
kill ::: invalid-signal ::: /bin/kill -s NOPE 1 2>&1 | sed 's/^[^:]*: //' | cut -c1-30; echo rc=$?
kill ::: q-sigqueue ::: sleep 148 & p=$!; /bin/kill -q 0 $p 2>&1 | head -1 | cut -c1-5; kill $p
kill ::: dash-dash ::: sleep 149 & p=$!; /bin/kill -TERM -- $p; wait $p 2>/dev/null; echo rc=$?
kill ::: realtime-signals-list ::: kill -l | tr -s ' \n' '\n' | grep -c 'RTMIN'

# Phase 3 open items: ps
ps ::: F-header ::: sleep 91 & p=$!; ps -F -p $p | head -1 | tr -s ' '; kill $p
ps ::: F-l-header ::: sleep 91 & p=$!; ps -F -l -p $p | head -1 | tr -s ' '; kill $p
ps ::: F-f-header ::: sleep 91 & p=$!; ps -F -f -p $p | head -1 | tr -s ' '; kill $p
ps ::: F-row ::: sleep 91 & p=$!; ps -F -p $p | tail -1 | awk '{print $1, NF, $9, $10, $11}'; kill $p
ps ::: ly-header ::: sleep 91 & p=$!; ps -ly -p $p | head -1 | tr -s ' '; kill $p
ps ::: yl-header ::: sleep 91 & p=$!; ps -yl -p $p | head -1 | tr -s ' '; kill $p
ps ::: lfy-header ::: sleep 91 & p=$!; ps -lfy -p $p | head -1 | tr -s ' '; kill $p
ps ::: Fly-header ::: sleep 91 & p=$!; ps -F -l -y -p $p | head -1 | tr -s ' '; kill $p
ps ::: ly-row ::: sleep 91 & p=$!; ps -ly -p $p | tail -1 | awk '{print $1, $2, NF}'; kill $p
ps ::: y-needs-l ::: ps -y 2>&1 | head -1; ps -y >/dev/null 2>&1; echo rc=$?
ps ::: Fy-needs-l ::: ps -Fy 2>&1 | head -1
ps ::: y-with-o ::: ps -y -o pid 2>&1 | head -1
ps ::: ef-ww-row ::: sleep 92 & p=$!; ps -ef ww -p $p | tail -1 | awk '{print $1, $6, $7, $8}'; kill $p
ps ::: ef-a-header ::: ps -ef a | head -1 | tr -s ' '
ps ::: ef-x-header ::: ps -ef x | head -1 | tr -s ' '
ps ::: f-w-header ::: ps -f w | head -1 | tr -s ' '
ps ::: F-ww-header ::: ps -F ww | head -1 | tr -s ' '
ps ::: e-ww-header ::: ps -e ww | head -1 | tr -s ' '
ps ::: e-w-header ::: ps -e w | head -1 | tr -s ' '
ps ::: w-time-format ::: sleep 92 & p=$!; ps w -p $p | tail -1 | tr -s ' ' | sed 's/^ //' | cut -d' ' -f4 | grep -c '^[0-9][0-9]*:[0-5][0-9]$'; kill $p
ps ::: u-time-format ::: sleep 92 & p=$!; ps u -p $p | tail -1 | tr -s ' ' | cut -d' ' -f10 | grep -c '^[0-9][0-9]*:[0-5][0-9]$'; kill $p
ps ::: l-w-header ::: ps -l w | head -1 | tr -s ' ' | sed 's/^ //'
ps ::: o-time-ww-header ::: ps -o pid,time ww -p 1 | head -1 | tr -s ' '
ps ::: f-dash-ww-header ::: ps -f -ww | head -1 | tr -s ' '
ps ::: f-u-conflict ::: ps -f u 2>&1 | head -1; ps -f u >/dev/null 2>&1; echo rc=$?
ps ::: l-o-conflict ::: ps -l -o pid 2>&1 | head -1
ps ::: u-l-conflict ::: ps u l 2>&1 | head -1
ps ::: unknown-short-option ::: ps -Q 2>&1 | head -1
ps ::: unknown-bsd-letter ::: ps y 2>&1 | head -1
ps ::: t-unknown ::: ps -t xyz 2>&1 | head -1; ps -t xyz >/dev/null 2>&1; echo rc=$?
ps ::: t-question ::: sleep 92 & p=$!; ps -t '?' -o pid= | grep -c "^ *$p$"; kill $p
ps ::: improper-leading-blank ::: ps -o ' pid' 2>&1 | head -1
ps ::: improper-blank-before-comma ::: ps -o 'pid ,comm' 2>&1 | head -1
ps ::: improper-double-comma ::: ps -o 'pid,,comm' 2>&1 | head -1
ps ::: o-trailing-comma ::: ps -o 'pid,' -p 1 | tr -s ' '
ps ::: o-space-list ::: ps -o 'pid comm' -p 1 | head -1 | tr -s ' '
ps ::: o-cputime ::: ps -o pid,cputime -p 1 | head -1 | tr -s ' '
ps ::: cols-width ::: ps --width 50 -o pid,args -p 1 | head -1 | tr -s ' '
ps ::: cols-columns ::: ps --columns 50 -o pid,args -p 1 | head -1 | tr -s ' '
ps ::: cols-bad-zero ::: ps --cols 0 2>&1 | head -1
ps ::: cols-bad-text ::: ps --cols x 2>&1 | head -1; ps --cols x >/dev/null 2>&1; echo rc=$?
ps ::: cols-cut ::: L=$(printf 'x%.0s' $(seq 1 100)); sh -c "sleep 93; true # $L" & p=$!; sleep 0.2; ps -f --cols 40 -p $p | tail -1 | awk '{print (length($0)>=40 && length($0)<=80)}'; kill $p
ps ::: cols-header-whole ::: ps -f --cols 20 -p 1 | head -1 | tr -s ' '
ps ::: columns-env-cut ::: L=$(printf 'x%.0s' $(seq 1 100)); sh -c "sleep 93; true # $L" & p=$!; sleep 0.2; COLUMNS=40 ps -f -p $p | tail -1 | awk '{print (length($0)>=40 && length($0)<=80)}'; kill $p
ps ::: columns-env-ww ::: L=$(printf 'x%.0s' $(seq 1 100)); sh -c "sleep 93; true # $L" & p=$!; sleep 0.2; COLUMNS=40 ps -f ww -p $p | tail -1 | awk '{print (length($0)>80)}'; kill $p
ps ::: bsd-e-environment ::: FOOENV93=hello sleep 93 & p=$!; sleep 0.2; ps e -p $p | grep -c FOOENV93=hello; kill $p
pgrep ::: invalid-short ::: pgrep -z x 2>&1 | head -1 | sed 's/^[^:]*: //'; pgrep -z x >/dev/null 2>&1; echo rc=$?
pgrep ::: unrecognized-long ::: pgrep --bogus x 2>&1 | head -1 | sed 's/^[^:]*: //'; pgrep --bogus x >/dev/null 2>&1; echo rc=$?
pkill ::: v-rejected ::: pkill -v -x nosuchprocname 2>&1 | head -1 | sed 's/^[^:]*: //'; pkill -v -x nosuchprocname >/dev/null 2>&1; echo rc=$?
pkill ::: unrecognized-long ::: pkill --bogus x 2>&1 | head -1 | sed 's/^[^:]*: //'
pkill ::: unknown-signal ::: pkill --signal NOSUCHSIG -x nosuchprocname 2>&1 | head -1; pkill --signal NOSUCHSIG -x nosuchprocname >/dev/null 2>&1; echo rc=$?
pkill ::: unknown-signal-eq ::: pkill --signal=NOSUCHSIG -x nosuchprocname 2>&1 | head -1
pidof ::: S-two ::: sleep 95 & sleep 95 & pidof -S' - ' sleep | grep -c ' - '; kill $(jobs -p)
pidof ::: S-single ::: sleep 95 & sleep 95 & pidof -s -S, sleep | grep -c ','; kill $(jobs -p)
pidof ::: S-names ::: sleep 95 & p=$!; pidof -S: sleep /nonexistent/sleep | tr ':' '\n' | grep -c "^$p$"; kill $p
pidof ::: descending ::: sleep 96 & sleep 96 & sleep 96 & a=$(pidof sleep); b=$(echo $a | tr ' ' '\n' | sort -nr | tr '\n' ' ' | sed 's/ $//'); [ "$a" = "$b" ] && echo sorted; kill $(jobs -p)
pidof ::: q-found ::: sleep 97 & p=$!; pidof -q sleep; echo rc=$?; kill $p
pidof ::: q-silent ::: sleep 97 & p=$!; pidof -q sleep | wc -c; kill $p
pidof ::: o-ppid ::: sleep 97 & p=$!; pidof -o %PPID -o $p sleep | wc -w | awk '{print ($1>=0)}'; kill $p
pidof ::: path-real ::: sleep 98 & p=$!; pidof $(command -v sleep) | tr ' ' '\n' | grep -c "^$p$"; kill $p
pidof ::: path-argv0 ::: sleep 99 & p=$!; pidof /nonexistent/sleep | tr ' ' '\n' | grep -c "^$p$"; kill $p
pidof ::: path-two-names ::: sleep 99 & p=$!; pidof /usr/bin/sleep sleep | tr ' ' '\n' | grep -c "^$p$"; kill $p
pidof ::: x-script-path ::: printf '#!/bin/sh\nsleep 85\n' > scr.sh; chmod +x scr.sh; ./scr.sh & sleep 0.3; pidof -x ./scr.sh | wc -w; pidof -x /nonexistent/scr.sh | wc -w; kill $(jobs -p) 2>/dev/null; pkill -x sleep
pidof ::: x-script-via-sh ::: printf '#!/bin/sh\nsleep 85\n' > scr.sh; sh scr.sh & sleep 0.3; pidof -x scr.sh | wc -w; kill $(jobs -p) 2>/dev/null; pkill -x sleep
pidof ::: script-without-x ::: printf '#!/bin/sh\nsleep 85\n' > scr.sh; chmod +x scr.sh; ./scr.sh & sleep 0.3; pidof scr.sh | wc -w; kill $(jobs -p) 2>/dev/null; pkill -x sleep
pidof ::: c-same-root ::: sleep 86 & p=$!; pidof -c sleep | tr ' ' '\n' | grep -c "^$p$"; kill $p

# Phase 3 open items: watch
watch ::: dumb-size ::: TERM=dumb LINES=3 COLUMNS=10 watch -t -g true 2>&1 </dev/null | head -n 1 | od -An -c | head -n 2
watch ::: dumb-title-width ::: TERM=dumb LINES=5 COLUMNS=60 watch -n 2 -g true 2>/dev/null </dev/null | wc -c
