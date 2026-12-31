#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Container-side builder for the bootable BIOS/UEFI Curve Linux live ISO
# (ADR 0015, ADR 0020, ADR 0030, ADR 0044).
#
# Install the selected core packages into a fresh root and sign the offline
# repository. The initramfs mounts the compressed EROFS image read-only
# and uses a tmpfs upper layer for changes during the live session.
#
# Expected mounts:
#   /pkgs-p6     optional read-only verified Phase 6 core packages
#   /pkgs-p7     read-only Phase 7 core packages (limine, linux, etc.)
#   /pkgs-p8     optional read-only override/Phase 8 core packages (curio, curve-install-scripts)
#   /repo-key    optional read-only repo key directory (core-test.key / core-test.pub)
#   /iso-scripts read-only directory containing mkiso.py
#   /out         writable output directory for curve-linux-x86_64.iso
set -eu

export LC_ALL=C.UTF-8
export TZ=UTC
: "${SOURCE_DATE_EPOCH:=1794828888}"
export SOURCE_DATE_EPOCH
umask 022

note() { printf '== %s\n' "$*"; }
die() { echo "phase7/make-iso: $*" >&2; exit 1; }

W=/tmp/isostage
rm -rf "$W"
mkdir -p "$W/rootfs" "$W/initrd" "$W/iso/boot/limine" "$W/iso/EFI/BOOT" \
	"$W/iso/live" "$W/iso/repo/x86_64" /out

# Select strictly shipped runtime core packages (ZERO rev packages per ADR 0030;
# exclude large compiler SDKs and build-time-only packages python/perl/meson).
# Priority order: /pkgs-p8 overrides /pkgs-p7 overrides /pkgs-p6.
fs_pkg=
core_pkgs=
pkg_name_of() {
	# Strip -<pkgver>-<pkgrel>-<arch>.pkg.tar.zst from filename
	_bn=${1##*/}
	_bn=${_bn%.pkg.tar.zst}
	_bn=${_bn%-*}
	_bn=${_bn%-*}
	_bn=${_bn%-*}
	printf '%s\n' "$_bn"
}

has_pkg_in_dir() {
	_dir=$1 _want=$2
	[ -d "$_dir" ] || return 1
	for _cand in "$_dir"/*.pkg.tar.zst; do
		[ -f "$_cand" ] || continue
		if [ "$(pkg_name_of "$_cand")" = "$_want" ]; then
			return 0
		fi
	done
	return 1
}

has_ncurses=0
for dir in /pkgs-p8 /pkgs-p7 /pkgs-p6; do
	if has_pkg_in_dir "$dir" ncurses; then
		has_ncurses=1
	fi
done

for dir in /pkgs-p8 /pkgs-p7 /pkgs-p6; do
	[ -d "$dir" ] || continue
	for p in "$dir"/*.pkg.tar.zst; do
		[ -f "$p" ] || continue
		pn=$(pkg_name_of "$p")
		if [ "$dir" = "/pkgs-p7" ] && has_pkg_in_dir /pkgs-p8 "$pn"; then
			continue
		fi
		if [ "$dir" = "/pkgs-p6" ]; then
			if has_pkg_in_dir /pkgs-p8 "$pn" || has_pkg_in_dir /pkgs-p7 "$pn"; then
				continue
			fi
		fi
		case "$pn" in
		llvm|clang|lld|compiler-rt|cmake|python|perl|meson)
			continue
			;;
		bc|less|libedit|ee|mg)
			[ "$has_ncurses" = 1 ] || continue
			;;
		filesystem)
			fs_pkg="$p"
			continue
			;;
		esac
		core_pkgs="$core_pkgs $p"
	done
done

[ -n "$fs_pkg" ] || die "missing filesystem core package"
[ -n "$core_pkgs" ] || die "no core packages found in /pkgs-p8 /pkgs-p7 /pkgs-p6"

note "installing filesystem core package into empty live rootfs via repoc"
# Use the latest repoc & license-policy.conf from /pkgs-p8 or /pkgs-p7 inside
# this ephemeral build container when present.
for dir in /pkgs-p7 /pkgs-p8; do
	[ -d "$dir" ] || continue
	for rp in "$dir"/repoc-*.pkg.tar.zst; do
		[ -f "$rp" ] || continue
		bsdtar --no-same-owner -xpf "$rp" -C / --exclude '.[A-Z]*'
	done
done

mkdir -p "$W/rootfs/var/lib/repoc/local" "$W/rootfs/var/cache/repoc/pkg" "$W/rootfs/etc"
cat >"$W/rootfs/etc/repoc.conf" <<'EOF'
[options]
RootDir = /
DBPath = /var/lib/repoc
CacheDir = /var/cache/repoc/pkg
PolicyFile = /usr/share/repoc/license-policy.conf
Architecture = x86_64
EOF

repoc --root "$W/rootfs" -b "$W/rootfs/var/lib/repoc" -U --noconfirm "$fs_pkg"

note "installing core runtime packages (including linux, limine & curve-install-scripts) via repoc -U (strict dependency check, no -dd)"
# shellcheck disable=SC2086
repoc --root "$W/rootfs" -b "$W/rootfs/var/lib/repoc" -U --noconfirm $core_pkgs

repoc --root "$W/rootfs" -b "$W/rootfs/var/lib/repoc" -Q | sort >"$W/iso/live/PACKAGES.txt"
[ -s "$W/iso/live/PACKAGES.txt" ] || die "repoc -Q returned empty package list"
pkg_count=$(wc -l <"$W/iso/live/PACKAGES.txt" | tr -d ' ')
note "installed $pkg_count verified core packages into live rootfs"

for req in filesystem lovelibc curio oksh runit runit-curve mdevd plugd repoc libretls openntpd linux limine curve-install-scripts; do
	grep -q "^${req} " "$W/iso/live/PACKAGES.txt" || die "required core package missing: $req"
done
if [ "$has_ncurses" = 1 ] && (has_pkg_in_dir /pkgs-p8 ee || has_pkg_in_dir /pkgs-p7 ee || has_pkg_in_dir /pkgs-p6 ee); then
	grep -q "^ee " "$W/iso/live/PACKAGES.txt" || die "required core package missing: ee"
	[ -e "$W/rootfs/usr/bin/ee" ] || die "required editor binary missing: /usr/bin/ee"
	[ -e "$W/rootfs/usr/bin/easyeditor" ] || die "required editor symlink missing: /usr/bin/easyeditor"
fi

# Ensure ZERO rev/copyleft userland or build-time-only packages were installed.
for badpkg in glibc libxcrypt bash coreutils util-linux e2fsprogs readline iproute2 inetutils grub python perl meson; do
	if grep -q "^${badpkg} " "$W/iso/live/PACKAGES.txt"; then
		die "prohibited/non-shipped package found in ISO rootfs: $badpkg"
	fi
done

# Ensure curio utility symlinks needed for live boot and bare-disk install exist
# (pointing strictly to core /usr/bin/curio, without overwriting curio pkg).
for app in mount umount setsid; do
	[ -e "$W/rootfs/usr/bin/$app" ] || ln -s curio "$W/rootfs/usr/bin/$app"
done
for app in switch_root hwclock blkid losetup; do
	[ -e "$W/rootfs/usr/sbin/$app" ] || ln -s ../bin/curio "$W/rootfs/usr/sbin/$app"
done
for reqbin in /usr/sbin/fdisk /usr/sbin/partprobe /usr/sbin/mkfs.vfat /usr/sbin/mkfs.fat /usr/bin/curvestrap /usr/bin/curve-chroot /usr/bin/genfstab /usr/bin/curve-mount; do
	[ -e "$W/rootfs$reqbin" ] || die "required installer binary missing: $reqbin"
done

note "verifying zero glibc/libstdc++/libgcc_s/readline ELF dependencies in live rootfs"
find "$W/rootfs/usr/bin" "$W/rootfs/usr/sbin" "$W/rootfs/usr/lib" \
	-type f -exec sh -c '
		for f; do
			case "$f" in *.ko) continue ;; esac
			dyn=$(llvm-readelf -d "$f" 2>/dev/null || true)
			[ -n "$dyn" ] || continue
			if printf "%s\n" "$dyn" | grep "(NEEDED)" | \
				grep -qE "libc\.so\.6|libm\.so\.6|ld-linux-x86-64|libcrypt\.so\.2|libreadline|libstdc\+\+|libgcc_s"; then
				echo "PROHIBITED_ELF_DEP: $f" >&2
				exit 1
			fi
		done
	' _ {} + || die "prohibited ELF dependency found in live rootfs"

note "verifying Limine ADR 0015 license files and Linux kernel/modules"
[ -s "$W/rootfs/usr/share/licenses/limine/LICENSE" ] || die "missing limine LICENSE"
[ -s "$W/rootfs/usr/share/licenses/limine/3RDPARTY.md" ] || die "missing limine 3RDPARTY.md"
[ -s "$W/rootfs/boot/vmlinuz-7.3.11-curve" ] || die "missing /boot/vmlinuz-7.3.11-curve"
[ -f "$W/rootfs/usr/lib/modules/7.3.11-curve/modules.dep" ] || die "missing modules.dep"

note "building signed on-ISO core binary repository at /repo/x86_64/"
ISO_REPO="$W/iso/repo/x86_64"
cp "$fs_pkg" "$ISO_REPO/"
# shellcheck disable=SC2086
for p in $core_pkgs; do
	cp "$p" "$ISO_REPO/"
done

mkdir -p "$W/sign"
SIGN_PASS=${REPO_KEY_PASS:-curve-live-iso-ephemeral}
if [ -f /repo-key/core-test.key ] && [ -f /repo-key/core-test.pub ]; then
	SIGN_KEY=/repo-key/core-test.key
	SIGN_PUB=/repo-key/core-test.pub
	note "signing on-ISO core repo with provided /repo-key/core-test.key"
else
	SIGN_KEY="$W/sign/iso-core.key"
	SIGN_PUB="$W/sign/iso-core.key.pub"
	note "generating ephemeral Ed25519 key for on-ISO core repo"
	printf '%s\n' "$SIGN_PASS" | repoc-key --generate-key "$SIGN_KEY" "Curve Linux Live ISO Core Signing Key" >/dev/null
fi

note "linting all on-ISO runtime packages strictly against core policy"
repoc-lint --repo core "$ISO_REPO"/*.pkg.tar.zst

for pkg in "$ISO_REPO"/*.pkg.tar.zst; do
	[ -f "$pkg" ] || continue
	printf '%s\n' "$SIGN_PASS" | repoc-key --sign --key "$SIGN_KEY" "$pkg" >/dev/null
done

# Use --repo core-iso because the on-ISO runtime subset intentionally excludes
# build-time-only/SDK packages (llvm, clang, lld, compiler-rt, cmake, python,
# perl, meson) referenced only by makedepends; every package was already
# audited with repoc-lint --repo core above.
printf '%s\n' "$SIGN_PASS" | repoc-add --repo core-iso -s -k "$SIGN_KEY" \
	"$ISO_REPO/core-iso.db.tar.zst" "$ISO_REPO"/*.pkg.tar.zst

cp "$SIGN_PUB" "$ISO_REPO/core.pub"
chmod 0644 "$ISO_REPO/core.pub"

# mkiso.py requires regular files (no symlinks) inside the ISO 9660 tree.
rm -f "$ISO_REPO/core-iso.db" "$ISO_REPO/core-iso.db.sig" \
	"$ISO_REPO/core-iso.files" "$ISO_REPO/core-iso.files.sig" \
	"$ISO_REPO/core-iso.files.tar.zst" "$ISO_REPO/core-iso.files.tar.zst.sig"
cp "$ISO_REPO/core-iso.db.tar.zst" "$ISO_REPO/core-iso.db"
cp "$ISO_REPO/core-iso.db.tar.zst.sig" "$ISO_REPO/core-iso.db.sig"
rm -rf "$W/sign"

note "initializing live ISO repoc trust store and /usr/share/repoc/keyrings/"
repoc-key --init -r "$W/rootfs" >/dev/null
repoc-key --import -r "$W/rootfs" "$ISO_REPO/core.pub" >/dev/null
mkdir -p "$W/rootfs/usr/share/repoc/keyrings"
cp "$W/rootfs/etc/repoc.d/keyrings/curve.pub" "$W/rootfs/usr/share/repoc/keyrings/curve.pub"
cp "$W/rootfs/etc/repoc.d/keyrings/curve-trusted" "$W/rootfs/usr/share/repoc/keyrings/curve-trusted"
cp "$W/rootfs/etc/repoc.d/keyrings/curve-revoked" "$W/rootfs/usr/share/repoc/keyrings/curve-revoked"
chmod 0644 \
	"$W/rootfs/usr/share/repoc/keyrings/curve.pub" \
	"$W/rootfs/usr/share/repoc/keyrings/curve-trusted" \
	"$W/rootfs/usr/share/repoc/keyrings/curve-revoked"
repoc-key --verify --repo core-iso -r "$W/rootfs" "$ISO_REPO/core-iso.db"

note "configuring live ISO rootfs (/etc/hostname, /etc/fstab, /etc/repoc.conf, serial getty, root login)"
mkdir -p "$W/rootfs/media/iso" "$W/rootfs/media/live/lower" "$W/rootfs/media/live/rw" "$W/rootfs/mnt" "$W/rootfs/var/log"
printf 'curve-live\n' >"$W/rootfs/etc/hostname"
cat >"$W/rootfs/etc/hosts" <<'EOF'
127.0.0.1	localhost curve-live
::1		localhost
EOF
cat >"$W/rootfs/etc/fstab" <<'EOF'
# SPDX-License-Identifier: 0BSD
# Curve Linux live ISO: root filesystem is mounted via EROFS + OverlayFS (tmpfs upper) by initramfs.
EOF
cat >"$W/rootfs/etc/repoc.conf" <<'EOF'
[options]
RootDir = /
DBPath = /var/lib/repoc
CacheDir = /var/cache/repoc/pkg
PolicyFile = /usr/share/repoc/license-policy.conf
Architecture = x86_64
SigLevel = Required

[core]
SigLevel = Required
Server = https://huggingface.co/datasets/curvelinux/curve-bin/resolve/main/packages/$arch
EOF

cat >"$W/rootfs/etc/repoc-offline.conf" <<'EOF'
[options]
RootDir = /
DBPath = /var/lib/repoc
CacheDir = /var/cache/repoc/pkg
PolicyFile = /usr/share/repoc/license-policy.conf
Architecture = x86_64
SigLevel = Required

[core-iso]
SigLevel = Required
Server = file:///media/iso/repo/$arch
EOF

# Enable serial console getty alongside tty1..tty6 for headless/QEMU login,
# dhcpcd for automatic wired Ethernet networking, and OpenNTPD for time sync.
ln -sf /etc/sv/getty-ttyS0 "$W/rootfs/etc/runit/runsvdir/default/getty-ttyS0"
ln -sf /etc/sv/dhcpcd "$W/rootfs/etc/runit/runsvdir/default/dhcpcd"
ln -sf /etc/sv/openntpd "$W/rootfs/etc/runit/runsvdir/default/openntpd"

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

# Set live root password to "curvelive" using SHA-512 crypt (lovelibc).
pwhash=$(openssl passwd -6 -salt curvelive curvelive)
awk -F: -v OFS=: -v h="$pwhash" '
$1 == "root" { $2 = h }
{ print }
' "$W/rootfs/etc/shadow" >"$W/rootfs/etc/shadow.new"
mv -f "$W/rootfs/etc/shadow.new" "$W/rootfs/etc/shadow"
chmod 0600 "$W/rootfs/etc/shadow"

for grp in tty:5 disk:6 lp:7 kmem:9 audio:11 video:12 cdrom:15 dialout:18 floppy:19 tape:20 utmp:22 input:24 kvm:78; do
	gname=${grp%%:*}
	gid=${grp#*:}
	if ! grep -q "^${gname}:" "$W/rootfs/etc/group"; then
		printf '%s:x:%s:\n' "$gname" "$gid" >>"$W/rootfs/etc/group"
	fi
done

note "packing live rootfs into zstd-compressed EROFS /live/rootfs.erofs"
command -v mkfs.erofs >/dev/null 2>&1 || die "missing mkfs.erofs (install erofs-utils in build environment)"
mkfs.erofs -zzstd,level=6 -T "$SOURCE_DATE_EPOCH" "$W/iso/live/rootfs.erofs" "$W/rootfs"
ls -lh "$W/iso/live/rootfs.erofs"

note "building core-only initramfs with bsdtar --format=newc"
mkdir -p \
	"$W/initrd/usr/bin" \
	"$W/initrd/usr/sbin" \
	"$W/initrd/usr/lib" \
	"$W/initrd/dev" \
	"$W/initrd/proc" \
	"$W/initrd/sys" \
	"$W/initrd/media/iso" \
	"$W/initrd/lower" \
	"$W/initrd/rw" \
	"$W/initrd/newroot"
ln -s usr/bin "$W/initrd/bin"
ln -s usr/sbin "$W/initrd/sbin"
ln -s usr/lib "$W/initrd/lib"

# Copy ONLY verified core binaries and lovelibc from $W/rootfs.
cp -a "$W/rootfs/usr/lib/libc.so" "$W/initrd/usr/lib/"
cp -a "$W/rootfs/usr/lib/ld-musl-x86_64.so.1" "$W/initrd/usr/lib/"
cp -a "$W/rootfs/usr/bin/oksh" "$W/initrd/usr/bin/"
ln -s oksh "$W/initrd/usr/bin/sh"
cp -a "$W/rootfs/usr/bin/curio" "$W/initrd/usr/bin/"
for app in mount umount mkdir sleep cat echo ls; do
	ln -s curio "$W/initrd/usr/bin/$app"
done
ln -s ../bin/curio "$W/initrd/usr/sbin/switch_root"
ln -s ../bin/curio "$W/initrd/usr/sbin/losetup"

cat >"$W/initrd/init" <<'EOF'
#!/bin/sh
# SPDX-License-Identifier: 0BSD
# Curve Linux live ISO initramfs /init: locates the ISO 9660 medium, mounts
# the zstd-compressed EROFS rootfs read-only via loopback, overlays a writable
# tmpfs upper layer, and hands control to runit via switch_root.
PATH=/usr/bin:/usr/sbin:/bin:/sbin
export PATH

mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev

echo "curve-initramfs: searching for Curve Linux ISO medium..."
iso_dev=
tries=0
while [ -z "$iso_dev" ] && [ "$tries" -lt 40 ]; do
	for dev in /dev/sr0 /dev/sr1 /dev/vda /dev/vdb /dev/sda /dev/sdb /dev/nvme0n1; do
		[ -b "$dev" ] || continue
		if mount -t iso9660 -o ro "$dev" /media/iso 2>/dev/null; then
			if [ -f /media/iso/live/rootfs.erofs ]; then
				iso_dev="$dev"
				break
			fi
			umount /media/iso 2>/dev/null || :
		fi
	done
	[ -n "$iso_dev" ] && break
	tries=$((tries + 1))
	sleep 0.25
done

if [ -z "$iso_dev" ]; then
	echo "curve-initramfs: ERROR: could not locate /live/rootfs.erofs on any block device"
	exec /bin/sh
fi

echo "curve-initramfs: mounted $iso_dev on /media/iso; mounting EROFS + OverlayFS..."
if ! losetup -r /dev/loop0 /media/iso/live/rootfs.erofs; then
	echo "curve-initramfs: ERROR: failed to attach /dev/loop0 to /media/iso/live/rootfs.erofs"
	exec /bin/sh
fi
if ! mount -t erofs -o ro /dev/loop0 /lower; then
	echo "curve-initramfs: ERROR: failed to mount EROFS /dev/loop0 on /lower"
	exec /bin/sh
fi
if ! mount -t tmpfs -o size=75%,mode=0755 tmpfs /rw; then
	echo "curve-initramfs: ERROR: failed to mount tmpfs on /rw"
	exec /bin/sh
fi
mkdir -p /rw/upper /rw/work
if ! mount -t overlay -o lowerdir=/lower,upperdir=/rw/upper,workdir=/rw/work overlay /newroot; then
	echo "curve-initramfs: ERROR: failed to mount OverlayFS on /newroot"
	exec /bin/sh
fi

mkdir -p /newroot/media/iso /newroot/media/live/lower /newroot/media/live/rw \
	/newroot/mnt /newroot/dev /newroot/proc /newroot/sys
mount --move /media/iso /newroot/media/iso
mount --move /lower /newroot/media/live/lower
mount --move /rw /newroot/media/live/rw

echo "curve-initramfs: switching root to /sbin/init (runit)..."
exec /usr/sbin/switch_root /newroot /sbin/init
EOF
chmod 755 "$W/initrd/init"
oksh -n "$W/initrd/init"

(
	cd "$W/initrd"
	find . -mindepth 1 | LC_ALL=C sort | \
		bsdtar --no-recursion --format=newc --numeric-owner --uid 0 --gid 0 -cf - -T - | \
		gzip -n -9 >"$W/iso/boot/initramfs-curve.cpio.gz"
)
ls -lh "$W/iso/boot/initramfs-curve.cpio.gz"

note "staging kernel, Limine BIOS/UEFI loaders, limine.conf, and ADR 0015 notices"
cp "$W/rootfs/boot/vmlinuz-7.3.11-curve" "$W/iso/boot/vmlinuz-7.3.11-curve"
cp "$W/rootfs/usr/share/limine/limine-bios.sys" "$W/iso/boot/limine/"
cp "$W/rootfs/usr/share/limine/limine-bios-cd.bin" "$W/iso/boot/limine/"
cp "$W/rootfs/usr/share/limine/limine-uefi-cd.bin" "$W/iso/boot/limine/"
cp "$W/rootfs/usr/share/limine/BOOTX64.EFI" "$W/iso/EFI/BOOT/BOOTX64.EFI"
cp "$W/rootfs/usr/share/licenses/limine/LICENSE" "$W/iso/LICENSE"
cp "$W/rootfs/usr/share/licenses/limine/3RDPARTY.md" "$W/iso/3RDPARTY.md"

cat >"$W/iso/boot/limine/limine.conf" <<'EOF'
timeout: 2
serial: yes
verbose: yes

/Curve Linux (Live, Serial + Console)
    protocol: linux
    path: boot():/boot/vmlinuz-7.3.11-curve
    module_path: boot():/boot/initramfs-curve.cpio.gz
    cmdline: console=tty0 console=ttyS0,115200n8 loglevel=4
EOF

note "assembling hybrid BIOS/UEFI ISO 9660 image with mkiso.py"
ISO_OUT=/out/curve-linux-x86_64.iso
rm -f "$ISO_OUT"
python3 /iso-scripts/mkiso.py \
	--root "$W/iso" \
	--output "$ISO_OUT" \
	--volid CURVE_LINUX \
	--bios-boot boot/limine/limine-bios-cd.bin \
	--uefi-boot boot/limine/limine-uefi-cd.bin \
	--epoch "$SOURCE_DATE_EPOCH"

note "installing Limine BIOS MBR hybrid bootloader with Curve limine CLI"
"$W/rootfs/usr/bin/limine" bios-install "$ISO_OUT"

cp "$W/iso/live/PACKAGES.txt" /out/iso-core-packages.txt
sha256sum "$ISO_OUT" | tee /out/curve-linux-x86_64.iso.sha256
ls -lh "$ISO_OUT"
rm -rf "$W"
note "Curve Linux bootable BIOS/UEFI ISO ready: $ISO_OUT"
