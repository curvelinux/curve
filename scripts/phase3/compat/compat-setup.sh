#!/bin/sh
# SPDX-License-Identifier: 0BSD
# container side: build /p3/gnu, /p3/cur, /p3/rest.  $1 = curio binary, $2 = names of replaced tools file
set -eu
CUR=$1; REPL=$2
mkdir -p /p3/gnu /p3/cur /p3/rest
rm -f /p3/gnu/* /p3/cur/* /p3/rest/*
cp "$CUR" /p3/curio; chmod 755 /p3/curio
# GNU first dir: every replaced name -> /usr/bin|/usr/sbin binary
while read -r n; do
  for d in /usr/bin /usr/sbin /usr/libexec; do [ -x "$d/$n" ] && { ln -sf "$d/$n" /p3/gnu/$n; break; }; done
done < "$REPL"
# curio dir: every applet curio reports
/p3/curio | tr ' ' '\n' | grep -v '^$' | grep -v '^curio$' | while read -r n; do ln -sf /p3/curio "/p3/cur/$n"; done
# rest: everything else on the image except replaced names and curio names (keeps a GNU fallback out)
for d in /usr/bin /usr/sbin /opt/curve/bin; do
  for f in $d/*; do
    n=${f##*/}
    [ -e "/p3/cur/$n" ] && continue
    grep -qxF "$n" "$REPL" && continue
    [ "$n" = curio ] && continue
    ln -sf "$f" "/p3/rest/$n" 2>/dev/null || :
  done
done
