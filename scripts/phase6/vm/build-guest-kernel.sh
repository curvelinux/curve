#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Build the guest Linux 6.16.1 kernel, uncompressed loadable modules, depmod
# indexes and UAPI headers with LLVM=1 LLVM_IAS=1 inside
# localhost/curve/kernel-build on Phase 6 (ADR 0021, ADR 0023, ADR 0035,
# ADR 0043).
#
# Expects:
#   /sources/linux-6.16.1.tar.xz   read-only mount of curve-sources
#   /repo                          read-only mount of curve repository
#   /out                           output directory on host work dir
set -eu

: "${JOBS:=8}"
SRC=/sources/linux-6.16.1.tar.xz
OUT=/out
B=/build/linux
export LC_ALL=C.UTF-8
export KBUILD_BUILD_TIMESTAMP='Thu Jan  1 00:00:00 UTC 1970'
export KBUILD_BUILD_USER=curve
export KBUILD_BUILD_HOST=curve
umask 022

note() { printf '== %s\n' "$*"; }
die() { echo "phase6/build-guest-kernel: $*" >&2; exit 1; }

[ -f "$SRC" ] || die "missing $SRC"
mkdir -p "$OUT" "$B"

note "verifying curve/kernel-build (Phase 6 LLVM=1) environment"
sh /repo/scripts/phase6/kernel-build/check-image.sh | tee "$OUT/kernel-build-check.log"

note "extracting linux-6.16.1.tar.xz"
rm -rf "$B/linux-6.16.1"
bsdtar -xf "$SRC" -C "$B"
cd "$B/linux-6.16.1"

note "configuring guest kernel with LLVM=1 LLVM_IAS=1 (x86_64_defconfig + VM modules)"
make LLVM=1 LLVM_IAS=1 x86_64_defconfig

cat >/tmp/guest-kconfig.frag <<'EOF'
CONFIG_DEVTMPFS=y
CONFIG_DEVTMPFS_MOUNT=y
CONFIG_SERIAL_8250=y
CONFIG_SERIAL_8250_CONSOLE=y
CONFIG_VT=y
CONFIG_VT_CONSOLE=y
CONFIG_UNIX98_PTYS=y
CONFIG_EXT4_FS=y
CONFIG_SWAP=y
CONFIG_TMPFS=y
CONFIG_PROC_FS=y
CONFIG_SYSFS=y
CONFIG_PCI=y
CONFIG_VIRTIO=y
CONFIG_VIRTIO_PCI=y
CONFIG_VIRTIO_BLK=y
CONFIG_HW_RANDOM=y
CONFIG_HW_RANDOM_VIRTIO=m
CONFIG_VIRTIO_NET=m
CONFIG_DUMMY=m
CONFIG_E1000=m
CONFIG_USB_SUPPORT=y
CONFIG_USB=y
CONFIG_USB_XHCI_HCD=y
CONFIG_USB_XHCI_PCI=y
CONFIG_HID=y
CONFIG_HID_GENERIC=y
CONFIG_INPUT=y
CONFIG_INPUT_EVDEV=y
CONFIG_USB_HID=m
CONFIG_SOUND=y
CONFIG_SND=y
CONFIG_SND_PCI=y
CONFIG_SND_HDA_INTEL=m
CONFIG_SND_HDA_GENERIC=m
CONFIG_DRM=y
CONFIG_DRM_VIRTIO_GPU=m
CONFIG_MODULES=y
CONFIG_MODULE_UNLOAD=y
CONFIG_MODVERSIONS=y
# CONFIG_MODULE_COMPRESS is not set
EOF

awk '
NR == FNR {
	if ($0 ~ /^CONFIG_[A-Za-z0-9_]+=/) {
		k = $0; sub(/=.*/, "", k); drop[k] = 1
	} else if ($0 ~ /^# CONFIG_[A-Za-z0-9_]+ is not set$/) {
		k = $2; drop[k] = 1
	}
	frag[++n] = $0
	next
}
{
	if ($0 ~ /^CONFIG_[A-Za-z0-9_]+=/) {
		k = $0; sub(/=.*/, "", k)
		if (k in drop) next
	} else if ($0 ~ /^# CONFIG_[A-Za-z0-9_]+ is not set$/) {
		if ($2 in drop) next
	}
	print
}
END {
	for (i = 1; i <= n; i++) print frag[i]
}
' /tmp/guest-kconfig.frag .config >.config.new
mv -f .config.new .config
rm -f /tmp/guest-kconfig.frag
make LLVM=1 LLVM_IAS=1 olddefconfig

for req in \
	"CONFIG_CC_IS_CLANG=y" \
	"CONFIG_LD_IS_LLD=y" \
	"CONFIG_VIRTIO_BLK=y" \
	"CONFIG_EXT4_FS=y" \
	"CONFIG_DEVTMPFS=y" \
	"CONFIG_SERIAL_8250_CONSOLE=y" \
	"# CONFIG_MODULE_COMPRESS is not set" \
	"CONFIG_MODVERSIONS=y" \
	"CONFIG_VIRTIO_NET=m" \
	"CONFIG_HW_RANDOM_VIRTIO=m" \
	"CONFIG_DUMMY=m" \
	"CONFIG_USB_HID=m" \
	"CONFIG_SND_HDA_INTEL=m" \
	"CONFIG_SND_HDA_GENERIC=m" \
	"CONFIG_DRM_VIRTIO_GPU=m"; do
	grep -qx "$req" .config || die "missing expected kernel config line: $req"
done
cp .config "$OUT/kernel.config"

note "building bzImage and loadable .ko modules with LLVM=1 LLVM_IAS=1 -j$JOBS"
nice -n 19 make -j"$JOBS" LLVM=1 LLVM_IAS=1 bzImage modules

note "verifying vmlinux Clang/LLD compiler banner and objtool dependencies"
strings vmlinux | grep -E 'Linux version 6\.16\.1.*clang version 23\.1\.7' | head -n 1 | tee "$OUT/vmlinux-banner.txt"
[ -s "$OUT/vmlinux-banner.txt" ] || die "vmlinux lacks Clang 23.1.7 Linux version banner"

if [ -x tools/objtool/objtool ]; then
	readelf -d tools/objtool/objtool | grep '(NEEDED)' | tee "$OUT/objtool-needed.txt"
	if grep -E 'libopcodes|libbfd|libstdc\+\+|libgcc_s' "$OUT/objtool-needed.txt"; then
		die "objtool linked prohibited library"
	fi
fi

note "installing modules and running depmod"
rm -rf "$OUT/modroot" "$OUT/hdr"
make LLVM=1 LLVM_IAS=1 INSTALL_MOD_PATH="$OUT/modroot" modules_install

krel=$(make -s LLVM=1 LLVM_IAS=1 kernelrelease)
printf '%s\n' "$krel" >"$OUT/kernelrelease"
moddir="$OUT/modroot/lib/modules/$krel"
[ -f "$moddir/modules.dep" ] || die "depmod did not produce modules.dep"
[ -f "$moddir/modules.alias" ] || die "depmod did not produce modules.alias"
if find "$moddir" -name '*.ko.*' | grep -q .; then
	die "compressed kernel modules found under $moddir"
fi
ko_count=$(find "$moddir" -name '*.ko' | wc -l | tr -d ' ')
[ "$ko_count" -ge 5 ] || die "expected at least 5 .ko modules, got $ko_count"
printf 'uncompressed .ko modules installed: %s (release %s)\n' "$ko_count" "$krel" | tee "$OUT/modules-summary.txt"

note "running make LLVM=1 LLVM_IAS=1 headers_install (ADR 0021 rsync check)"
make LLVM=1 LLVM_IAS=1 INSTALL_HDR_PATH="$OUT/hdr/usr" headers_install
hdr_count=$(find "$OUT/hdr/usr/include" -name '*.h' | wc -l | tr -d ' ')
[ "$hdr_count" -ge 900 ] || die "unexpectedly few UAPI headers installed: $hdr_count"
printf 'UAPI headers installed via ADR 0021 rsync script: %s\n' "$hdr_count" | tee "$OUT/headers-summary.txt"

cp arch/x86/boot/bzImage "$OUT/bzImage"
sha256sum "$OUT/bzImage" vmlinux >"$OUT/kernel.sha256"
cat "$OUT/kernel.sha256"
note "Phase 6 LLVM=1 guest kernel build complete"
