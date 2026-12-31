#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Container-side builder for the bootable BIOS/UEFI Curve Linux Live GUI ISO
# (ADR 0015, ADR 0020, ADR 0030, ADR 0044, ADR 0045, ADR 0046).
#
# Install the selected core packages into a fresh root and sign the offline
# repository. The initramfs mounts the compressed EROFS image read-only
# and uses a tmpfs upper layer for changes during the live session.
set -eu

export LC_ALL=C.UTF-8
export TZ=UTC
: "${SOURCE_DATE_EPOCH:=1794828888}"
export SOURCE_DATE_EPOCH
umask 022

note() { printf '== %s\n' "$*"; }
die() { echo "phase8/make-livegui: $*" >&2; exit 1; }

W=/tmp/liveguistage
rm -rf "$W"
mkdir -p "$W/rootfs" "$W/initrd" "$W/iso/boot/limine" "$W/iso/EFI/BOOT" \
	"$W/iso/live" "$W/iso/repo/x86_64" /out

pkg_name_of() {
	_bn=${1##*/}
	_bn=${_bn%.pkg.tar.zst}
	_bn=${_bn%-*}
	_bn=${_bn%-*}
	_bn=${_bn%-*}
	printf '%s\n' "$_bn"
}

# Priority order (highest first): livegui > yserver > gui > kestrel > extra > base
PKG_DIRS="/pkgs-livegui /pkgs-yserver /pkgs-gui /pkgs-kestrel /pkgs-extra /pkgs-base"

# Upgrade repoc & license-policy.conf inside this ephemeral build container first.
for dir in /pkgs-base /pkgs-extra /pkgs-kestrel /pkgs-gui; do
	[ -d "$dir" ] || continue
	for rp in "$dir"/repoc-[0-9]*.pkg.tar.zst; do
		[ -f "$rp" ] || continue
		bsdtar --no-same-owner -xpf "$rp" -C / --exclude '.[A-Z]*'
	done
done

# Collect latest verified package per pkgname across mounted staging dirs.
# Exclude build-time-only/compiler SDK packages that are not runtime dependencies
# of the Live GUI desktop. Note: `llvm` is kept if `mesa` links libLLVM.
seen_file="$W/seen-pkgs.txt"
: >"$seen_file"
fs_pkg=
core_pkgs=

mesa_needs_llvm=0
for dir in $PKG_DIRS; do
	[ -d "$dir" ] || continue
	for mp in "$dir"/mesa-[0-9]*.pkg.tar.zst; do
		[ -f "$mp" ] || continue
		if bsdtar -xOf "$mp" .PKGINFO 2>/dev/null | grep -qE '^depend = (llvm|libLLVM)'; then
			mesa_needs_llvm=1
		fi
		break 2
	done
done

for dir in $PKG_DIRS; do
	[ -d "$dir" ] || continue
	for p in "$dir"/*.pkg.tar.zst; do
		[ -f "$p" ] || continue
		pn=$(pkg_name_of "$p")
		if grep -qx "$pn" "$seen_file"; then
			continue
		fi
		printf '%s\n' "$pn" >>"$seen_file"

		case "$pn" in
		clang|lld|compiler-rt|cmake|python|python-*|perl|meson|rust|shaderc|glslang-validator)
			continue
			;;
		llvm)
			[ "$mesa_needs_llvm" = 1 ] || continue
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
[ -n "$core_pkgs" ] || die "no runtime core packages found"

note "installing filesystem core package into empty Live GUI rootfs via repoc"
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

note "installing Live GUI core runtime packages via repoc -U (strict dependency check)"
# shellcheck disable=SC2086
repoc --root "$W/rootfs" -b "$W/rootfs/var/lib/repoc" -U --noconfirm $core_pkgs

repoc --root "$W/rootfs" -b "$W/rootfs/var/lib/repoc" -Q | sort >"$W/iso/live/PACKAGES.txt"
[ -s "$W/iso/live/PACKAGES.txt" ] || die "repoc -Q returned empty package list"
pkg_count=$(wc -l <"$W/iso/live/PACKAGES.txt" | tr -d ' ')
note "installed $pkg_count verified core packages into Live GUI rootfs"

for req in \
	filesystem lovelibc curio oksh runit runit-curve mdevd plugd repoc \
	linux limine curve-install-scripts kestrelfs \
	dhcpcd libretls openntpd opendoas sudo openssh tmux ee mg fastfetch appimage-run \
	seatd mesa wlroots curvewm curve-shell curve-themes frost-icon-theme pebble-fonts foot fuzzel grim slurp wlr-randr xdg-utils \
	st dmenu
do
	grep -q "^${req} " "$W/iso/live/PACKAGES.txt" || die "required core package missing: $req"
done
if [ "${REQUIRE_YSERVER:-1}" = 1 ]; then
	grep -q "^yserver " "$W/iso/live/PACKAGES.txt" || die "required core package missing: yserver"
fi

for badpkg in \
	glibc libxcrypt bash coreutils util-linux e2fsprogs readline iproute2 \
	inetutils grub python perl meson rust cairo glib2 gtk3 gtk4
do
	if grep -q "^${badpkg} " "$W/iso/live/PACKAGES.txt"; then
		die "prohibited/non-shipped package found in Live GUI ISO rootfs: $badpkg"
	fi
done

# Ensure curio utility symlinks exist for live boot and bare-disk installation.
for app in mount umount setsid; do
	[ -e "$W/rootfs/usr/bin/$app" ] || ln -s curio "$W/rootfs/usr/bin/$app"
done
for app in switch_root hwclock blkid losetup; do
	[ -e "$W/rootfs/usr/sbin/$app" ] || ln -s ../bin/curio "$W/rootfs/usr/sbin/$app"
done

for reqbin in \
	/usr/sbin/fdisk /usr/sbin/partprobe /usr/sbin/mkfs.vfat \
	/usr/sbin/mkfs.kestrel /usr/sbin/fsck.kestrel \
	/usr/bin/curvestrap /usr/bin/curve-chroot /usr/bin/genfstab \
	/usr/bin/curve-boot /usr/bin/curve-mount /usr/bin/sv-enable /usr/bin/sv-disable \
	/usr/bin/sudo /usr/bin/ee /usr/bin/easyeditor /usr/bin/mg /usr/bin/fastfetch /usr/bin/appimage-run \
	/usr/bin/grim /usr/bin/slurp /usr/bin/wlr-randr \
	/usr/bin/curvewm /usr/bin/curvewm-x11 /usr/bin/curve-shell /usr/bin/curve-palette /usr/bin/curve-theme \
	/usr/bin/startcurve /usr/bin/starty \
	/usr/bin/foot /usr/bin/fuzzel /usr/bin/st /usr/bin/dmenu
do
	[ -e "$W/rootfs$reqbin" ] || die "required binary missing in Live GUI rootfs: $reqbin"
done
if [ ! -e "$W/rootfs/usr/sbin/cfdisk" ] && [ ! -e "$W/rootfs/usr/bin/cfdisk" ]; then
	die "required binary missing in Live GUI rootfs: cfdisk"
fi
if [ ! -e "$W/rootfs/usr/bin/lsblk" ] && [ ! -e "$W/rootfs/usr/sbin/lsblk" ]; then
	die "required binary missing in Live GUI rootfs: lsblk"
fi
if [ "${REQUIRE_YSERVER:-1}" = 1 ]; then
	[ -e "$W/rootfs/usr/bin/yserver" ] || die "required binary missing in Live GUI rootfs: /usr/bin/yserver"
fi

note "verifying zero glibc/libstdc++/libgcc_s/readline ELF dependencies in Live GUI rootfs"
find "$W/rootfs/usr/bin" "$W/rootfs/usr/sbin" "$W/rootfs/usr/lib" \
	-type f -exec sh -c '
		for f; do
			case "$f" in *.ko|*.a|*.o) continue ;; esac
			dyn=$(llvm-readelf -d "$f" 2>/dev/null || true)
			[ -n "$dyn" ] || continue
			if printf "%s\n" "$dyn" | grep "(NEEDED)" | \
				grep -qE "libc\.so\.6|libm\.so\.6|ld-linux-x86-64|libcrypt\.so\.2|libreadline|libstdc\+\+|libgcc_s"; then
				echo "PROHIBITED_ELF_DEP: $f" >&2
				exit 1
			fi
		done
	' _ {} + || die "prohibited ELF dependency found in Live GUI rootfs"

note "verifying Limine notices and Linux kernel/modules"
[ -s "$W/rootfs/usr/share/licenses/limine/LICENSE" ] || die "missing limine LICENSE"
[ -s "$W/rootfs/usr/share/licenses/limine/3RDPARTY.md" ] || die "missing limine 3RDPARTY.md"
[ -s "$W/rootfs/usr/share/icons/Frost/index.theme" ] || die "missing Frost default icon theme"
[ -s "$W/rootfs/boot/vmlinuz-7.3.11-curve" ] || die "missing /boot/vmlinuz-7.3.11-curve"
[ -f "$W/rootfs/usr/lib/modules/7.3.11-curve/modules.dep" ] || die "missing modules.dep"

note "building signed on-ISO [core-iso] binary repository at /repo/x86_64/"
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
	note "signing on-ISO core repo with /repo-key/core-test.key"
else
	SIGN_KEY="$W/sign/iso-core.key"
	SIGN_PUB="$W/sign/iso-core.key.pub"
	note "generating ephemeral Ed25519 key for on-ISO core repo"
	printf '%s\n' "$SIGN_PASS" | repoc-key --generate-key "$SIGN_KEY" "Curve Linux Live GUI ISO Signing Key" >/dev/null
fi

note "linting all on-ISO runtime packages strictly against core policy"
repoc-lint --repo core "$ISO_REPO"/*.pkg.tar.zst

for pkg in "$ISO_REPO"/*.pkg.tar.zst; do
	[ -f "$pkg" ] || continue
	printf '%s\n' "$SIGN_PASS" | repoc-key --sign --key "$SIGN_KEY" "$pkg" >/dev/null
done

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

note "initializing Live GUI repoc trust store"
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

note "configuring Live GUI rootfs (networking, groups, foot/fuzzel themes, runit services)"
mkdir -p "$W/rootfs/media/iso" "$W/rootfs/media/live/lower" "$W/rootfs/media/live/rw" "$W/rootfs/mnt" "$W/rootfs/var/log" \
	"$W/rootfs/etc/profile.d" "$W/rootfs/etc/xdg/foot" "$W/rootfs/etc/xdg/fuzzel" \
	"$W/rootfs/tmp/.X11-unix"
chmod 1777 "$W/rootfs/tmp/.X11-unix"

printf 'curve-livegui\n' >"$W/rootfs/etc/hostname"
cat >"$W/rootfs/etc/hosts" <<'EOF'
127.0.0.1	localhost curve-livegui
::1		localhost
EOF
cat >"$W/rootfs/etc/fstab" <<'EOF'
# SPDX-License-Identifier: 0BSD
# Curve Linux Live GUI ISO: root filesystem is mounted via EROFS + OverlayFS (tmpfs upper) by initramfs.
EOF
cat >"$W/rootfs/etc/repoc.conf" <<'EOF'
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

# Ensure desktop/hardware groups exist and root belongs to seat/video/i2c/input/render.
for grp in tty:5 disk:6 lp:7 kmem:9 audio:11 video:12 cdrom:15 dialout:18 floppy:19 tape:20 utmp:22 input:24 render:26 seat:27 kvm:78 i2c:98; do
	gname=${grp%%:*}
	gid=${grp#*:}
	if ! grep -q "^${gname}:" "$W/rootfs/etc/group"; then
		case "$gname" in
		seat|video|i2c|input|render|audio)
			printf '%s:x:%s:root\n' "$gname" "$gid" >>"$W/rootfs/etc/group"
			;;
		*)
			printf '%s:x:%s:\n' "$gname" "$gid" >>"$W/rootfs/etc/group"
			;;
		esac
	fi
done

cat >"$W/rootfs/etc/profile.d/curve-session.sh" <<'EOF'
# SPDX-License-Identifier: 0BSD
export LIBSEAT_BACKEND="${LIBSEAT_BACKEND:-seatd}"
export WLR_NO_HARDWARE_CURSORS="${WLR_NO_HARDWARE_CURSORS:-1}"
export YSERVER_ALLOW_SOFTWARE_VULKAN="${YSERVER_ALLOW_SOFTWARE_VULKAN:-1}"
export TERMINAL="${TERMINAL:-foot}"
export MENU="${MENU:-fuzzel}"
export EDITOR="${EDITOR:-ee}"
export VISUAL="${VISUAL:-ee}"
if [ -z "${XDG_RUNTIME_DIR:-}" ]; then
	_uid=$(id -u)
	export XDG_RUNTIME_DIR="/run/user/$_uid"
	mkdir -p "$XDG_RUNTIME_DIR" 2>/dev/null && chmod 0700 "$XDG_RUNTIME_DIR" 2>/dev/null || :
fi
EOF
chmod 0644 "$W/rootfs/etc/profile.d/curve-session.sh"

if [ ! -f "$W/rootfs/etc/xdg/foot/foot.ini" ]; then
cat >"$W/rootfs/etc/xdg/foot/foot.ini" <<'EOF'
# SPDX-License-Identifier: 0BSD
# Curve Linux Kerno Matte Dark fallback foot configuration
font=JetBrains Mono:size=11
pad=10x10

[colors-dark]
alpha=0.96
background=120f11
foreground=f5ecee
cursor=120f11 ea8383
selection-foreground=120f11
selection-background=ea8383
regular0=261e21
regular1=ea8383
regular2=86efac
regular3=fcd34d
regular4=c49a9e
regular5=d8a6c8
regular6=e2b0a8
regular7=e6d8da
bright0=5c4b4e
bright1=f29a9a
bright2=a7f3c0
bright3=fde68a
bright4=deb5b9
bright5=eabfe0
bright6=f0cac4
bright7=f5ecee
EOF
fi

if [ ! -f "$W/rootfs/etc/xdg/fuzzel/fuzzel.ini" ]; then
cat >"$W/rootfs/etc/xdg/fuzzel/fuzzel.ini" <<'EOF'
# SPDX-License-Identifier: 0BSD
# Curve Linux Kerno Matte Dark fallback fuzzel configuration
font=Inter:size=12
prompt="> "
icons-enabled=yes
icon-theme=Frost
width=52
lines=12
horizontal-pad=20
vertical-pad=14
inner-pad=8

[colors]
background=181416ff
text=f5eceeff
message=b0a0a5ff
prompt=ea8383ff
placeholder=7e6e73ff
input=f5eceeff
match=ea8383ff
selection=2b2327ff
selection-text=f5eceeff
selection-match=ea8383ff
counter=7e6e73ff
border=32282bff

[border]
width=1
radius=12
selection-radius=8
EOF
fi

# Ensure runit service definitions exist for dhcpcd, seatd, and livegui.
if [ ! -x "$W/rootfs/etc/sv/dhcpcd/run" ]; then
	mkdir -p "$W/rootfs/etc/sv/dhcpcd"
	cat >"$W/rootfs/etc/sv/dhcpcd/run" <<'EOF'
#!/bin/sh
exec 2>&1
mkdir -p /run/dhcpcd /var/lib/dhcpcd
exec dhcpcd -B -M
EOF
	chmod 0755 "$W/rootfs/etc/sv/dhcpcd/run"
fi

if [ ! -x "$W/rootfs/etc/sv/seatd/run" ]; then
	mkdir -p "$W/rootfs/etc/sv/seatd"
	cat >"$W/rootfs/etc/sv/seatd/run" <<'EOF'
#!/bin/sh
exec 2>&1
rm -f /run/seatd.sock
exec seatd -g seat
EOF
	chmod 0755 "$W/rootfs/etc/sv/seatd/run"
fi

mkdir -p "$W/rootfs/etc/sv/livegui"
cat >"$W/rootfs/etc/sv/livegui/run" <<'EOF'
#!/bin/sh
# SPDX-License-Identifier: 0BSD
# Curve Linux Live GUI Wayland desktop service on tty1.
exec 2>&1

cmdline=$(cat /proc/cmdline 2>/dev/null || :)
case " $cmdline " in
*" curve.nogui=1 "*)
	exec /sbin/getty 38400 tty1 linux
	;;
esac

# Wait briefly for seatd socket and DRM device node from mdevd coldplug.
tries=0
while [ "$tries" -lt 80 ]; do
	if [ -S /run/seatd.sock ] && [ -e /dev/dri/card0 ]; then
		break
	fi
	tries=$((tries + 1))
	sleep 0.1
done

mkdir -p /run/user/0 /tmp/.X11-unix /var/log
chmod 0700 /run/user/0
chmod 1777 /tmp/.X11-unix

export HOME=/root
export USER=root
export LOGNAME=root
export SHELL=/bin/oksh
export PATH=/usr/bin:/usr/sbin:/bin:/sbin
export XDG_RUNTIME_DIR=/run/user/0
export XDG_SESSION_TYPE=wayland
export XDG_CURRENT_DESKTOP=curvewm
export XDG_VTNR=1
export LIBSEAT_BACKEND=seatd
export WLR_NO_HARDWARE_CURSORS=1
export YSERVER_ALLOW_SOFTWARE_VULKAN=1
export TERMINAL=foot
export MENU=fuzzel
export EDITOR=ee
export VISUAL=ee

case " $cmdline " in
*" curve.renderer=pixman "*)
	export WLR_RENDERER=pixman
	;;
esac

# If fontconfig cache has not been populated yet, build it once.
if [ -x /usr/bin/fc-cache ] && [ ! -d /var/cache/fontconfig ]; then
	fc-cache -s >/dev/null 2>&1 || :
fi

# Initialize root user desktop theme configs (Curve-Dark + Frost icons) once.
if [ -x /usr/bin/curve-theme ] && [ ! -f /root/.config/curve/theme ]; then
	/usr/bin/curve-theme apply >/dev/null 2>&1 || :
fi

# Switch active VT to tty1 and launch curvewm on tty1 (plus curve-shell daemon).
exec setsid /bin/sh -c '
	exec </dev/tty1 >/var/log/livegui.log 2>&1
	exec curvewm -s "sh -c '\''command -v curve-shell >/dev/null 2>&1 && curve-shell --daemon >/var/log/curve-shell.log 2>&1 & exec foot -T \"Curve Linux Terminal\" /bin/oksh -l'\''"
'
EOF
chmod 0755 "$W/rootfs/etc/sv/livegui/run"
oksh -n "$W/rootfs/etc/sv/livegui/run"

# Enable live services in runsvdir/default (replace getty-tty1 with livegui).
SVC_DIR="$W/rootfs/etc/runit/runsvdir/default"
rm -f "$SVC_DIR/getty-tty1"
ln -sf /etc/sv/getty-ttyS0 "$SVC_DIR/getty-ttyS0"
ln -sf /etc/sv/dhcpcd "$SVC_DIR/dhcpcd"
ln -sf /etc/sv/openntpd "$SVC_DIR/openntpd"
ln -sf /etc/sv/seatd "$SVC_DIR/seatd"
ln -sf /etc/sv/livegui "$SVC_DIR/livegui"

# Pre-populate fontconfig cache inside rootfs if fc-cache can run via chroot/sysroot.
if [ -x "$W/rootfs/usr/bin/fc-cache" ]; then
	note "pre-populating fontconfig cache in Live GUI rootfs"
	"$W/rootfs/usr/bin/fc-cache" -y "$W/rootfs" -f >/dev/null 2>&1 || :
fi

note "packing Live GUI rootfs into zstd-compressed EROFS /live/rootfs.erofs"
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
# Curve Linux Live GUI ISO initramfs /init: locates the ISO 9660 medium,
# mounts the zstd-compressed EROFS rootfs read-only via loopback, overlays a
# writable tmpfs upper layer, and switches root to runit.
PATH=/usr/bin:/usr/sbin:/bin:/sbin
export PATH

mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev

echo "curve-initramfs: searching for Curve Linux Live GUI ISO medium..."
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

/Curve Linux Live GUI (Wayland Desktop)
    protocol: linux
    path: boot():/boot/vmlinuz-7.3.11-curve
    module_path: boot():/boot/initramfs-curve.cpio.gz
    cmdline: console=tty0 console=ttyS0,115200n8 loglevel=4

/Curve Linux Live GUI (Pixman Software Fallback)
    protocol: linux
    path: boot():/boot/vmlinuz-7.3.11-curve
    module_path: boot():/boot/initramfs-curve.cpio.gz
    cmdline: console=tty0 console=ttyS0,115200n8 loglevel=4 curve.renderer=pixman

/Curve Linux Live Console Only
    protocol: linux
    path: boot():/boot/vmlinuz-7.3.11-curve
    module_path: boot():/boot/initramfs-curve.cpio.gz
    cmdline: console=tty0 console=ttyS0,115200n8 loglevel=4 curve.nogui=1
EOF

note "assembling hybrid BIOS/UEFI Live GUI ISO 9660 image with mkiso.py"
ISO_OUT=/out/curve-linux-livegui-x86_64.iso
rm -f "$ISO_OUT"
python3 /p7-scripts/mkiso.py \
	--root "$W/iso" \
	--output "$ISO_OUT" \
	--volid CURVE_LIVEGUI \
	--bios-boot boot/limine/limine-bios-cd.bin \
	--uefi-boot boot/limine/limine-uefi-cd.bin \
	--epoch "$SOURCE_DATE_EPOCH"

note "installing Limine BIOS MBR hybrid bootloader with Curve limine CLI"
"$W/rootfs/usr/bin/limine" bios-install "$ISO_OUT"

cp "$W/iso/live/PACKAGES.txt" /out/livegui-core-packages.txt
sha256sum "$ISO_OUT" | tee /out/curve-linux-livegui-x86_64.iso.sha256
ls -lh "$ISO_OUT"
rm -rf "$W"
note "Curve Linux bootable BIOS/UEFI Live GUI ISO ready: $ISO_OUT"
