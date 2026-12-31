#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Reproducers for the differences between msgc's msgfmt and GNU msgfmt, and
# for curio's multicall name, found during Phase 1 verification.  Runs in a
# container of the shadow image (both msgfmt programs are present) with no
# arguments and prints, for each case, the command, the GNU result and the
# msgc result.
set -u

gnu=/usr/bin/msgfmt
new=/opt/curve/bin/msgfmt
d=$(mktemp -d)
cd "$d" || exit 1

run() {
	# run LABEL PROGRAM ARGS...: show status and the first lines of stderr
	label=$1; prog=$2; shift 2
	rc=0
	"$prog" "$@" >out.txt 2>err.txt || rc=$?
	printf '  %-5s exit %s' "$label" "$rc"
	if [ -s err.txt ]; then
		printf '; stderr: %s' "$(head -n 2 err.txt | tr '\n' '|')"
	fi
	printf '\n'
}

hdr='msgid ""
msgstr ""
"Project-Id-Version: demo 1.0\n"
"PO-Revision-Date: 2020-01-01 00:00+0000\n"
"Last-Translator: A Translator <a@example.org>\n"
"Language-Team: German <de@example.org>\n"
"Language: de\n"
"MIME-Version: 1.0\n"
"Content-Type: text/plain; charset=UTF-8\n"
"Content-Transfer-Encoding: 8bit\n"
'

echo "R1 POT-Creation-Date line is kept in the catalog"
{ printf '%s' "$hdr"; printf '"POT-Creation-Date: 2020-01-01 00:00+0000\\n"\n\nmsgid "a"\nmsgstr "b"\n'; } >r1.po
"$gnu" -o r1.gnu.mo r1.po
"$new" -o r1.msgc.mo r1.po
echo "  GNU header in the catalog:  $(strings -a r1.gnu.mo | grep -c POT-Creation-Date) POT-Creation-Date lines"
echo "  msgc header in the catalog: $(strings -a r1.msgc.mo | grep -c POT-Creation-Date) POT-Creation-Date lines"
echo "  cmp: $(cmp r1.gnu.mo r1.msgc.mo 2>&1 | head -n 1)"

echo "R2 <PRI...> macros are not expanded"
{ printf '%s' "$hdr"; printf '\n#, c-format\nmsgid "n=%%<PRIu32>"\nmsgstr "N=%%<PRIu32>"\n\n#, c-format\nmsgid "m=%%<PRIuMAX>"\nmsgstr "M=%%<PRIuMAX>"\n'; } >r2.po
"$gnu" -o r2.gnu.mo r2.po
"$new" -o r2.msgc.mo r2.po
echo "  GNU message ids:  $("$gnu" --version >/dev/null; /usr/bin/msgunfmt r2.gnu.mo | grep '^msgid' | tr '\n' ' ')"
echo "  msgc message ids: $(/usr/bin/msgunfmt r2.msgc.mo | grep '^msgid' | tr '\n' ' ')"

echo "R3 a Big5 character whose second byte is 0x5C (backslash) is read as an escape"
{ printf '%s' "$hdr" | sed 's/charset=UTF-8/charset=BIG5/'; printf '\nmsgid "success"\nmsgstr "\245\134"\n'; } >r3.po
run GNU "$gnu" -o r3.mo r3.po
run msgc "$new" -o r3.mo r3.po
{ printf '%s' "$hdr" | sed 's/charset=UTF-8/charset=BIG5/'; printf '\nmsgid "success"\nmsgstr "ok"\n\n#~ msgid "old"\n#~ msgstr "\245\134"\n'; } >r3b.po
run GNU "$gnu" -o r3b.mo r3b.po
run msgc "$new" -o r3b.mo r3b.po

echo "R4 -c: plural entry without Plural-Forms in the header, entry untranslated or fuzzy"
{ printf '%s' "$hdr"; printf '\n#, fuzzy\nmsgid "one"\nmsgid_plural "many"\nmsgstr[0] "x"\nmsgstr[1] "y"\n'; } >r4.po
run GNU "$gnu" -c -o r4.mo r4.po
run msgc "$new" -c -o r4.mo r4.po
{ printf '%s' "$hdr"; printf '\nmsgid "one"\nmsgid_plural "many"\nmsgstr[0] ""\nmsgstr[1] ""\n'; } >r4b.po
run GNU "$gnu" -c -o r4b.mo r4b.po
run msgc "$new" -c -o r4b.mo r4b.po

echo "R5 -c: format types other than c-format are not checked (documented gap)"
# shellcheck disable=SC2016 # the $ signs are PO text, not expansions
{ printf '%s' "$hdr"; printf '\n#, gcc-internal-format\nmsgid "limit %%u at %%C"\nmsgstr "at %%2$C (max %%1$u)"\n'; } >r5.po
run GNU "$gnu" -c -o r5.mo r5.po
run msgc "$new" -c -o r5.mo r5.po

echo "R6 curio does not answer to its own name"
run which which sh
run curio curio which sh
run curio-link /opt/curve/bin/which --version

rm -rf "$d"
