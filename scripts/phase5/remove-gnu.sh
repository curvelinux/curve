#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Remove the 13 copyleft build-system and compiler packages replaced in Phase 5
# (bison, remaining gettext libraries/headers, GNU m4, C++ ninja, GNU libtool,
# GNU make, elfutils libelf, GNU binutils, GCC, gmp, mpfr, mpc and gperf),
# remove unused C++ libncurses++w (which linked libstdc++), install the
# canonical /usr/bin and /usr/lib compatibility links from /stage-links, drop
# the temporary /opt/curve/bin shadow links, and rebuild ldconfig, Info dir
# and mandoc's man database (ADR 0012, ADR 0023, ADR 0024, ADR 0042, ADR 0043).
set -eu

M=/phase5/manifests
SL=/stage-links
KEEP=$SL/.core-phase5.files

PACKAGES="bison gettext m4 ninja libtool make libelf binutils gcc gmp mpfr mpc gperf"

protected_dir() {
	case $1 in
	/|/usr|/usr/bin|/usr/sbin|/usr/lib|/usr/libexec|/usr/include|/usr/share|/etc|/var|/var/cache|/var/lib|/opt|/bin|/sbin|/lib|/lib64) return 0 ;;
	/usr/lib/pkgconfig|/usr/share/pkgconfig|/usr/share/aclocal|/usr/share/gdb|/usr/share/gdb/auto-load|/usr/share/gdb/auto-load/usr|/usr/share/gdb/auto-load/usr/lib) return 0 ;;
	/usr/share/man|/usr/share/info|/usr/share/doc|/usr/share/locale) return 0 ;;
	/usr/share/man/man[0-9n]|/usr/share/man/man[0-9]*|/usr/share/man/mann) return 0 ;;
	/usr/share/locale/*|/usr/share/man/??|/usr/share/man/??_*) return 0 ;;
	/usr/share/bash-completion|/usr/share/bash-completion/completions|/usr/share/zsh|/usr/share/zsh/site-functions) return 0 ;;
	esac
	return 1
}

is_kept_file() {
	case $1 in
	/usr/share/info/dir) return 0 ;;
	# glibc's own libintl.h and msgc's tools stay untouched:
	/usr/include/libintl.h|/usr/bin/gettext|/usr/bin/msgfmt|/usr/bin/msgmerge|/usr/bin/xgettext) return 0 ;;
	esac
	grep -qxF -- "$1" "$KEEP"
}

[ -f "$KEEP" ] || { echo "remove-gnu: missing $KEEP" >&2; exit 1; }

for pkg in $PACKAGES; do
	mf="$M/$pkg.files"
	[ -f "$mf" ] || { echo "remove-gnu: missing manifest $mf" >&2; exit 1; }
	n=0
	while IFS= read -r p; do
		case $p in ''|"d "*) continue ;; esac
		if is_kept_file "$p"; then
			# Still remove if it is currently located in /stage-links (meaning
			# the file in /usr is the old GNU binary waiting to be replaced).
			if [ -e "$SL$p" ] || [ -L "$SL$p" ]; then
				rm -f -- "$p"
				n=$((n + 1))
			fi
			continue
		fi
		if [ -e "$p" ] || [ -L "$p" ]; then
			rm -f -- "$p"
			n=$((n + 1))
		fi
	done <"$mf"
	echo "$pkg: removed $n files"
done

# Remove directories owned by the 13 removed packages if now empty.
for pkg in $PACKAGES; do
	sed -n 's/^d //p' "$M/$pkg.files" | sort -r | while IFS= read -r d; do
		protected_dir "$d" && continue
		rmdir -- "$d" 2>/dev/null || :
	done
done

# Remove unused C++ ncurses binding library (links removed libstdc++.so.6),
# separate LFS Chapter 8 .dbg symbol files for removed GCC runtime libraries,
# and stale LTO/gcc empty directories if left behind.
rm -f /usr/lib/libncurses++w.so* /usr/lib/pkgconfig/ncurses++w.pc
rm -f \
	/usr/lib/libstdc++.so*.dbg \
	/usr/lib/libatomic.so*.dbg \
	/usr/lib/libquadmath.so*.dbg \
	/usr/lib/libitm.so*.dbg \
	/usr/lib/libgomp.so*.dbg \
	/usr/lib/libgcc_s.so*.dbg
rm -rf /usr/lib/bfd-plugins /usr/lib/gcc /usr/libexec/gcc /usr/x86_64-pc-linux-gnu

# Install canonical /usr/bin and /usr/lib compatibility links/wrappers.
rm -f "$KEEP"
cp -a "$SL/." /

# Drop the temporary /opt/curve/bin shadow links now that /usr/bin holds them.
for s in cc gcc c++ g++ cpp as c99 ld ar ranlib nm objcopy objdump strip \
	readelf addr2line c++filt strings size yacc m4 ninja libtool make; do
	rm -f "/opt/curve/bin/$s"
done

ldconfig

if [ -d /usr/share/info ]; then
	(
		cd /usr/share/info
		rm -f dir
		for f in *.info; do
			[ -f "$f" ] && install-info "$f" dir 2>/dev/null || :
		done
	)
fi

makewhatis /usr/share/man /opt/curve/share/man

mkdir -p /var/lib/curve-build
: >/var/lib/curve-build/phase5-gnu-removed
