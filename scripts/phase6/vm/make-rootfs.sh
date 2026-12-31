#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Assemble the Phase 6 guest rootfs ext4 disk image, secondary data ext4 disk
# image (marked dirty to exercise stage-1 fsck repair), and swap image inside a
# rootless container of localhost/curve/base:phase6 (ADR 0035, ADR 0043, ADR 0044).
#
# Mounts expected:
#   /repo    read-only curve repository
#   /kout    read-only output of build-guest-kernel.sh (bzImage, modroot, kernelrelease)
#   /pkgs    read-only directory containing built Curve core .pkg.tar.zst packages
#   /out     writable output directory for rootfs.ext4, data.ext4, swap.img
set -eu

export LC_ALL=C.UTF-8
umask 022

note() { printf '== %s\n' "$*"; }
die() { echo "phase6/make-rootfs: $*" >&2; exit 1; }

[ -f /kout/bzImage ] || die "missing /kout/bzImage"
[ -f /kout/kernelrelease ] || die "missing /kout/kernelrelease"
krel=$(tr -d ' \t\r\n' </kout/kernelrelease)
[ -d "/kout/modroot/lib/modules/$krel" ] || die "missing /kout/modroot/lib/modules/$krel"

W=/tmp/vmstage
rm -rf "$W"
mkdir -p "$W/rootfs" "$W/data" /out

note "copying Phase 6 runtime base into staging root"
mkdir -p \
	"$W/rootfs/dev" \
	"$W/rootfs/proc" \
	"$W/rootfs/sys" \
	"$W/rootfs/run" \
	"$W/rootfs/tmp" \
	"$W/rootfs/mnt/data" \
	"$W/rootfs/var" \
	"$W/rootfs/root"
chmod 1777 "$W/rootfs/tmp"
chmod 0700 "$W/rootfs/root"

for entry in bin sbin lib lib64 etc opt usr var service; do
	[ -e "/$entry" ] || [ -L "/$entry" ] || continue
	cp -a "/$entry" "$W/rootfs/"
done

# Strip build-only compiler/SDK/doc trees so the runtime VM disk stays compact,
# while retaining libunwind and libc++ runtime libraries (ADR 0043).
rm -rf \
	"$W/rootfs/opt/curve/kernel-build" \
	"$W/rootfs/usr/include" \
	"$W/rootfs/usr/lib/clang" \
	"$W/rootfs/usr/lib/cmake" \
	"$W/rootfs/usr/lib/libLLVM"* \
	"$W/rootfs/usr/lib/libclang"* \
	"$W/rootfs/usr/lib/liblld"* \
	"$W/rootfs/usr/lib/libear" \
	"$W/rootfs/usr/lib/libscanbuild" \
	"$W/rootfs/usr/lib/python3.13" \
	"$W/rootfs/usr/lib/perl5" \
	"$W/rootfs/usr/share/cmake-"* \
	"$W/rootfs/usr/share/clang" \
	"$W/rootfs/usr/share/scan-"* \
	"$W/rootfs/usr/share/opt-viewer" \
	"$W/rootfs/usr/share/mk" \
	"$W/rootfs/usr/share/doc" \
	"$W/rootfs/usr/share/info" \
	"$W/rootfs/usr/share/man" \
	"$W/rootfs/usr/share/locale" \
	"$W/rootfs/usr/share/i18n" \
	"$W/rootfs/usr/share/texinfo" \
	"$W/rootfs/usr/share/autoconf" \
	"$W/rootfs/usr/share/automake-"* \
	"$W/rootfs/usr/share/aclocal"* \
	"$W/rootfs/usr/bin/"*clang* \
	"$W/rootfs/usr/bin/llvm-"* \
	"$W/rootfs/usr/bin/lld"* \
	"$W/rootfs/usr/bin/ld.lld" \
	"$W/rootfs/usr/bin/ld64.lld" \
	"$W/rootfs/usr/bin/wasm-ld" \
	"$W/rootfs/usr/bin/llc" \
	"$W/rootfs/usr/bin/lli" \
	"$W/rootfs/usr/bin/opt" \
	"$W/rootfs/usr/bin/bugpoint" \
	"$W/rootfs/usr/bin/dsymutil" \
	"$W/rootfs/usr/bin/sancov" \
	"$W/rootfs/usr/bin/sanstats" \
	"$W/rootfs/usr/bin/verify-uselistorder" \
	"$W/rootfs/usr/bin/c-index-test" \
	"$W/rootfs/usr/bin/diagtool" \
	"$W/rootfs/usr/bin/hmaptool" \
	"$W/rootfs/usr/bin/amdgpu-arch" \
	"$W/rootfs/usr/bin/nvptx-arch" \
	"$W/rootfs/usr/bin/offload-arch" \
	"$W/rootfs/usr/bin/scan-"* \
	"$W/rootfs/usr/bin/analyze-build" \
	"$W/rootfs/usr/bin/intercept-build" \
	"$W/rootfs/usr/bin/cc" \
	"$W/rootfs/usr/bin/gcc" \
	"$W/rootfs/usr/bin/c++" \
	"$W/rootfs/usr/bin/g++" \
	"$W/rootfs/usr/bin/cpp" \
	"$W/rootfs/usr/bin/c99" \
	"$W/rootfs/usr/bin/as" \
	"$W/rootfs/usr/bin/ld" \
	"$W/rootfs/usr/bin/ar" \
	"$W/rootfs/usr/bin/ranlib" \
	"$W/rootfs/usr/bin/nm" \
	"$W/rootfs/usr/bin/objcopy" \
	"$W/rootfs/usr/bin/objdump" \
	"$W/rootfs/usr/bin/strip" \
	"$W/rootfs/usr/bin/readelf" \
	"$W/rootfs/usr/bin/addr2line" \
	"$W/rootfs/usr/bin/c++filt" \
	"$W/rootfs/usr/bin/strings" \
	"$W/rootfs/usr/bin/size" \
	"$W/rootfs/usr/bin/cmake" \
	"$W/rootfs/usr/bin/ctest" \
	"$W/rootfs/usr/bin/cpack" \
	"$W/rootfs/usr/bin/python3"* \
	"$W/rootfs/usr/bin/perl"*
find "$W/rootfs/usr/lib" -maxdepth 1 -name '*.a' -exec rm -f {} +
rm -rf "$W/rootfs/var/lib/repoc/local"

note "installing runtime Curve core .pkg.tar.zst packages (including libunwind & libc++) via repoc"
pkg_list=
for p in /pkgs/*.pkg.tar.zst; do
	[ -f "$p" ] || continue
	bn=${p##*/}
	case $bn in
	llvm-[0-9]*|clang-[0-9]*|lld-[0-9]*|compiler-rt-[0-9]*|cmake-[0-9]*) continue ;;
	esac
	pkg_list="$pkg_list $p"
done
[ -n "$pkg_list" ] || die "no runtime .pkg.tar.zst packages in /pkgs"
mkdir -p "$W/rootfs/var/lib/repoc/local" "$W/rootfs/var/cache/repoc/pkg"
cat >"$W/rootfs/etc/repoc.conf" <<'EOF'
[options]
RootDir = /
DBPath = /var/lib/repoc
CacheDir = /var/cache/repoc/pkg
PolicyFile = /usr/share/repoc/license-policy.conf
Architecture = x86_64
EOF
# shellcheck disable=SC2086
repoc --root "$W/rootfs" -b "$W/rootfs/var/lib/repoc" -Udd --noconfirm --overwrite '*' $pkg_list
repoc --root "$W/rootfs" -b "$W/rootfs/var/lib/repoc" -Q | tee /out/rootfs-installed-packages.txt
[ -s /out/rootfs-installed-packages.txt ] || die "repoc -Q returned empty package list"

note "installing guest kernel $krel modules into /usr/lib/modules/$krel"
mkdir -p "$W/rootfs/usr/lib/modules"
cp -a "/kout/modroot/lib/modules/$krel" "$W/rootfs/usr/lib/modules/$krel"

note "compiling plugd-vm-probe with Clang/LLD against plugd libudev.so.1"
mkdir -p "$W/rootfs/usr/local/bin"
# shellcheck disable=SC2046
cc -O2 -Wall -Wextra /repo/scripts/phase4/vm/plugd-vm-probe.c \
	$(pkg-config --cflags --libs libudev) \
	-o "$W/rootfs/usr/local/bin/plugd-vm-probe"
readelf -d "$W/rootfs/usr/local/bin/plugd-vm-probe" | grep '(NEEDED)' | tee /out/plugd-vm-probe-needed.txt

note "verifying zero glibc/libstdc++/readline in guest rootfs before ext4 creation"
for bad in \
	"$W/rootfs/usr/lib/libcrypt.so.2" \
	"$W/rootfs/usr/lib/libreadline.so.8"* \
	"$W/rootfs/usr/lib/libstdc++.so"*; do
	[ ! -e "$bad" ] && [ ! -L "$bad" ] || die "prohibited library in guest rootfs: $bad"
done
for shim in \
	"$W/rootfs/usr/lib/libc.so.6" \
	"$W/rootfs/lib/libc.so.6" \
	"$W/rootfs/lib64/ld-linux-x86-64.so.2"; do
	[ -L "$shim" ] || die "expected lovelibc compat symlink missing: $shim"
done
find "$W/rootfs/bin" "$W/rootfs/sbin" "$W/rootfs/usr/bin" "$W/rootfs/usr/sbin" \
	"$W/rootfs/usr/lib" "$W/rootfs/usr/local/bin" "$W/rootfs/opt" \
	-type f -exec sh -c '
		for f; do
			llvm-readelf -d "$f" 2>/dev/null | grep "(NEEDED)" | \
				grep -qE "libc\.so\.6|libm\.so\.6|ld-linux-x86-64|libcrypt\.so\.2|libreadline|libstdc\+\+|libgcc_s" && {
					echo "PROHIBITED_NEEDED:$f" >&2
					exit 1
				} || :
		done
	' _ {} + || die "guest rootfs contains ELF binary linked against glibc/prohibited runtime"

note "configuring guest /etc/fstab, /etc/hostname, /etc/sysctl.conf, getty-ttyS0 and login credentials"
printf 'curve-vm\n' >"$W/rootfs/etc/hostname"
cat >"$W/rootfs/etc/hosts" <<'EOF'
127.0.0.1	localhost curve-vm
::1		localhost
EOF
cat >"$W/rootfs/etc/sysctl.conf" <<'EOF'
# SPDX-License-Identifier: 0BSD
kernel.domainname = curve.vm
net.ipv4.ping_group_range = 0 2147483647
EOF
cat >"$W/rootfs/etc/fstab" <<'EOF'
# SPDX-License-Identifier: 0BSD
/dev/vda	/		ext4	defaults	0 1
/dev/vdb	/mnt/data	ext4	defaults	0 2
/dev/vdc	none		swap	sw		0 0
EOF

ln -sf /etc/sv/getty-ttyS0 "$W/rootfs/etc/runit/runsvdir/default/getty-ttyS0"

if [ -f "$W/rootfs/etc/login.defs" ]; then
	sed -i 's/^ENCRYPT_METHOD.*/ENCRYPT_METHOD SHA512/' "$W/rootfs/etc/login.defs"
	grep -q '^ENCRYPT_METHOD SHA512' "$W/rootfs/etc/login.defs" || \
		printf '\nENCRYPT_METHOD SHA512\n' >>"$W/rootfs/etc/login.defs"
fi
cat >"$W/rootfs/etc/securetty" <<'EOF'
console
tty1
tty2
tty3
tty4
tty5
tty6
ttyS0
EOF

pwhash=$(openssl passwd -6 -salt curvesalt curvevmtest)
awk -F: -v OFS=: -v h="$pwhash" '
$1 == "root" { $2 = h }
{ print }
' "$W/rootfs/etc/shadow" >"$W/rootfs/etc/shadow.new"
mv -f "$W/rootfs/etc/shadow.new" "$W/rootfs/etc/shadow"
chmod 0600 "$W/rootfs/etc/shadow"

for grp in tty:5 kmem:9 disk:6 dialout:18 audio:11 video:12 input:24 cdrom:15 floppy:19 tape:20 kvm:78 lp:7 utmp:22; do
	gname=${grp%%:*}
	gid=${grp#*:}
	if ! grep -q "^$gname:" "$W/rootfs/etc/group"; then
		printf '%s:x:%s:\n' "$gname" "$gid" >>"$W/rootfs/etc/group"
	fi
done

ldconfig -r "$W/rootfs" 2>/dev/null || true

note "building /out/rootfs.ext4 (1024 MiB)"
rm -f /out/rootfs.ext4 /out/data.ext4 /out/swap.img
truncate -s 1024M /out/rootfs.ext4
/usr/sbin/mkfs.ext4 -q -F -L curve-root -d "$W/rootfs" /out/rootfs.ext4
/usr/sbin/e2fsck -fn /out/rootfs.ext4 >/out/rootfs-e2fsck-pre.log 2>&1

note "building /out/data.ext4 (32 MiB, marked unclean to exercise stage-1 fsck -A -T -a)"
printf 'curve-data-fixture\n' >"$W/data/hello.txt"
truncate -s 32M /out/data.ext4
/usr/sbin/mkfs.ext4 -q -F -L curve-data -d "$W/data" /out/data.ext4
/usr/sbin/debugfs -w -R "set_super_value state 0" /out/data.ext4 >/dev/null 2>&1

note "building /out/swap.img (32 MiB)"
dd if=/dev/zero of=/out/swap.img bs=1M count=32 2>/dev/null
/usr/sbin/mkswap -q -L curve-swap /out/swap.img >/dev/null

rm -rf "$W"
ls -lh /out/rootfs.ext4 /out/data.ext4 /out/swap.img
note "Phase 6 VM disk images ready"
