#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Show that nothing in the image still refers to the removed GNU components:
# lookups, leftover files, dangling symlinks, and text that names them.
# Run in a container of the removal image.
set -u

names='makeinfo texi2any install-info texindex texi2dvi texi2pdf pdftexi2dvi pod2texi infokey
msgfmt msgmerge xgettext msginit msgcat msgunfmt msgattrib msgcmp msgcomm msgconv msgen msgexec
msgfilter msggrep msguniq gettext ngettext envsubst recode-sr-latin gettextize autopoint
groff troff nroff tbl eqn neqn pic refer soelim preconv grotty grops gropdf
man apropos whatis manpath mandb lexgrog catman accessdb'

echo "== PATH lookups"
for n in $names info; do
	p=$(command -v "$n" 2>/dev/null || echo -)
	printf '%-16s %s\n' "$n" "$p"
done | awk '{ print } $2 != "-" && $2 !~ /^\/opt\/curve\// { odd++ } END { print "names resolving outside /opt/curve/bin: " odd + 0 }'

echo
echo "== files named after removed programs outside /opt/curve"
for n in $names info; do
	find /usr /etc /var /opt /bin /sbin /lib -xdev -name "$n" \( -type f -o -type l \) 2>/dev/null
done | grep -v '^/opt/curve/' | sort -u
echo "(end)"

echo
echo "== leftover package directories"
for p in /usr/share/groff /usr/lib/groff /usr/share/gettext* /usr/lib/gettext /usr/libexec/gettext \
	/usr/share/texinfo /usr/share/texi2any /usr/lib/texi2any /usr/lib/man-db /usr/libexec/man-db \
	/etc/man_db.conf /var/cache/man /usr/share/doc/groff-* /usr/share/doc/gettext-* \
	/usr/share/doc/man-db-* /usr/share/doc/texinfo*; do
	[ -e "$p" ] && echo "$p"
done
echo "(end)"

echo
echo "== dangling symlinks"
find / -xdev -xtype l 2>/dev/null | grep -v '^/proc' | sort
echo "(end)"

echo
echo "== shared libraries and headers that stay"
ls /usr/lib/libgettext* /usr/lib/libasprintf* /usr/lib/libtextstyle* /usr/lib/preloadable_libintl.so \
	/usr/include/gettext-po.h /usr/include/autosprintf.h /usr/include/textstyle.h 2>&1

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
		echo "missing library: $f"
		ldd "$f" 2>&1 | grep 'not found'
		fails=$((fails + 1))
	fi
done
echo "binaries with missing libraries: $fails"

echo
echo "== text files that name a removed program"
# Common words (man, pic, refer, tbl, eqn, info, gettext, whatis, apropos) are
# left out: they match prose and shell variables.  Phase 1 programs
# (makeinfo, install-info, msgfmt, msgmerge, xgettext, soelim) are listed
# separately because they still exist.
removed='texindex|texi2dvi|texi2pdf|pdftexi2dvi|pod2texi|infokey|msgattrib|msgcmp|msgcomm|msgconv|msgen|msgexec|msgfilter|msggrep|msguniq|ngettext|envsubst|recode-sr-latin|gettextize|autopoint|groff|troff|nroff|neqn|preconv|grotty|grops|gropdf|mandb|lexgrog|catman|accessdb|manpath'
for d in /usr/bin /usr/sbin /usr/libexec /usr/lib /etc /usr/share/aclocal /usr/share/pkgconfig /usr/share/automake-1.18 /usr/share/autoconf /usr/share/libtool; do
	[ -d "$d" ] && grep -rIlE -w -- "$removed" "$d" 2>/dev/null
done | sort -u >/tmp/refs.txt
echo "files naming a removed program: $(wc -l </tmp/refs.txt)"
while IFS= read -r f; do
	printf '%s: ' "$f"
	grep -ohE -w -- "$removed" "$f" 2>/dev/null | sort -u | paste -sd' ' -
done </tmp/refs.txt | head -n 100

echo
echo "== smoke tests of the scripts that name them"
tmp=$(mktemp -d)
printf '=head1 NAME\n\ndemo - a demo\n\n=cut\n' >"$tmp/demo.pod"
pod2man "$tmp/demo.pod" >/dev/null && echo "pod2man: ok"
pod2text "$tmp/demo.pod" >/dev/null && echo "pod2text: ok"
automake --version >/dev/null && echo "automake --version: ok"
autoreconf --version >/dev/null && echo "autoreconf --version: ok"
intltool-update --version >/dev/null 2>&1 && echo "intltool-update --version: ok"
rm -rf "$tmp"

echo
echo "== ELF files that execute a removed program by absolute path or name (strings)"
for f in /usr/bin/* /usr/sbin/* /usr/libexec/* /opt/curve/bin/*; do
	[ -f "$f" ] || continue
	if strings -a "$f" 2>/dev/null | grep -qE -w -- '(/usr/bin/|/bin/)?(groff|nroff|troff|makeinfo|msgfmt|xgettext|msgmerge|install-info|texi2any)'; then
		printf '%s: ' "$f"
		strings -a "$f" 2>/dev/null | grep -oE -w -- '(groff|nroff|troff|makeinfo|msgfmt|xgettext|msgmerge|install-info|texi2any)' | sort -u | paste -sd' ' -
	fi
done
echo "(end)"
