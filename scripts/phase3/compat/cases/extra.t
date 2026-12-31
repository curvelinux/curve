# SPDX-License-Identifier: 0BSD
kill ::: l ::: env kill -l | head -2 | tr -s ' ' | cut -c1-20
kill ::: l-number ::: env kill -l 9
kill ::: l-name ::: env kill -l KILL
kill ::: s-term ::: sleep 140 & p=$!; env kill -s TERM $p; wait $p 2>/dev/null; echo rc=$?
kill ::: number ::: sleep 141 & p=$!; env kill -9 $p; wait $p 2>/dev/null; echo rc=$?
kill ::: name ::: sleep 142 & p=$!; env kill -KILL $p; wait $p 2>/dev/null; echo rc=$?
kill ::: sigprefix ::: sleep 143 & p=$!; env kill -SIGKILL $p; wait $p 2>/dev/null; echo rc=$?
kill ::: zero ::: sleep 144 & p=$!; env kill -0 $p; echo rc=$?; kill $p
kill ::: nonexist ::: env kill 999999 2>&1 | sed 's/^[^:]*: //'; echo rc=$?
kill ::: multiple ::: sleep 146 & p1=$!; sleep 146 & p2=$!; env kill $p1 $p2; wait 2>/dev/null; echo rc=$?
kill ::: invalid-signal ::: env kill -s NOPE 1 2>&1 | sed 's/^[^:]*: //' | cut -c1-30; echo rc=$?
kill ::: dashdash ::: sleep 149 & p=$!; env kill -TERM -- $p; wait $p 2>/dev/null; echo rc=$?
awk ::: literal-brace-ere ::: echo 'struct orc_entry {' | awk '/^struct orc_entry {$/{print "ok"}'
awk ::: literal-brace-mid ::: echo 'a{b' | awk '/a{b/{print "ok"}'
awk ::: interval-after-class ::: echo 'aaa' | awk '/^a{3}$/{print "ok"}'
awk ::: brace-in-dynamic-regex ::: echo 'a{' | awk '$0 ~ "a{"{print "ok"}'
touch ::: reference-config-status ::: : > a; touch -d 2001-02-03 a; touch --reference=a b; stat -c %Y b
date ::: kernel-timestamp ::: date -d 'Thu Jan  1 00:00:00 UTC 1970' +%s
date ::: kernel-timestamp-2 ::: date -d 'Mon Feb  3 04:05:06 UTC 2025' +%s
readelf ::: probe ::: readelf --version 2>&1 | head -1 | cut -c1-12
