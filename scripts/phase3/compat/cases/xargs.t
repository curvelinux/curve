# SPDX-License-Identifier: 0BSD
xargs ::: basic ::: printf 'a b\nc\n' | xargs echo
xargs ::: n ::: printf 'a b c d e\n' | xargs -n 2 echo
xargs ::: n1 ::: printf 'a b c\n' | xargs -n1 echo
xargs ::: L ::: printf 'a b\nc d\ne f\n' | xargs -L 2 echo
xargs ::: I ::: printf 'a\nb\n' | xargs -I{} echo x{}y
xargs ::: I-custom ::: printf 'a\nb\n' | xargs -I@ echo x@y
xargs ::: replace-long ::: printf 'a\nb\n' | xargs --replace echo x{}y
xargs ::: i-gnu ::: printf 'a\nb\n' | xargs -i echo x{}y
xargs ::: I-multi ::: printf 'a b\nc\n' | xargs -I{} echo '[{}]' '{}'
xargs ::: 0 ::: printf 'a b\0c\0' | xargs -0 -n1 echo
xargs ::: 0-newlines ::: printf 'a\nb\0c\0' | xargs -0 printf '[%s]'
xargs ::: null-long ::: printf 'a\0b\0' | xargs --null -n1 echo
xargs ::: r-empty ::: printf '' | xargs -r echo nope; echo rc=$?
xargs ::: no-r-empty ::: printf '' | xargs echo ran
xargs ::: no-run-if-empty-long ::: printf '' | xargs --no-run-if-empty echo nope
xargs ::: P ::: printf '1\n2\n3\n4\n' | xargs -P2 -n1 echo | sort
xargs ::: P-0 ::: printf '1\n2\n3\n' | xargs -P0 -n1 echo | sort
xargs ::: max-procs-long ::: printf '1\n2\n' | xargs --max-procs=2 -n1 echo | sort
xargs ::: s ::: printf 'a\nb\nc\n' | xargs -s 20 echo
xargs ::: max-chars-long ::: printf 'a\nb\nc\n' | xargs --max-chars=20 echo
xargs ::: x ::: printf 'a b\n' | xargs -x -n2 echo
xargs ::: t ::: printf 'a\n' | xargs -t echo 2>&1
xargs ::: p ::: printf 'a\n' | xargs -p echo 2>&1 </dev/null
xargs ::: E-eof ::: printf 'a\nSTOP\nb\n' | xargs -E STOP echo
xargs ::: e-eof ::: printf 'a\nSTOP\nb\n' | xargs -eSTOP echo
xargs ::: d-delim ::: printf 'a,b,c' | xargs -d, -n1 echo
xargs ::: d-newline ::: printf 'a b\nc d\n' | xargs -d '\n' -n1 echo
xargs ::: a-file ::: printf 'a b\n' > args; xargs -a args echo
xargs ::: arg-file-long ::: printf 'a b\n' > args; xargs --arg-file=args echo
xargs ::: quotes-single ::: printf "'a b' c\n" | xargs -n1 echo
xargs ::: quotes-double ::: printf '"a b" c\n' | xargs -n1 echo
xargs ::: backslash-space ::: printf 'a\\ b c\n' | xargs -n1 echo
xargs ::: unmatched-quote ::: printf "'a b\n" | xargs echo 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
xargs ::: rc-123 ::: printf 'a\n' | xargs sh -c 'exit 1'; echo rc=$?
xargs ::: rc-125 ::: printf 'a\n' | xargs sh -c 'exit 255' 2>/dev/null; echo rc=$?
xargs ::: rc-126 ::: printf 'a\n' | xargs /etc/passwd 2>/dev/null; echo rc=$?
xargs ::: rc-127 ::: printf 'a\n' | xargs nosuchcmd 2>/dev/null; echo rc=$?
xargs ::: default-echo ::: printf 'a b\n' | xargs
xargs ::: show-limits ::: xargs --show-limits </dev/null 2>&1 | head -1 | cut -c1-30
xargs ::: stdin-passthrough ::: printf 'a\n' | xargs sh -c 'cat | wc -c' _
xargs ::: open-tty ::: printf 'a\n' | xargs -o true; echo rc=$?
xargs ::: process-slot-var ::: printf 'a\n' | xargs --process-slot-var=SLOT sh -c 'echo ${SLOT:-unset}' _
xargs ::: large-input ::: seq 1 100000 | xargs echo | wc -c
xargs ::: large-input-n ::: seq 1 100000 | xargs -n 1000 echo | wc -l
xargs ::: long-arg ::: i=0; while [ $i -lt 200 ]; do printf 'abcdefghij'; i=$((i+1)); done > longarg; echo >> longarg; xargs -n1 echo < longarg | wc -c
xargs ::: kernel-ld ::: printf 'a.o b.o\n' | xargs echo ld -r -o out
xargs ::: kernel-ar ::: printf 'a.o\nb.o\n' | xargs echo ar cDPrST lib.a
xargs ::: L-1-default-I ::: printf 'a\nb\n' | xargs -L1 -I{} echo '{}'
xargs ::: trailing-blank-continues ::: printf 'a \nb\n' | xargs -L1 echo
xargs ::: newline-in-arg-I ::: printf 'a b\n' | xargs -I{} echo '{}'
xargs ::: version ::: xargs --version 2>&1 | head -1 | cut -c1-6
xargs ::: exec-nonexisting-rc ::: printf '\n' | xargs -r nosuch; echo rc=$?
xargs ::: signal-rc ::: printf 'a\n' | xargs sh -c 'kill -9 $$' 2>/dev/null; echo rc=$?
xargs ::: I-long-arg ::: head -c 1000 /dev/zero | tr '\0' y > in.tmp; echo >> in.tmp; xargs -I{} sh -c 'echo ${#1}' x '{}' < in.tmp
xargs ::: I-long-arg-100k ::: head -c 100000 /dev/zero | tr '\0' y > in.tmp; echo >> in.tmp; xargs -I{} sh -c 'echo ${#1}' x '{}' < in.tmp
xargs ::: I-long-arg-twice ::: head -c 20000 /dev/zero | tr '\0' y > in.tmp; echo >> in.tmp; xargs -I{} sh -c 'echo ${#1}' x '{}{}' < in.tmp
xargs ::: I-long-arg-many ::: head -c 1000 /dev/zero | tr '\0' y > in.tmp; echo >> in.tmp; xargs -I{} sh -c 'echo $#:${#1}:${#2}' x '{}' '[{}]' < in.tmp
xargs ::: I-command-too-long ::: head -c 100000 /dev/zero | tr '\0' y > in.tmp; echo >> in.tmp; xargs -I{} sh -c 'echo ${#1}' x '{}{}' < in.tmp 2>&1; echo rc=$?
xargs ::: I-line-too-long ::: head -c 200000 /dev/zero | tr '\0' y > in.tmp; echo >> in.tmp; xargs -I{} sh -c 'echo ${#1}' x '{}' < in.tmp 2>&1; echo rc=$?
xargs ::: I-s-fits ::: head -c 300 /dev/zero | tr '\0' y > in.tmp; echo >> in.tmp; xargs -I{} -s 1000 sh -c 'echo ${#1}' x '{}' < in.tmp
xargs ::: I-s-too-small ::: head -c 300 /dev/zero | tr '\0' y > in.tmp; echo >> in.tmp; xargs -I{} -s 100 sh -c 'echo ${#1}' x '{}' < in.tmp 2>&1; echo rc=$?
xargs ::: show-limits-text ::: xargs --show-limits </dev/null 2>&1 | sed 's/[0-9][0-9]*/N/g'
xargs ::: show-limits-stdout ::: printf 'a b\n' | xargs --show-limits echo 2>/dev/null
xargs ::: show-limits-then-run ::: printf 'a b\n' | xargs --show-limits -n1 echo 2>&1 | sed 's/[0-9][0-9]*/N/g'
xargs ::: show-limits-s ::: xargs --show-limits -s 1000 </dev/null 2>&1 | sed -n 5p
xargs ::: show-limits-s-large ::: xargs --show-limits -s 100000000 </dev/null 2>&1 | sed 's/[0-9][0-9]*/N/g'
xargs ::: show-limits-default-buffer ::: xargs --show-limits </dev/null 2>&1 | sed -n 5p
xargs ::: show-limits-posix-floor ::: xargs --show-limits </dev/null 2>&1 | sed -n 3p
xargs ::: show-limits-parallel ::: xargs --show-limits </dev/null 2>&1 | sed -n 6p
xargs ::: show-limits-with-I ::: xargs --show-limits -I{} </dev/null 2>&1 | sed 's/[0-9][0-9]*/N/g'
xargs ::: slot-var-one ::: printf 'a\nb\nc\n' | xargs --process-slot-var=SLOT -n1 sh -c 'echo ${SLOT:-unset}' _
xargs ::: slot-var-two ::: printf 'a\nb\nc\nd\n' | xargs --process-slot-var=SLOT -n1 -P2 sh -c 'echo ${SLOT:-unset}; sleep 1' _ | sort
xargs ::: slot-var-three ::: printf 'a\nb\nc\nd\n' | xargs --process-slot-var=SLOT -n1 -P3 sh -c 'echo $SLOT; sleep 1' _ | sort | uniq -c | sed 's/^ *[0-9]* //' | sort -u
xargs ::: slot-var-P0 ::: printf 'a\nb\n' | xargs --process-slot-var=SLOT -P0 -n1 sh -c 'echo $SLOT; sleep 1' _ | sort
xargs ::: slot-var-old-value ::: printf 'a\n' | SLOT=old xargs --process-slot-var=SLOT sh -c 'echo $SLOT'
xargs ::: slot-var-unset-without ::: printf 'a\n' | SLOT=old xargs sh -c 'echo $SLOT'
xargs ::: slot-var-with-I ::: printf 'a b\n' | xargs --process-slot-var=SLOT -I{} sh -c 'echo $SLOT {}'
xargs ::: slot-var-name-argument ::: printf 'a\n' | xargs --process-slot-var echo
xargs ::: slot-var-empty-name ::: printf 'a\n' | xargs --process-slot-var= echo 2>&1; echo rc=$?
xargs ::: slot-var-equals ::: printf 'a\n' | xargs --process-slot-var=A=B echo 2>&1; echo rc=$?
xargs ::: slot-var-other-env-kept ::: printf 'a\n' | X=1 Y=2 xargs --process-slot-var=SLOT sh -c 'echo $X$Y$SLOT'
xargs ::: slot-var-exit-status ::: printf 'a\nb\n' | xargs --process-slot-var=SLOT -n1 sh -c 'exit 1'; echo rc=$?
xargs ::: L-trailing-blank ::: printf 'a \nb\n' | xargs -L1 echo
xargs ::: L-trailing-tab ::: printf 'a\t\nb\n' | xargs -L1 echo
xargs ::: L-trailing-blank-then-lines ::: printf 'a \nb\nc\n' | xargs -L1 echo
xargs ::: L-trailing-blank-two ::: printf 'a \nb \nc\nd\n' | xargs -L1 echo
xargs ::: L2-trailing-blank ::: printf 'a \nb\nc\nd\n' | xargs -L2 echo
xargs ::: L2-trailing-blank-mid ::: printf 'a b\nc d \ne f\n' | xargs -L2 echo
xargs ::: l-trailing-blank ::: printf 'a \nb\n' | xargs -l echo
xargs ::: L-trailing-blank-last ::: printf 'a \n' | xargs -L1 echo
xargs ::: L-trailing-blank-no-newline ::: printf 'a \nb' | xargs -L1 echo
xargs ::: L-trailing-blank-t ::: printf 'a \nb\n' | xargs -L1 -t echo 2>&1
xargs ::: L-trailing-blank-empty-line ::: printf 'a \n\nb\n' | xargs -L1 echo
xargs ::: L-trailing-blank-blank-line ::: printf 'a  \n  \nb\n' | xargs -L1 echo
xargs ::: L-empty-line ::: printf 'x\n\ny\n' | xargs -L1 echo
xargs ::: L2-empty-line ::: printf 'x\n\ny\n' | xargs -L2 echo
xargs ::: L-blank-line ::: printf 'x\n \ny\n' | xargs -L1 echo
xargs ::: L-leading-blank ::: printf ' a\nb\n' | xargs -L1 echo
xargs ::: L-trailing-blank-quoted ::: printf '"a "\nb\n' | xargs -L1 echo
xargs ::: L-trailing-blank-x ::: printf 'a b \nc\n' | xargs -L1 -x echo
xargs ::: L-trailing-blank-P ::: printf 'a \nb\nc\n' | xargs -L1 -P2 echo | sort
xargs ::: L-trailing-blank-null ::: printf 'a \0b\0' | xargs -0 -L1 echo
xargs ::: n-trailing-blank ::: printf 'a \nb\n' | xargs -n1 echo
xargs ::: trailing-blank-plain ::: printf 'a \nb\n' | xargs echo
xargs ::: I-trailing-blank-kept ::: printf 'a \nb\n' | xargs -I{} echo '[{}]'
xargs ::: I-inner-blanks-kept ::: printf 'a   b \n' | xargs -I{} echo '[{}]'
xargs ::: I-leading-blanks-dropped ::: printf '  a b\n' | xargs -I{} echo '[{}]'
xargs ::: I-tab-kept ::: printf 'a\tb\n' | xargs -I{} echo '[{}]' | od -c | head -2
xargs ::: I-quoted-blanks ::: printf '"a  b"  c\n' | xargs -I{} echo '[{}]'
xargs ::: I-empty-line-no-run ::: printf 'a\n\nb\n' | xargs -I{} echo '[{}]'
xargs ::: I-blank-line-no-run ::: printf ' \nb\n' | xargs -I{} echo '[{}]'
xargs ::: I-only-empty-lines ::: printf '\n\n' | xargs -I{} echo '[{}]'
xargs ::: I-eof-string ::: printf 'a\n' | xargs -I{} -E a echo '[{}]'; echo rc=$?
xargs ::: I-null-sep ::: printf 'a\0b c\0' | xargs -0 -I{} echo '[{}]'
xargs ::: I-then-L ::: printf 'a\n' | xargs -I{} -L2 echo {} 2>&1
xargs ::: L-then-I ::: printf 'a\nb\n' | xargs -L2 -I{} echo '[{}]' 2>&1
xargs ::: L-then-n ::: printf 'a b \n' | xargs -L1 -n1 echo 2>&1
xargs ::: n-then-L ::: printf 'a \nb\nc\nd\ne\n' | xargs -n2 -L1 echo 2>&1
xargs ::: x-without-n ::: printf 'a b c\n' | xargs -x echo
xargs ::: x-without-n-with-I ::: printf 'a b\n' | xargs -I{} -x echo {}
xargs ::: x-no-input ::: xargs -x </dev/null; echo rc=$?
xargs ::: x-with-s ::: printf 'a b c\n' | xargs -x -s 12 echo
xargs ::: p-no-tty ::: printf 'a\n' | xargs -p echo </dev/null 2>&1; echo rc=$?
xargs ::: p-no-tty-empty-input ::: printf '' | xargs -p echo </dev/null 2>&1; echo rc=$?
xargs ::: p-no-tty-r-empty ::: printf '' | xargs -p -r echo </dev/null 2>&1; echo rc=$?
xargs ::: p-no-tty-t ::: printf 'a\n' | xargs -p -t echo 2>&1; echo rc=$?
xargs ::: p-no-tty-args ::: printf 'a b\n' | xargs -p -n1 echo x 2>&1; echo rc=$?
xargs ::: o-no-tty ::: printf 'a\n' | xargs -o true 2>&1 | sed -n '1p;$p'; echo rc=$?
xargs ::: o-no-tty-status ::: printf 'a\n' | xargs -o true 2>/dev/null; echo rc=$?
xargs ::: o-no-tty-two ::: printf 'a\nb\n' | xargs -o -n1 echo 2>/dev/null; echo rc=$?
xargs ::: o-stdin-is-input ::: printf 'a\n' | xargs echo hi
xargs ::: backslash-at-eof ::: printf 'a\\' | xargs echo
xargs ::: backslash-at-eof-quoted ::: printf '"a\\' | xargs echo 2>&1; echo rc=$?
xargs ::: msg-unmatched-single ::: printf "'a b\n" | xargs echo 2>&1; echo rc=$?
xargs ::: msg-unmatched-double ::: printf '"a b\n' | xargs echo 2>&1; echo rc=$?
xargs ::: msg-signal ::: printf 'a\n' | xargs sh -c 'kill -9 $$' 2>&1; echo rc=$?
xargs ::: msg-status-255 ::: printf 'a\n' | xargs sh -c 'exit 255' 2>&1; echo rc=$?
xargs ::: msg-cannot-fit ::: printf 'a\n' | xargs -s 3 echo 2>&1; echo rc=$?
xargs ::: msg-n-zero ::: xargs -n 0 echo </dev/null 2>&1; echo rc=$?
xargs ::: msg-L-zero ::: xargs -L 0 echo </dev/null 2>&1; echo rc=$?
xargs ::: msg-P-bad ::: xargs -P x echo </dev/null 2>&1; echo rc=$?
xargs ::: msg-n-bad ::: xargs -n x echo </dev/null 2>&1; echo rc=$?
xargs ::: msg-s-zero ::: xargs -s 0 echo </dev/null 2>&1 | head -1; echo rc=$?
xargs ::: msg-no-arg ::: xargs -E </dev/null 2>&1; echo rc=$?
xargs ::: msg-bad-option ::: xargs -z </dev/null 2>&1; echo rc=$?
xargs ::: msg-bad-long-option ::: xargs --bogus </dev/null 2>&1; echo rc=$?
xargs ::: msg-bad-delimiter ::: xargs -d xx echo </dev/null 2>&1; echo rc=$?
xargs ::: msg-input-file ::: xargs -a /nonexistent echo </dev/null 2>&1; echo rc=$?
xargs ::: msg-s-too-large ::: xargs -s 100000000 echo hi </dev/null 2>&1 | sed 's/[0-9][0-9]*/N/g'
xargs ::: help-stdout ::: xargs --help >/dev/null 2>&1; echo rc=$?
xargs ::: help-has-usage ::: xargs --help | head -1 | cut -c1-6 | tr A-Z a-z
