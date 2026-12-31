#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Stage the 15 verified Phase 5 core packages (repoc, byacc, om4, flex,
# samurai, slibtool, bmake, elftoolchain libelf, cmake, libunwind, libc++,
# compiler-rt, lld, clang, llvm) and rebuild transitional iproute2 6.16.0
# against elftoolchain libelf + Clang so /usr/sbin/ip drops ELFUTILS_1.0.
#
# Produces:
#   /stage-shadow   installed onto phase4 in the shadow stage (/opt/curve/bin
#                   holds links for colliding GNU names so /usr/bin GNU tools
#                   stay untouched during shadow verification)
#   /stage-links    the canonical /usr/bin and /usr/lib links/wrappers copied
#                   into / during the removal stage once GNU packages are gone,
#                   plus .core-phase5.files listing every Phase 5 owned path
set -eu

: "${JOBS:=8}"
SRC=/src
SFULL=/stage-full
SSHADOW=/stage-shadow
SLINKS=/stage-links
B=/build
export LC_ALL=C.UTF-8
umask 022

note() { printf '== %s\n' "$*"; }
die() { echo "phase5/build-tools: $*" >&2; exit 1; }

check_sha() {
	name=$1
	want=$(awk -v n="$name" '$0 !~ /^#/ && $1 == n { print $2 }' /phase5/sources.list)
	[ -n "$want" ] || die "$name is not in sources.list"
	[ -f "$SRC/$name" ] || die "missing $SRC/$name"
	got=$(sha256sum "$SRC/$name" | cut -d' ' -f1)
	[ "$got" = "$want" ] || die "$name digest $got, expected $want"
	printf '%s sha256 %s\n' "$name" "$got"
}

rm -rf "$SFULL" "$SSHADOW" "$SLINKS" "$B"
mkdir -p "$SFULL" "$SSHADOW" "$SLINKS" "$B"

note "verifying and extracting Phase 5 core packages into $SFULL"
grep -v '^#' /phase5/sources.list | while read -r name _ _; do
	[ -n "$name" ] || continue
	check_sha "$name"
	case $name in
	*.pkg.tar.zst)
		bsdtar -xpf "$SRC/$name" -C "$SFULL" --exclude '.[A-Z]*'
		;;
	esac
done

for req in \
	usr/bin/repoc \
	usr/bin/byacc \
	usr/bin/om4 \
	usr/bin/flex \
	usr/bin/samu \
	usr/bin/slibtool \
	usr/bin/bmake \
	usr/lib/libelf.so.1 \
	usr/bin/cmake \
	usr/lib/libunwind.so.1 \
	usr/lib/libc++.so.1 \
	usr/lib/libc++abi.so.1 \
	usr/bin/ld.lld \
	usr/bin/clang \
	usr/lib/libLLVM.so; do
	[ -e "$SFULL/$req" ] || [ -L "$SFULL/$req" ] || die "missing $req in staged packages"
done

note "rebuilding transitional iproute2-6.16.0 against elftoolchain libelf + Clang (ADR 0043)"
# Install Clang, LLD, LLVM tools, runtimes, byacc, om4, flex and elftoolchain
# libelf into the disposable build container (keeping GNU make in /usr/bin/make
# solely for iproute2's GNUMakefile).
rm -rf \
	/usr/lib/libelf* /usr/include/libelf.h /usr/include/gelf.h \
	/usr/include/nlist.h /usr/include/elfutils /usr/lib/pkgconfig/libelf.pc \
	/usr/bin/bison /usr/bin/yacc /usr/bin/m4 /usr/lib/libfl* \
	/usr/lib/libgcc_s* \
	/usr/bin/ld /usr/bin/as /usr/bin/ar /usr/bin/ranlib /usr/bin/nm \
	/usr/bin/strip /usr/bin/objcopy /usr/bin/objdump /usr/bin/readelf
for p in "$SRC"/libelf-*.pkg.tar.zst "$SRC"/byacc-*.pkg.tar.zst \
	"$SRC"/om4-*.pkg.tar.zst "$SRC"/flex-*.pkg.tar.zst \
	"$SRC"/libunwind-*.pkg.tar.zst "$SRC"/libc++-*.pkg.tar.zst \
	"$SRC"/compiler-rt-*.pkg.tar.zst "$SRC"/lld-*.pkg.tar.zst \
	"$SRC"/clang-*.pkg.tar.zst "$SRC"/llvm-*.pkg.tar.zst; do
	bsdtar -xpf "$p" -C / --exclude '.[A-Z]*'
done
ldconfig

mkdir -p "$B/iproute2" "$B/ipdest"
bsdtar -xf "$SRC/iproute2-6.16.0.tar.xz" -C "$B/iproute2" --strip-components=1
(
	cd "$B/iproute2"
	sed -i /ARPD/d Makefile
	rm -f man/man8/arpd.8
	CC=clang HOSTCC=clang AR=llvm-ar YACC=byacc \
		make -j"$JOBS" NETNS_RUN_DIR=/run/netns >make.log 2>&1 \
		|| { tail -n 50 make.log; die "iproute2 build failed"; }
	make DESTDIR="$B/ipdest" SBINDIR=/usr/sbin install >install.log 2>&1 \
		|| { tail -n 40 install.log; die "iproute2 install failed"; }
)
if readelf --version-info "$B/ipdest/usr/sbin/ip" 2>/dev/null | grep -q 'ELFUTILS_'; then
	die "rebuilt /usr/sbin/ip still references ELFUTILS symbol version"
fi
for ef in "$B/ipdest"/usr/sbin/*; do
	[ -f "$ef" ] && [ ! -L "$ef" ] || continue
	llvm-strip --strip-unneeded "$ef" 2>/dev/null || true
done
cp -a "$B/ipdest/." "$SFULL/"

mkdir -p "$SFULL/var/lib/curve-build"
printf 'llvm-23.1.7 cmake-4.5.1 bmake-20260912 samurai-1.3 slibtool-0.7.4 om4-6.7 byacc-20260126 flex-2.6.4 libelf-0.8.13\n' \
	>"$SFULL/var/lib/curve-build/phase5-tools"

# Record every non-directory path owned by Phase 5 packages + rebuilt iproute2.
(
	cd "$SFULL"
	find . ! -type d | sed 's|^\.||' | LC_ALL=C sort
) >"$SLINKS/.core-phase5.files"

note "splitting $SFULL into $SSHADOW (with /opt/curve/bin shadow links) and $SLINKS"
cp -a "$SFULL/." "$SSHADOW/"
mkdir -p "$SSHADOW/opt/curve/bin" "$SLINKS/usr/bin" "$SLINKS/usr/lib"

# Colliding /usr/bin names that GNU packages still occupy in phase5-shadow:
SHADOW_BINS="
	cc:clang
	gcc:clang
	c++:clang++
	g++:clang++
	cpp:clang-cpp
	ld:ld.lld
	ar:llvm-ar
	ranlib:llvm-ranlib
	nm:llvm-nm
	objcopy:llvm-objcopy
	objdump:llvm-objdump
	strip:llvm-strip
	readelf:llvm-readelf
	addr2line:llvm-addr2line
	c++filt:llvm-cxxfilt
	strings:llvm-strings
	size:llvm-size
	m4:om4
	ninja:samu
	libtool:slibtool
	make:bmake
"
for pair in $SHADOW_BINS; do
	name=${pair%%:*}
	targ=${pair#*:}
	if [ -e "$SSHADOW/usr/bin/$name" ] || [ -L "$SSHADOW/usr/bin/$name" ]; then
		mv "$SSHADOW/usr/bin/$name" "$SLINKS/usr/bin/$name"
	fi
	ln -sf "/usr/bin/$targ" "$SSHADOW/opt/curve/bin/$name"
done

# byacc installs /usr/bin/yacc as the ELF binary and /usr/bin/byacc -> yacc.
# Keep GNU bison's /usr/bin/yacc untouched in phase5-shadow while exposing
# Berkeley yacc at /usr/bin/byacc and /opt/curve/bin/yacc; restore canonical
# /usr/bin/yacc + /usr/bin/byacc -> yacc in phase5 removal.
mv "$SSHADOW/usr/bin/yacc" "$SLINKS/usr/bin/yacc"
mv "$SSHADOW/usr/bin/byacc" "$SLINKS/usr/bin/byacc"
cp -a "$SLINKS/usr/bin/yacc" "$SSHADOW/usr/bin/byacc"
ln -sf /usr/bin/byacc "$SSHADOW/opt/curve/bin/yacc"

# Wrapper scripts as and c99: shadow in /opt/curve/bin, move /usr/bin/as aside
# so GNU /usr/bin/as stays untouched in phase5-shadow for tripwires.
if [ -f "$SSHADOW/usr/bin/as" ]; then
	cp -a "$SSHADOW/usr/bin/as" "$SSHADOW/opt/curve/bin/as"
	mv "$SSHADOW/usr/bin/as" "$SLINKS/usr/bin/as"
fi
cp -a "$SSHADOW/usr/bin/c99" "$SSHADOW/opt/curve/bin/c99"

# Colliding man1 symlinks whose uncompressed GNU pages still exist in shadow:
for mp in yacc.1.gz m4.1.gz ninja.1.gz make.1.gz; do
	if [ -e "$SSHADOW/usr/share/man/man1/$mp" ] || [ -L "$SSHADOW/usr/share/man/man1/$mp" ]; then
		mkdir -p "$SLINKS/usr/share/man/man1"
		mv "$SSHADOW/usr/share/man/man1/$mp" "$SLINKS/usr/share/man/man1/$mp"
	fi
done

# libgcc_s.so* in /usr/lib: move to SLINKS so GCC's libgcc_s.so.1 stays for
# GNU gcc tripwire runs in shadow, and libunwind's shim takes over in removal.
for lg in libgcc_s.so libgcc_s.so.1; do
	if [ -e "$SSHADOW/usr/lib/$lg" ] || [ -L "$SSHADOW/usr/lib/$lg" ]; then
		mv "$SSHADOW/usr/lib/$lg" "$SLINKS/usr/lib/$lg"
	fi
done

rm -rf "$SFULL" "$B"
note "phase5 staging complete"
