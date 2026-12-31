#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Compare the Phase 5 shadow and removal verification passes written by
# scripts/phase5/run-pass.sh.
#
#   compare-passes.sh OUTDIR
#
# Verifies:
#   1. Image checks (check-image.sh, check-removal.sh, phase4-check-image.sh)
#      exited 0.
#   2. Every package phase (including check) exited 0 in both passes.
#   3. Zero GNU tripwire hits occurred in phase5-shadow.
#   4. Zero ELF files in DESTDIR carry DT_NEEDED on libstdc++ or libgcc_s.
#   5. Installed file lists and SHA-256 digests match between phase5-shadow
#      and phase5 (removal).
set -eu

[ $# -eq 1 ] || { echo "usage: compare-passes.sh OUTDIR" >&2; exit 2; }
o=$1
bad=0

pkgs="lovelibc repoc curio credere plugd oksh texforge msgc mandoc \
byacc om4 flex samurai slibtool bmake libelf \
xz p2-bzip2-patched libffi libarchive curl cxx-cmake"

echo "== Image and removal checks"
for ps in shadow removal; do
	sf="$o/$ps/status.txt"
	[ -f "$sf" ] || { echo "FAIL: missing $sf"; bad=1; continue; }
	for chk in image-checks removal-check phase4-image-checks; do
		case "$ps:$chk" in shadow:removal-check|shadow:phase4-image-checks) continue ;; esac
		line=$(grep "^$chk exit " "$sf" | tail -n 1 || :)
		if [ "$line" = "$chk exit 0" ]; then
			echo "ok: $ps $line"
		else
			echo "FAIL: $ps ${line:-missing $chk}"
			bad=1
		fi
	done
done

echo
echo "== Per-package build, check, tripwire and ABI summary"
total_trips=0
for p in $pkgs; do
	for ps in shadow removal; do
		d="$o/$ps/$p"
		[ -d "$d" ] || { echo "FAIL: missing $d"; bad=1; continue; }
		st=$(cat "$d/$p.status" 2>/dev/null || echo 1)
		trips=0
		if [ -f "$d/$p.gnu-tripwire.log" ]; then
			trips=$(wc -l <"$d/$p.gnu-tripwire.log" | tr -d ' ')
		fi
		total_trips=$((total_trips + trips))
		nf=0
		[ -f "$d/$p.files" ] && nf=$(wc -l <"$d/$p.files" | tr -d ' ')
		abi=$(grep '^abi_bad=' "$d/$p.abi.txt" 2>/dev/null || echo "abi_bad=?")
		phases_str=
		for rcf in "$d/$p".*.rc; do
			[ -f "$rcf" ] || continue
			pn=${rcf##*/"$p".}
			pn=${pn%.rc}
			rv=$(cat "$rcf")
			phases_str="$phases_str $pn=$rv"
			[ "$rv" = 0 ] || { echo "FAIL: $p ($ps) phase $pn exited $rv"; bad=1; }
		done
		printf '%-18s %-8s status=%s trips=%s files=%s %s phases:%s\n' \
			"$p" "$ps" "$st" "$trips" "$nf" "$abi" "$phases_str"
		[ "$st" = 0 ] || { echo "FAIL: $p ($ps) status=$st"; bad=1; }
		[ "$trips" = 0 ] || {
			echo "FAIL: $p ($ps) triggered $trips GNU tripwire calls:"
			head -n 10 "$d/$p.gnu-tripwire.log" | sed 's/^/    /'
			bad=1
		}
		[ "$abi" = "abi_bad=0" ] || { echo "FAIL: $p ($ps) ABI check failed ($abi)"; bad=1; }
	done
done
echo "total GNU tripwire hits across shadow pass: $total_trips"

echo
echo "== Installed file and SHA-256 digest equality (shadow vs removal)"
for p in $pkgs; do
	fs="$o/shadow/$p/$p.files"
	fr="$o/removal/$p/$p.files"
	hs="$o/shadow/$p/$p.hashes"
	hr="$o/removal/$p/$p.hashes"
	[ -f "$fs" ] && [ -f "$fr" ] || continue
	if ! cmp -s "$fs" "$fr"; then
		echo "FAIL: $p file list differs between shadow and removal"
		diff -u "$fs" "$fr" | head -n 20
		bad=1
		continue
	fi
	if cmp -s "$hs" "$hr"; then
		echo "ok: $p shadow == removal ($(wc -l <"$hs" | tr -d ' ') entries)"
	else
		echo "FAIL: $p SHA-256 digests differ between shadow and removal:"
		diff -u "$hs" "$hr" | head -n 20
		bad=1
	fi
done

echo
if [ "$bad" -eq 0 ]; then
	echo "summary: OK (all Phase 5 checks passed)"
else
	echo "summary: FAILURES"
fi
exit "$bad"
