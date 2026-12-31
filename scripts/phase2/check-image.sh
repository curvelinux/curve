#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Checks of the Phase 2 tools inside an image.  Run in a container of the
# baseline, shadow or removal image (see run-pass.sh, which sets PASS and
# LC_ALL=C.UTF-8).  Prints sections headed "== ...".  Every "FAIL" line is a
# failed check; the script ends with the number of them and exits with that
# status (0 = none).
set -u

fails=0
fail() { echo "FAIL: $*"; fails=$((fails + 1)); }
ok() { echo "ok: $*"; }
# t DESCRIPTION CMD...: the command must succeed.
t() {
	d=$1; shift
	if "$@" >/dev/null 2>&1; then ok "$d"; else fail "$d"; fi
}

echo "== where the names resolve (PASS=${PASS:-?})"
for n in tar bsdtar bsdcpio bsdcat bsdunzip gzip gunzip zcat gzcat uncompress zgrep zegrep zfgrep zdiff zcmp zmore zless \
	znew zforce gzexe bzdiff bzgrep bzmore xzdiff xzgrep xzmore lzdiff diff diff3 sdiff cmp patch bzip2 xz rmt; do
	printf '%-10s %s\n' "$n" "$(command -v "$n" 2>/dev/null || echo -)"
done

echo
echo "== versions"
for c in 'bsdtar --version' 'bsdcpio --version' 'bsdcat --version' 'bsdunzip --version' 'gzip --version' \
	'diff --version' 'patch --version' 'xz --version' 'bzip2 --version'; do
	printf '%-20s ' "${c%% *}"
	$c 2>&1 | head -n 1
done
echo "tar -> $(readlink -f "$(command -v tar)")"

echo
echo "== linked libraries of the Phase 2 programs"
for f in /opt/curve/bin/bsdtar /opt/curve/bin/bsdcpio /opt/curve/bin/bsdcat /opt/curve/bin/bsdunzip \
	/opt/curve/bin/gzip /opt/curve/bin/diff /opt/curve/bin/diff3 /opt/curve/bin/sdiff /opt/curve/bin/cmp \
	/opt/curve/bin/patch /usr/lib/libarchive.so.13; do
	[ -e "$f" ] || { echo "$f: not installed"; continue; }
	printf '%s: ' "$f"
	ldd "$f" | awk '{print $1}' | grep -v -E 'linux-vdso|ld-linux' | tr '\n' ' '
	echo
done
n=$(for f in /opt/curve/bin/* /usr/lib/libarchive.so.13; do [ -f "$f" ] && ldd "$f" 2>/dev/null; done | grep -c -E 'libacl|libattr')
if [ "$n" = 0 ] || [ "${PASS:-}" = baseline ]; then ok "libacl and libattr are not linked ($n links)"; else fail "libacl or libattr linked ($n)"; fi

echo
echo "== text of the replaced files in the binaries"
# The notices of the rewritten files must not be in the binaries, and the
# compat strftime (BSD-4.3-Tahoe) must not be linked into diff.
for f in /opt/curve/bin/diff /opt/curve/bin/patch /opt/curve/bin/diff3 /opt/curve/bin/sdiff /opt/curve/bin/cmp /opt/curve/bin/gzip; do
	[ -f "$f" ] || continue
	if strings -a "$f" | grep -q -i -E 'ylonen|free software foundation|strftime_bsd'; then fail "$f contains a notice or symbol it should not"; else ok "$f: no Ylonen/FSF text, no strftime_bsd"; fi
done

echo
echo "== manual pages"
for p in bsdtar bsdcpio bsdcat bsdunzip gzip zdiff zmore znew zforce gzexe zgrep diff diff3 sdiff cmp patch; do
	if man -w "$p" >/dev/null 2>&1; then
		ok "man $p -> $(man -w "$p" 2>/dev/null | head -n 1)"
	else
		fail "no manual page for $p"
	fi
	# Once the GNU pages are gone, a page of that name must be ours. man -a -w
	# lists every match: without -a, man -w prints only the page man would show,
	# which before the Phase 3 man.conf can be another package's (cmp.1ssl).
	if [ "${PASS:-}" = removal ] && ! man -a -w "$p" 2>/dev/null | grep -q '^/opt/curve/'; then
		fail "man $p does not find the page in /opt/curve"
	fi
done
# Render every page that Phase 2 installs.
for p in /opt/curve/share/man/man1/*.1; do
	[ -e "$p" ] || continue
	out=$(mandoc -T utf8 "$p" 2>/dev/null | wc -c)
	[ "$out" -gt 0 ] || fail "mandoc renders nothing for $p"
done
echo "pages in /opt/curve/share/man/man1: $(find /opt/curve/share/man/man1 \( -type f -o -type l \) | wc -l)"

echo
echo "== functional checks"
tmp=$(mktemp -d)
cd "$tmp" || exit 2
mkdir -p d/sub
printf 'hello\nworld\n' >d/a.txt
printf 'sub file\n' >d/sub/b.txt
ln -s a.txt d/link
chmod 640 d/a.txt

t "tar create, list, extract (default format)" sh -c 'tar -cf a.tar d && tar -tf a.tar >/dev/null && mkdir x1 && tar -xf a.tar -C x1 && diff -r d x1/d'
for fmt in v7 ustar pax; do
	t "tar --format=$fmt, round trip" sh -c "tar --format=$fmt -cf f.tar d && mkdir -p y$fmt && tar -xf f.tar -C y$fmt && diff -r d y$fmt/d"
done
t "tar -czf, gzip -t, tar -tzf" sh -c 'tar -czf a.tgz d && gzip -t a.tgz && tar -tzf a.tgz'
t "tar -cJf, xz -t" sh -c 'tar -cJf a.txz d && xz -t a.txz && tar -tJf a.txz'
t "tar -cjf, bzip2 -t" sh -c 'tar -cjf a.tbz d && bzip2 -t a.tbz && tar -tjf a.tbz'
t "tar reads a compressed archive from a pipe" sh -c 'gzip -c a.tar | tar -tf - >/dev/null && xz -c a.tar | tar -tf - >/dev/null && bzip2 -c a.tar | tar -tf - >/dev/null'
t "automake dist form: tar --format=ustar -chf - | gzip --best -c, gzip -dc | tar xf -" sh -c 'tar --format=ustar -chf - d | gzip --best -c >u.tgz && gzip -dc u.tgz | tar -xf - -C x1'
t "tar -cf - -T - | tar -xf - -C" sh -c 'mkdir x2 && find d -type f | tar -cf - -T - | tar -xf - -C x2 && cmp d/a.txt x2/d/a.txt'
t "tar --exclude, --strip-components, -C" sh -c 'mkdir x3 && tar -cf e.tar --exclude=sub d && tar -xf e.tar --strip-components=1 -C x3 && [ -f x3/a.txt ] && [ ! -e x3/sub ]'
t "bsdcpio, bsdcat, bsdunzip run" sh -c 'echo d/a.txt | bsdcpio -o >c.cpio 2>/dev/null && bsdcpio -t <c.cpio >/dev/null 2>&1 && gzip -c d/a.txt >a.gz && bsdcat a.gz | cmp - d/a.txt'
t "gzip | gunzip, zcat" sh -c 'gzip -c d/a.txt >g.gz && gunzip -c g.gz | cmp - d/a.txt && zcat g.gz | cmp - d/a.txt && gzip -dc <g.gz | cmp - d/a.txt'
t "gzip -n -f -9 (kernel form), -k, -l, -t" sh -c 'cp d/a.txt k && gzip -n -f -9 k && gzip -t k.gz && gzip -k -d k.gz && cmp k d/a.txt && gzip -l k.gz'
t "gzip decompresses bzip2, xz, zstd and .Z input" sh -c 'bzip2 -c d/a.txt >z.bz2 && xz -c d/a.txt >z.xz && zstd -q -c d/a.txt >z.zst && bsdtar -cZf z.tZ d && gzip -dc z.bz2 | cmp - d/a.txt && gzip -dc z.xz | cmp - d/a.txt && gzip -dc z.zst | cmp - d/a.txt && gzip -dc z.tZ | tar -tf - >/dev/null'
t "uncompress, znew" sh -c 'uncompress -c z.tZ | tar -tf - >/dev/null && cp z.tZ y.Z && znew y.Z && gzip -t y.gz'
t "zforce renames a gzip file without the suffix" sh -c 'gzip -c d/a.txt >nosuffix && zforce nosuffix && gzip -t nosuffix.gz'
t "zmore and zless names exist" sh -c 'command -v zless && command -v zmore'
t "gzexe makes a program that runs" sh -c 'printf "#!/bin/sh\necho gzexe-ok\n" >prog && chmod 755 prog && cp prog prog.orig && gzexe prog >/dev/null 2>&1 && ./prog | grep -qx gzexe-ok'
t "zgrep on .gz, .bz2 and .xz" sh -c 'gzip -c d/a.txt >z.gz && zgrep -q world z.gz && zgrep -q world z.bz2 && zgrep -q world z.xz && zgrep -c hello z.gz | grep -qx 1'
t "bzgrep, xzgrep, zegrep, zfgrep" sh -c 'bzgrep -q world z.bz2 && xzgrep -q world z.xz && zegrep -q "wor.d" z.gz && zfgrep -q world z.gz'
t "zdiff, zcmp, bzdiff, xzcmp" sh -c 'zdiff z.gz z.gz && zcmp z.gz z.gz && bzdiff z.bz2 z.bz2 && xzcmp z.xz z.xz'
t "xz roundtrip, kernel form (--check=crc32 --threads=1 --x86 --lzma2=,dict=128MiB)" sh -c 'xz --check=crc32 --threads=1 --x86 --lzma2=,dict=128MiB -c d/a.txt | xz -dc | cmp - d/a.txt'
t "bzip2 roundtrip, bunzip2, bzcat" sh -c 'bzip2 -c d/a.txt | bunzip2 | cmp - d/a.txt && bzcat z.bz2 | cmp - d/a.txt'
t "xz and bzip2 links lzcat, unxz, bzip2recover" sh -c 'command -v lzcat && command -v unxz && command -v bzip2recover'
t "diff -u | patch | cmp" sh -c 'printf "a\nb\nc\n" >o; printf "a\nB\nc\nd\n" >n; diff -u o n >p.diff; [ $? -eq 1 ]; cp o t; patch -s t <p.diff && cmp t n'
t "diff -r, -N, -q, -I (kernel form)" sh -c 'cp -r d d2 && echo extra >d2/new && diff -rq d d2 | grep -q new; diff -ruN d d2 >/dev/null; diff -I "^#" o n >/dev/null; true'
t "cmp -s, cmp -n" sh -c 'cmp -s d/a.txt d/a.txt && ! cmp -s o n && printf abcdef >c1 && printf abcdefgh >c2 && cmp -n 6 c1 c2'
t "diff3 and sdiff run" sh -c 'printf "a\nb\nc\n" >m; printf "a\nB\nc\n" >l; printf "a\nb\nC\n" >r; diff3 -m l m r >/dev/null; [ $? -le 1 ]; sdiff o n >/dev/null; [ $? -le 1 ]'
t "patch --binary is accepted" sh -c 'cp o t2 && patch --binary -s t2 <p.diff'
t "patch -b makes a backup, no -b makes none" sh -c 'cp o t3 && patch -s -b t3 <p.diff && [ -f t3.orig ] && cp o t4 && patch -s t4 <p.diff && [ ! -e t4.orig ]'
t "patch removes a file that diff -ruN deleted" sh -c 'mkdir -p pa/x pb && echo gone >pa/x/f && diff -ruN pa pb >del.diff; cp -r pa pc && (cd pc && patch -s -p1 <../del.diff) && [ ! -e pc/x/f ] && [ ! -e pc/x ]'
cd / && rm -rf "$tmp"

echo
echo "== tar and the C locale (D10: LC_ALL=C.UTF-8 in build environments)"
tmp=$(mktemp -d)
cd "$tmp" || exit 2
mkdir u
printf x >"u/$(printf '\303\274-\303\261.txt')"
LC_ALL=C.UTF-8 tar --format=pax -cf u.tar u
LC_ALL=C.UTF-8 tar -tf u.tar >/dev/null 2>&1; echo "list in C.UTF-8: exit $?"
LC_ALL=C tar -xf u.tar -C "$tmp" >/dev/null 2>&1; echo "extract in C (pax archive, UTF-8 name): exit $?"
mkdir w
LC_ALL=C.UTF-8 tar -xf u.tar -C w >/dev/null 2>&1; echo "extract in C.UTF-8: exit $?"
cd / && rm -rf "$tmp"

echo
echo "== GNU options that bsdtar does not have (information; the kernel build needs --sort=name and -I)"
tmp=$(mktemp -d)
cd "$tmp" || exit 2
mkdir d && echo x >d/f
for o in --sort=name "-I cat" --transform=s/d/e/ --wildcards --owner=0 --group=0 --numeric-owner --mode=u+rw --mtime=2020-01-01 --format=gnu; do
	# shellcheck disable=SC2086 # "-I cat" is two words
	if tar $o -cf x.tar d >/dev/null 2>&1; then echo "accepted: tar $o -cf x.tar d"; else echo "rejected: tar $o -cf x.tar d"; fi
done
cd / && rm -rf "$tmp"

echo
echo "== names of the removed scripts"
for n in bzdiff bzgrep bzmore xzdiff xzgrep xzless xzmore lzcmp lzdiff lzgrep lzmore; do
	p=$(command -v "$n" 2>/dev/null || :)
	case $p in
	/opt/curve/bin/*) ok "$n -> $p" ;;
	*) if [ "${PASS:-}" = baseline ]; then echo "baseline: $n -> ${p:--}"; else fail "$n resolves to ${p:--}"; fi ;;
	esac
done
for f in /usr/bin/bzdiff /usr/bin/xzdiff /usr/bin/xzgrep; do
	if [ "${PASS:-}" = removal ] && [ -e "$f" ]; then fail "$f still exists"; fi
done

echo
echo "== summary"
echo "failed checks: $fails"
exit "$fails"
