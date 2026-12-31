#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Checks of the Phase 1 image itself, run by run-pass.sh in a container of
# the image under test.  Output goes to /out/ (one file per section) and a
# summary of the section statuses to stdout.  Environment: PASS (shadow or
# removal).
#
# Sections: tools, versions, which, debugedit, mandoc, man, info, removal
# (removal pass only).
set -u

: "${PASS:?}"
out=/out
umask 022
PAGER='cat'
MANPAGER='cat'
export PAGER MANPAGER

sect() { exec 3>&1 >"$out/$1.txt" 2>&1; }
done_sect() { exec 1>&3 2>&3 3>&-; echo "section $1 done"; }

# ---- tools: where each name resolves, and the version banners
sect tools
echo "PATH=$PATH"
for t in makeinfo texi2any install-info msgfmt msgmerge xgettext msginit msgcat msgunfmt \
	mandoc man apropos whatis soelim makewhatis which curio \
	info texindex texi2dvi gettext ngettext msgattrib msguniq envsubst gettextize autopoint \
	groff nroff troff tbl eqn pic manpath mandb lexgrog debugedit file pkgconf pkg-config; do
	p=$(command -v "$t" 2>/dev/null || echo -)
	if [ "$p" = - ]; then
		printf '%-14s %-32s\n' "$t" "-"
	else
		printf '%-14s %-32s -> %s\n' "$t" "$p" "$(readlink -f "$p")"
	fi
done
echo
echo "files under /opt/curve:"
find /opt/curve ! -type d | sort
done_sect tools

# ---- versions
sect versions
for c in "makeinfo --version" "install-info --version" "msgfmt --version" "xgettext --version" \
	"msgmerge --version" "which --version" "file --version" "pkgconf --version"; do
	echo "\$ $c"
	# shellcheck disable=SC2086 # word splitting is intended
	$c 2>&1 | head -n 3
	echo "exit status: $?"
done
echo
echo "GNU copies still present under /usr/bin:"
for t in makeinfo install-info msgfmt xgettext groff man; do
	[ -e "/usr/bin/$t" ] && echo "/usr/bin/$t"
done
done_sect versions

# ---- which (curio)
sect which
echo "\$ ls -l /opt/curve/bin/which /opt/curve/bin/curio"
ls -l /opt/curve/bin/which /opt/curve/bin/curio
echo "\$ which sh"; which sh; echo "exit status: $?"
echo "\$ which -a sh ls"; which -a sh ls; echo "exit status: $?"
echo "\$ which nonexistent-cmd"; which nonexistent-cmd; echo "exit status: $?"
echo "\$ which"; which; echo "exit status: $?"
echo "\$ PATH=/opt/curve/bin:/usr/bin which makeinfo msgfmt man"; which makeinfo msgfmt man; echo "exit status: $?"
echo "\$ curio which sh   (the multicall name)"; curio which sh; echo "exit status: $?"
echo "\$ curio"; curio 2>&1 | head -n 3
done_sect which

# ---- debugedit
sect debugedit
echo "command -v debugedit: $(command -v debugedit || echo none)"
echo "files named debugedit*:"
find / -xdev -name 'debugedit*' 2>/dev/null
echo "find done"
echo "shared ELF files that mention debugedit:"
grep -rIl debugedit /usr/bin /usr/sbin /usr/libexec /etc 2>/dev/null | head
done_sect debugedit

# ---- mandoc: render every installed man page
sect mandoc
# Exit status classes of mandoc -W warning: 0 clean, 1 style, 2 warning,
# 3 error, 4 unsupported roff request, 5 or more: fatal.  Pages that mandoc
# reports an error or unsupported request for are still rendered; the test
# of success is that output was produced and the status is below 5.
total=0 clean=0 warn=0 err=0 unsup=0 fatal=0 empty=0
: >/tmp/mandoc-msgs.txt
: >/tmp/mandoc-fatal.txt
for f in /usr/share/man/man*/*; do
	[ -f "$f" ] || continue
	total=$((total + 1))
	rc=0
	mandoc -T utf8 -W warning "$f" >/tmp/mandoc.out 2>/tmp/mandoc.err || rc=$?
	[ -s /tmp/mandoc.out ] || { empty=$((empty + 1)); echo "empty output: $f" >>/tmp/mandoc-fatal.txt; }
	case $rc in
	0|1) clean=$((clean + 1)) ;;
	2) warn=$((warn + 1)) ;;
	3) err=$((err + 1)) ;;
	4) unsup=$((unsup + 1)) ;;
	*) fatal=$((fatal + 1)); echo "rc=$rc $f" >>/tmp/mandoc-fatal.txt ;;
	esac
	sed -n 's/^mandoc: [^ ]*: //p' /tmp/mandoc.err | sed 's/^[0-9:]* //' >>/tmp/mandoc-msgs.txt
done
echo "pages in /usr/share/man/man*: $total"
echo "status 0 or 1 (clean or style): $clean"
echo "status 2 (warnings): $warn"
echo "status 3 (errors, output produced): $err"
echo "status 4 (unsupported request, output produced): $unsup"
echo "status 5 or more (fatal): $fatal"
echo "pages with empty output: $empty"
echo "fatal or empty pages:"
head -n 20 /tmp/mandoc-fatal.txt
echo
echo "most frequent messages:"
sed 's/[0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*/N/g; s/: [^:]*$//' /tmp/mandoc-msgs.txt | sort | uniq -c | sort -rn | head -n 15
echo
for f in /opt/curve/share/man/man*/*; do
	[ -f "$f" ] || continue
	rc=0
	mandoc -T utf8 -W warning "$f" >/dev/null 2>/tmp/mandoc.err || rc=$?
	echo "rc=$rc $f"
	[ "$rc" -eq 0 ] || sed -n '1,4s/^/    /p' /tmp/mandoc.err
done
echo
echo "\$ mandoc -T ascii /usr/share/man/man1/ls.1 | head"
mandoc -T ascii /usr/share/man/man1/ls.1 | head -n 12
echo "\$ mandoc -T html /usr/share/man/man1/ls.1 | head -n 3"
mandoc -T html /usr/share/man/man1/ls.1 | head -n 3
echo "\$ mandoc -T lint /usr/share/man/man1/flex.1 | head"
mandoc -T lint /usr/share/man/man1/flex.1 2>&1 | head -n 5
done_sect mandoc

# ---- man, apropos, whatis
sect man
echo "man is $(command -v man)"
for args in "aclocal" "cal" "ls" "3 printf" "2 open" "5 passwd" "8 ldconfig" "1 flex" "1 mandoc" "1 msgfmt" "1 makeinfo" "1 install-info"; do
	echo "\$ man $args | head -n 6"
	# shellcheck disable=SC2086 # word splitting is intended
	man $args 2>&1 | head -n 6
	echo "exit status: $?"
done
echo "\$ man -w ls"; man -w ls; echo "exit status: $?"
echo "\$ man -w 3 printf"; man -w 3 printf; echo "exit status: $?"
echo "\$ man -k '^printf' | head"; man -k '^printf' 2>&1 | head -n 5
echo "\$ apropos -s 1 flex | head"; apropos -s 1 flex 2>&1 | head -n 5
echo "\$ whatis ls"; whatis ls 2>&1 | head -n 3
echo "\$ man nonexistent-page"; man nonexistent-page; echo "exit status: $?"
done_sect man

# ---- install-info: build a dir file from every installed info manual
sect info
rm -rf /tmp/info
mkdir -p /tmp/info
cp /usr/share/info/*.info /usr/share/info/*.info-[0-9]* /tmp/info/ 2>/dev/null
cd /tmp/info || exit 1
n=0 bad=0
for f in *.info; do
	n=$((n + 1))
	install-info "$f" dir >/dev/null 2>/tmp/ii.err || { bad=$((bad + 1)); echo "install-info failed: $f"; cat /tmp/ii.err; }
done
echo "info manuals registered: $n, failed: $bad"
echo "dir file: $(wc -l <dir) lines, $(grep -c '^\* ' dir) entries"
# Structure: a menu header, entries of the form "* Name: (file).  Text".
awk '
	/^\* Menu:/ { menu = 1; next }
	menu && /^\* / {
		entries++
		if ($0 !~ /^\* [^:]+: *\([^)]+\)/ && $0 !~ /^\* [^:]+:: /) { bad++; print "malformed: " $0 }
	}
	END { printf "menu header: %s; entries: %d; malformed: %d\n", (menu ? "yes" : "NO"), entries, bad }
' dir
# Compare with the dir file the image already has (written by the GNU
# install-info in Phase 0 and, in the removal image, rebuilt with texforge's).
# Entries are compared by name and target; wrapping and padding of the
# description differ between the two programs.
keys() { sed -n 's/^\(\* [^:]*:\) *\(([^)]*)[^.]*\)\..*/\1 \2/p' "$1" | sort; }
keys /usr/share/info/dir >/tmp/dir.image
keys dir >/tmp/dir.new
echo "entries in the image's /usr/share/info/dir: $(wc -l </tmp/dir.image)"
echo "entries in the newly built dir: $(wc -l </tmp/dir.new)"
echo "entries only in the image's dir: $(comm -23 /tmp/dir.image /tmp/dir.new | wc -l)"
echo "entries only in the newly built dir: $(comm -13 /tmp/dir.image /tmp/dir.new | wc -l)"
comm -3 /tmp/dir.image /tmp/dir.new | head -n 10
echo "dir starts with:"
head -n 8 dir
echo "\$ install-info --delete flex.info dir; entry count"
install-info --delete flex.info dir
grep -c '^\* ' dir
install-info flex.info dir
grep -c '^\* ' dir
echo "duplicate registration is a no-op?"
install-info flex.info dir 2>&1
grep -c '^\* ' dir
echo "\$ install-info --dir-file=/tmp/info/dir2 --info-dir ..."
install-info --info-dir=/tmp/info /tmp/info/flex.info; echo "exit status: $?"
if [ -x /usr/bin/info ]; then
	echo "GNU info reads the dir file:"
	/usr/bin/info --file=/tmp/info/dir --output=- 2>&1 | head -n 12
fi
echo
echo "entries in the image's own /usr/share/info/dir: $(grep -c '^\* ' /usr/share/info/dir)"
done_sect info

# ---- removal pass only
if [ "$PASS" = removal ]; then
	sect removal
	/phase1/check-removal.sh
	done_sect removal
fi
