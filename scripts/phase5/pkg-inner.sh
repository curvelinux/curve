#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Container side of scripts/phase5/run-pass.sh: build, test and DESTDIR-install
# one package under the Phase 5 build tools and self-hosted LLVM 23.1.7
# toolchain, verifying tool resolution, zero GNU tripwire hits in shadow,
# ABI cleanliness (no libstdc++ or libgcc_s DT_NEEDED), and installed file
# hashes between shadow and removal.
set -eu

: "${PKG:?}" "${PASS:?}" "${JOBS:?}"
WORK=/work
export WORK JOBS
export LC_ALL=C.UTF-8
export SOURCE_DATE_EPOCH=1767225600
out=/out
umask 022

recipe=
for d in /phase5/recipes /phase4/recipes /phase3/recipes /phase2/recipes /phase1/recipes; do
	if [ -f "$d/$PKG.sh" ]; then
		recipe=$d/$PKG.sh
		break
	fi
done
[ -n "$recipe" ] || { echo "no recipe for $PKG" >&2; exit 2; }
# shellcheck source=/dev/null
. "$recipe"
: "${src:?}" "${dir:?}" "${phases:?}"

mkdir -p "$WORK" "$WORK/dest"
case $src in
lfs)
	(cd /src-lfs && grep "  $tarball\$" md5sums | md5sum -c -) >"$out/$PKG.source.txt"
	bsdtar -xf "/src-lfs/$tarball" -C "$WORK"
	;;
stress)
	sha256sum "/src-stress/$tarball" >"$out/$PKG.source.txt"
	bsdtar -xf "/src-stress/$tarball" -C "$WORK"
	;;
p5dl)
	sha256sum "/src-p5/$tarball" >"$out/$PKG.source.txt"
	bsdtar -xf "/src-p5/$tarball" -C "$WORK"
	;;
synthetic)
	mkdir -p "$WORK/$dir"
	printf 'synthetic %s\n' "$PKG" >"$out/$PKG.source.txt"
	;;
*)
	echo "unknown src kind $src" >&2
	exit 2
	;;
esac

# Record active toolchain resolution.
{
	echo "pass $PASS"
	for cmd in sh cc gcc c++ g++ as ld ar ranlib nm strip yacc m4 flex make ninja libtool cmake; do
		p=$(command -v "$cmd" 2>/dev/null || echo -)
		printf '%s -> %s (%s)\n' "$cmd" "$p" "$(readlink -f "$p" 2>/dev/null || echo -)"
	done
} >"$out/$PKG.toolchain.txt"

TRIP_LOG=$out/$PKG.gnu-tripwire.log
export TRIP_LOG
: >"$TRIP_LOG"

if [ "$PASS" = shadow ]; then
	mkdir -p /opt/gnu-orig
	# Move unshadowed bison, gperf and GCC's internal runtime directory out of
	# default search paths so configure and Clang see the same toolchain
	# layout as removal, and point COMPILER_PATH at /opt/curve/bin so
	# clang -print-prog-name=ld resolves /opt/curve/bin/ld before /usr/bin/ld.
	export COMPILER_PATH=/opt/curve/bin
	if [ -d /usr/lib/gcc ]; then
		mv /usr/lib/gcc /opt/gnu-orig/lib-gcc
	fi
	for unsh in bison gperf; do
		if [ -e "/usr/bin/$unsh" ]; then
			mv "/usr/bin/$unsh" "/opt/gnu-orig/$unsh"
		fi
	done
	# Install compiled C tripwires over the shadowed /usr/bin GNU binaries.
	for t in gcc g++ ld ld.bfd as ar ranlib nm strip objcopy objdump readelf yacc m4 ninja libtool make; do
		if [ -f "/usr/bin/$t" ] && [ ! -L "/usr/bin/$t" ]; then
			mv "/usr/bin/$t" "/opt/gnu-orig/$t"
			/opt/curve/bin/cc -O2 \
				-DTOOL_NAME="\"$t\"" \
				-DORIG_PATH="\"/opt/gnu-orig/$t\"" \
				/phase5/tripwire.c -o "/usr/bin/$t"
			chmod 755 "/usr/bin/$t"
		fi
	done
elif [ "$PASS" = removal ]; then
	for gone in /usr/bin/bison /usr/bin/ld.bfd /usr/lib/gcc /usr/lib/libstdc++.so.6; do
		if [ -e "$gone" ] || [ -L "$gone" ]; then
			echo "removal: $gone still present" >&2
			exit 2
		fi
	done
fi

export CONFIG_SHELL=/bin/sh
export CFLAGS="${CFLAGS:--O2} -ffile-prefix-map=$WORK=."
export CXXFLAGS="${CXXFLAGS:--O2} -ffile-prefix-map=$WORK=."

fail=0
for phase in $phases; do
	cd "$WORK/$dir"
	echo "== [$PKG/$PASS] phase $phase" >&2
	rc=0
	if [ "$phase" = check ]; then
		timeout "${check_timeout:-1200}" sh -c ". '$recipe'; check" \
			>"$out/$PKG.$phase.out" 2>&1 || rc=$?
	else
		"$phase" >"$out/$PKG.$phase.out" 2>&1 || rc=$?
	fi
	echo "== [$PKG/$PASS] phase $phase exit $rc" >&2
	echo "$rc" >"$out/$PKG.$phase.rc"
	if [ "$rc" -ne 0 ]; then
		fail=$rc
		break
	fi
done

# Normalize deterministic archive timestamps on any installed .a files and
# verify zero libstdc++ / libgcc_s DT_NEEDED across /work/dest.
abi_bad=0
if [ -d "$WORK/dest" ]; then
	find "$WORK/dest" -type f -name '*.a' -exec ranlib -D {} + 2>/dev/null || true
	while IFS= read -r ef; do
		dyn=$(readelf -d "$ef" 2>/dev/null || true)
		[ -n "$dyn" ] || continue
		if printf '%s\n' "$dyn" | grep -E 'NEEDED.*(libstdc\+\+|libgcc_s)' >/dev/null; then
			printf 'FORBIDDEN_NEEDED %s\n' "$ef" >>"$out/$PKG.abi.txt"
			abi_bad=$((abi_bad + 1))
		fi
	done <<EOF
$(find "$WORK/dest" -type f 2>/dev/null | sort)
EOF
	printf 'abi_bad=%s\n' "$abi_bad" >>"$out/$PKG.abi.txt"
	[ "$abi_bad" -eq 0 ] || fail=1

	(cd "$WORK/dest" && find . \( -type f -o -type l \) | LC_ALL=C sort) >"$out/$PKG.files"
	python3 - "$WORK/dest" >"$out/$PKG.hashes" <<'PY'
import hashlib, os, sys
root = sys.argv[1]
rows = []
for d, _, fs in os.walk(root):
    for f in fs:
        p = os.path.join(d, f)
        rel = os.path.relpath(p, root)
        if os.path.islink(p):
            rows.append((rel, "L " + rel + " " + os.readlink(p)))
        else:
            with open(p, "rb") as fh:
                h = hashlib.sha256(fh.read()).hexdigest()
            rows.append((rel, h + " " + rel))
for _, line in sorted(rows):
    print(line)
PY
fi

echo "$fail" >"$out/$PKG.status"
exit "$fail"
