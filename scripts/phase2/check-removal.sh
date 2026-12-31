#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Show that nothing in the image still refers to the removed GNU components,
# and that the replacements answer under the old names.  Run in a container of
# the removal image (see run-pass.sh).
set -u

names='tar rmt gzip gunzip zcat uncompress zgrep zegrep zfgrep zdiff zcmp zless zmore znew zforce gzexe
bzdiff bzcmp bzgrep bzegrep bzfgrep bzmore bzless xzdiff xzcmp xzgrep xzegrep xzfgrep xzmore xzless
lzdiff lzcmp lzgrep lzegrep lzfgrep lzmore lzless diff diff3 sdiff cmp patch'
keep='bzip2 bunzip2 bzcat bzip2recover xz unxz xzcat lzma unlzma lzcat xzdec lzmadec lzmainfo'

echo "== PATH lookups"
for n in $names $keep; do
	p=$(command -v "$n" 2>/dev/null || echo -)
	printf '%-12s %s\n' "$n" "$p"
done | awk '{ print } $2 != "-" && $2 !~ /^\/opt\/curve\// && !($1 ~ /^(bzip2|bunzip2|bzcat|bzip2recover|xz|unxz|xzcat|lzma|unlzma|lzcat|xzdec|lzmadec|lzmainfo)$/) { odd++ } END { print "removed names resolving outside /opt/curve/bin: " odd + 0 }'

echo
echo "== files named after removed programs outside /opt/curve (the compat links are expected)"
for n in $names; do
	find /usr /etc /var /opt /bin /sbin /lib -xdev -name "$n" \( -type f -o -type l \) 2>/dev/null
done | grep -v '^/opt/curve/' | sort -u | while IFS= read -r f; do
	if [ -L "$f" ]; then printf '%s -> %s\n' "$f" "$(readlink "$f")"; else echo "$f"; fi
done
echo "(end)"

echo
echo "== leftover package directories"
for p in /usr/share/doc/tar-* /usr/share/doc/gzip-* /usr/share/doc/diffutils-* /usr/share/doc/patch-* /usr/libexec/rmt \
	/usr/share/info/tar.info* /usr/share/info/gzip.info* /usr/share/info/diffutils.info*; do
	[ -e "$p" ] && echo "$p"
done
echo "(end)"

echo
echo "== GNU message catalogs left behind"
find /usr/share/locale -name 'tar.mo' -o -name 'gzip.mo' -o -name 'diffutils.mo' -o -name 'patch.mo' 2>/dev/null | head
echo "(end)"

echo
echo "== dangling symlinks"
find / -xdev -xtype l 2>/dev/null | grep -v '^/proc' | sort
echo "(end)"

echo
echo "== every ELF file resolves its libraries"
fails=0
for f in /usr/bin/* /usr/sbin/* /opt/curve/bin/*; do
	[ -f "$f" ] && [ -x "$f" ] || continue
	case $(head -c 4 "$f" 2>/dev/null) in
	"$(printf '\177ELF')") ;;
	*) continue ;;
	esac
	if ldd "$f" 2>&1 | grep -q 'not found'; then
		echo "missing library: $f"; ldd "$f" 2>&1 | grep 'not found'
		fails=$((fails + 1))
	fi
done
echo "binaries with missing libraries: $fails"

echo
echo "== libraries the replacements link"
for f in bsdtar bsdcpio bsdcat bsdunzip gzip diff diff3 sdiff cmp patch xz bzip2; do
	printf '%s: ' "$f"; ldd "$(command -v $f)" | awk '{print $1}' | grep -v -E 'linux-vdso|ld-linux' | tr '\n' ' '; echo
done
echo "libacl/libattr linked anywhere in /opt/curve/bin or libarchive: $(for f in /opt/curve/bin/* /usr/lib/libarchive.so.13; do [ -f "$f" ] && ldd "$f" 2>/dev/null; done | grep -c -E 'libacl|libattr')"

echo
echo "== text files that name a removed program by absolute path (the Perl modules look the tools up in PATH when they run)"
grep -rIlE -- '(/usr)?/s?bin/(tar|gzip|gunzip|zcat|diff|diff3|sdiff|cmp|patch)([^A-Za-z0-9_.+-]|$)' \
	/usr/bin /usr/sbin /usr/libexec /usr/lib /etc /usr/share/aclocal /usr/share/automake-1.18 /usr/share/autoconf /usr/share/libtool 2>/dev/null | sort -u
echo "(end)"

echo
echo "== smoke tests"
tmp=$(mktemp -d); cd "$tmp" || exit 1
mkdir d; echo hello >d/f
tar -cf a.tar d && tar -tf a.tar >/dev/null && echo "tar create/list: ok"
tar -czf a.tgz d && gzip -t a.tgz && tar -tzf a.tgz >/dev/null && echo "tar -z, gzip -t: ok"
tar -cJf a.txz d && xz -t a.txz && tar -xJf a.txz && echo "tar -J, xz: ok"
tar -cjf a.tbz d && bzip2 -t a.tbz && tar -xjf a.tbz && echo "tar -j, bzip2: ok"
echo hello | gzip -n | zcat | grep -q hello && echo "gzip | zcat: ok"
printf 'a\nb\n' >x; printf 'a\nc\n' >y; diff -u x y >p; patch -s x <p && cmp -s x y && echo "diff | patch | cmp: ok"
printf 'a\nb\nc\n' >m; printf 'a\nB\nc\n' >l; printf 'a\nb\nC\n' >r; diff3 -m l m r >/dev/null; echo "diff3 -m rc=$?"
sdiff x y >/dev/null; echo "sdiff rc=$?"
echo hello | gzip -c >z.gz; zgrep -q hello z.gz && echo "zgrep: ok"
zdiff z.gz z.gz && echo "zdiff: ok"
cd / && rm -rf "$tmp"
echo
echo "== versions"
for t in 'bsdtar --version' 'gzip --version' 'diff --version' 'patch --version' 'xz --version' 'bzip2 --version'; do $t 2>&1 | head -1; done
