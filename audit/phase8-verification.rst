.. SPDX-License-Identifier: 0BSD

====================
Phase 8 verification
====================

:Result: 135-package ``rev``-free ``core`` repository (``core.db.tar.zst``,
   Ed25519-signed key ``d91f1c2ee59a2bbd``, ``0`` closure violations, ``0``
   file conflicts across 47,988 unique files), bootable BIOS/UEFI Live GUI ISO
   ``curve-linux-livegui-x86_64.iso`` (``324 MiB``, 121 shipped ``core``
   packages, SHA-256
   ``954cc942d9a525b2ea0e64ff1da6e9e1e31e99b8b9c12370a6bd2899f73cb416``), and
   refreshed CLI installer ISO ``curve-linux-x86_64.iso`` (``119 MiB``, 60
   shipped ``core`` packages, SHA-256
   ``f2327b5899f7b93b47bed50a6bd695e4a5774000003ef1be5ff34262ae44fb8e``)
:Published binary repository: ``curvelinux/curve-bin`` commit
   ``4ee99d67efbd6a16479c50c0bdec5f54434682a2`` (``core.db`` SHA-256
   ``759797a1c0bfca303aa74a24c7b4dcc32fa68293acd151d15a99979c017b5d41``,
   ``packages/x86_64/SHA256SUMS``
   ``741520a48f30d9ce17d76ac770270279e7bb32ea3c8f533f42dcaca8acbc2c86``,
   ``images/SHA256SUMS``
   ``87d193e0ad92b9da8e4a63f7e66666e8894857def2aa03bbda3a8979eccd32fc``)
:Extra recipes: ``curvelinux/extra`` commit ``a59817a`` (**207** validated
   recipes, 0 overlap with ``core``)
:Transitional recipes: ``curvelinux/rev`` (**0** recipes)
:Live GUI scripts: ``scripts/phase8/livegui/`` (``build-livegui-iso.sh``,
   ``make-livegui-inner.sh``, ``test-livegui-qemu.sh``,
   ``test-livegui-qemu.py``)
:Decisions: ADR 0015, ADR 0019, ADR 0020, ADR 0030, ADR 0031, ADR 0032,
   ADR 0034, ADR 0035, ADR 0041, ADR 0044, ADR 0045, ADR 0046

Summary
=======

Phase 8 extends Curve Linux from a 60-package CLI base into a 135-package
permissive ``core`` distribution with a native KestrelFS filesystem across
userspace, kernel, and installer; a Cairo-free and GLib-free Wayland desktop
stack with Mesa 25.3.6, wlroots 0.18.3, ``0BSD`` ``curvewm`` 0.1.1, ``foot``,
and ``fuzzel``; a permissive Rust X11 display server (``yserver`` 1.10.0) with
``curvewm-x11``, ``st``, and ``dmenu``; ``lovelibc`` 2.0.2-3 glibc ABI
compatibility links; a 207-recipe ``extra`` catalog; and a bootable BIOS/UEFI
Live GUI ISO verified end-to-end under QEMU/KVM with ``virtio-gpu-pci``
graphical framebuffer inspection and live internet HTTPS package installation.

Track Verification
==================

1. **KestrelFS, Linux 6.16.1-2, ``curio`` 0.8.15-10, and
   ``curve-install-scripts`` 0.2.0-1 (Gate 1):**

   * ``kestrelfs`` 1.0.0-1 (``0BSD``, GitHub ``d2efc23``, HF ``a1f25d3``,
     SHA-256 ``e88cf0e46d05d266b6de355e492c7617b39166ac9dbc655c733db55c7673779a``):
     packages ``libkestrel``, headers, ``/usr/sbin/{mkfs,fsck,dump,tune,resize,scrub,defrag}.kestrel``,
     and manual pages; passes model check and all 7 userspace test suites on
     ``lovelibc`` + Clang 23.1.7.
   * ``linux`` 6.16.1-2 (``GPL-2.0-only``, HF ``86ff181``, SHA-256
     ``339588ffb6fc7bf09172eac03be0b5c4d6a0face368f79c63e9b7bec4277072a``):
     built with ``LLVM=1 LLVM_IAS=1`` with built-in ``CONFIG_KESTREL_FS=y``,
     DRM/KMS (``simpledrm``, ``virtio-gpu``, ``bochs``, ``qxl``), NVMe, AHCI,
     EFI/efivarfs, XHCI/USB-HID/USB-printer, ``r8169``/``rtw88_8821ce``, HDA
     and USB audio, namespaces, cgroups, seccomp, FUSE, overlayfs, and
     ``/usr/lib/modules/6.16.1/build`` with zero dangling symlinks.
   * ``curio`` 0.8.15-10 (``0BSD``, GitHub ``81592c0e``, HF ``c6263a0``,
     SHA-256 ``e1bded52fc706a9730bee64e0efd783a21032e0a0d4ca70b5381f17b8db5b6ab``):
     adds native KestrelFS recognition to ``blkid`` and ``fstype``, ``lsblk``
     (tree view and ``-f``), ``useradd``/``usermod``/``userdel``/``groupadd``/``groupdel``,
     and long-flag ``hwclock`` support.
   * ``curve-install-scripts`` 0.2.0-1 (``0BSD``, GitHub ``1a08b48``, HF
     ``b18134f``, SHA-256
     ``d2c5e8280e4559889baffa21f761e0716aad79a1e2caeb4844061bb8ed68309b``):
     adds ``cfdisk`` (interactive GPT/MBR curses TUI partitioner),
     ``curve-boot`` (UEFI Limine + efivarfs and BIOS installer), ``sv-enable``
     and ``sv-disable``, ``genfstab`` ``kestrel`` pass numbers, and
     ``curvestrap`` ``base``/``base-devel``/``gui``/``desktop`` groups
     (129/129 unit tests pass).
   * QEMU/KVM KestrelFS verification passed: booted ``linux`` 6.16.1-2,
     confirmed ``kestrel`` in ``/proc/filesystems``, formatted with
     ``mkfs.kestrel -L curve-kfs``, verified ``curio blkid``, mounted
     ``-t kestrel``, ran ``curvestrap -N -K /mnt base`` (35 packages
     installed), generated ``genfstab -U``, unmounted, and verified
     ``fsck.kestrel --verify-data`` with 0 errors.

2. **Permissive Wayland, Mesa, CLI, and archive stack via ``curve-ci``
   (Gate 2):**

   * ``repoc`` 0.1.0-7 (``0BSD``, GitHub ``dbb322c``, HF ``0584eb9``, SHA-256
     ``a6baa2b604351709bc2958660c9de8f328805b8d2c05106865e2b184f6314b5e``) adds
     the 19 permissive desktop, font, archive, and SSH SPDX identifiers from
     ADR 0045 (``t_policy`` 136/136 and ``t_closure`` 94/94 pass) while
     keeping all copyleft families prohibited.
   * ``curvelinux/curve-ci`` (``0BSD``, commit ``53da6e4``) bootstraps
     pure Curve ``lovelibc`` + Clang/LLD 23.1.7 chroots and runs two-pass
     reproducible ``repoc-build`` + ``repoc-compare`` + ``repoc-lint`` +
     ``llvm-readelf -d`` verification off-host.
   * 55 verified ``core`` packages delivered and audited: ``repoc`` 0.1.0-7,
     ``dhcpcd`` 10.5.3-1 (with ``/etc/sv/dhcpcd``), ``opendoas`` 6.8.2-1,
     ``sudo`` 1.9.17p2-1 (``%wheel`` enabled), ``mg`` 7.3-1, ``fastfetch``
     2.72.0-1, ``appimage-run`` 0.1.0-1, ``pigz`` 2.8-1, ``brotli`` 1.2.1-1,
     ``snappy`` 1.3.1-1, ``zip`` 3.0-1, ``unzip`` 6.0-1, ``openssh`` 10.6p2-1
     (with ``/etc/sv/sshd``), ``tmux`` 3.8a-1, ``libevent`` 2.1.13-1,
     ``pcre2`` 10.50-1, ``sqlite`` 3.55.0-1, ``seatd`` 0.9.3-1 (with
     ``/etc/sv/seatd``), ``wayland`` 1.26.0-1, ``wayland-protocols`` 1.50-1,
     ``libdrm`` 2.4.134-1, ``libinput`` 1.32.0-1, ``libxkbcommon`` 1.9.2-1,
     ``xkeyboard-config`` 2.48-1, ``pixman`` 0.46.4-1, ``libpng`` 1.6.59-1,
     ``freetype`` 2.15.0-1, ``harfbuzz`` 15.2.0-1, ``fontconfig`` 2.17.1-1,
     ``fcft`` 3.3.3-1, ``dejavu-fonts`` 2.37-1, ``libglvnd`` 1.7.1-1,
     ``egl-wayland`` 1.1.24-1, ``vulkan-headers`` 1.4.363.0-1,
     ``vulkan-loader`` 1.4.363.0-1, ``mesa`` 25.3.6-1 (Wayland/EGL/GBM/GLES2
     + ``softpipe``/``llvmpipe``/``virgl`` + ``lavapipe``/``virtio`` Vulkan),
     ``wlroots`` 0.18.3-1, ``foot`` 1.28.0-2, ``fuzzel`` 1.15.0-1, ``grim``
     1.5.0-1, ``slurp`` 1.5.0-1 (Cairo-free ``pixman`` renderer), ``wlr-randr``
     0.5.0-1, ``xdg-utils`` 1.2.1-1, and supporting libraries/build helpers.

3. **``yserver`` 1.10.0, ``rust`` 1.100.1, and permissive X11/XCB stack:**

   * 19 verified ``core`` packages delivered and audited (``curve-yserver-ci``
     ``19462af``): ``rust`` 1.100.1-1 (``Apache-2.0 AND MIT``, dynamic
     ``lovelibc`` + ``libLLVM.so.23.1`` + ``libc++`` + ``libunwind``, zero
     ``libgcc_s``/``libstdc++``), ``yserver`` 1.10.0-1 (``MIT AND Apache-2.0
     AND ISC AND Zlib``, ``features=[wayland]``, ``/usr/bin/starty`` omitted,
     89 resolved crates with zero copyleft), ``shaderc`` 2026.5-1,
     ``xorgproto``, ``xcb-proto``, ``xtrans``, ``libxau``, ``libxdmcp``,
     ``libxshmfence``, ``libxcb``, ``xcb-util``, ``xcb-util-wm``,
     ``xcb-util-keysyms``, ``libx11``, ``libxext``, ``libxrender``,
     ``libxft``, ``st`` 0.9.3-1, and ``dmenu`` 5.4-1.

4. **``lovelibc`` ABI compatibility links and 207-recipe ``extra`` catalog
   (Gate 3):**

   * ``filesystem`` 2026.12-3 (HF ``22c35db``, SHA-256 ``c406bfc7…``) and
     ``lovelibc`` 2.0.2-3 (pinned to ``34f5e7f7``, HF ``6b4c9c2``, SHA-256
     ``bbf932bc…``) install all 14 glibc ABI compatibility symlinks
     (``/lib64/ld-linux-x86-64.so.2``, ``libc.so.6``, ``libm.so.6``,
     ``libpthread.so.0``, ``libdl.so.2``, ``librt.so.1``, ``libresolv.so.2``,
     ``libmvec.so.1``, ``libanl.so.1``, ``libutil.so.1``, ``libcrypt.so.1``)
     and passed native execution of unmodified prebuilt glibc ``x86_64`` ELF
     binaries inside an ephemeral Curve container.
   * ``curvelinux/extra`` (commit ``a59817a``) expanded to **207**
     validated recipes covering NVIDIA (``580.196.07``), Flatpak and portals,
     Polkit (``-Djs_engine=duktape``, zero SpiderMonkey), ``fuse2``/AppImage,
     MTP, AFC, Samba/SMB, CUPS printing, PipeWire audio, Xwayland, GTK/Qt,
     browsers (``firefox``, ``firefox-bin``) and desktop apps, archive tools,
     gaming, and 32-bit ``lib32-*`` multilib recipes (207/207 ``oksh -n``,
     ``repoc-build --printsrcinfo``, ``repoc-lint --repo extra``, and
     ``index.tsv`` SHA-256 pass).

5. **``curvewm`` 0.1.1-1 and BIOS/UEFI Live GUI ISO verification (Gate 5):**

   * ``curvewm`` 0.1.1-1 (``0BSD AND MIT``, GitHub ``214d218``, HF ``474c336``,
     SHA-256 ``29c9a4fbb4375d51cae24f50f91ab007b3a384c980c4b516c499586b690aeff3``)
     provides ``curvewm`` (``wlroots`` 0.18 compositor with ``pixman``
     fallback, ``fcft`` + ``pixman`` 28 px top status bar and window
     titlebars, ``xdg-shell``, ``xdg-decoration-v1``, ``wlr-layer-shell-v1``,
     ``wlr-screencopy-v1``, ``xdg-output-v1``, ``wlr-output-management-v1``,
     and ``--yserver`` rootless X11-on-Wayland integration), ``curvewm-x11``,
     ``startcurve``, ``starty``, and ``mandoc -Tlint``-clean manual pages.
   * ``curve-linux-livegui-x86_64.iso`` (``324 MiB``, 121 shipped ``core``
     packages + signed on-ISO ``[core-iso]`` repository) passed both BIOS and
     UEFI OVMF QEMU/KVM ``virtio-gpu-pci`` graphical boot verification:
     Linux 6.16.1 + built-in ``kestrel``, ``dhcpcd`` IPv4 lease
     (``10.0.2.15``), ``seatd`` + ``curvewm`` + ``foot`` on
     ``/run/user/0/wayland-0``, second ``foot`` client + ``wlr-randr`` +
     ``grim`` live on ``wayland-0``, ``yserver --headless (:9)`` +
     ``curvewm-x11`` live X11 connection, QMP ``1280x800`` framebuffer
     ``screendump`` verified non-blank (desktop background, top status bar,
     and Curve Linux Terminal rendered), signed on-ISO ``repoc -Sy``, and
     clean ``poweroff`` (``rc=0``).
   * Refreshed CLI installer ISO ``curve-linux-x86_64.iso`` (``119 MiB``, 60
     shipped ``core`` packages) also passed BIOS and UEFI QEMU/KVM boot
     verification (``rc=0``).

6. **Consolidated signed ``core.db`` closure and live HTTPS verification
   (Gates 4 and 6):**

   * All 135 consolidated non-superseded ``core`` packages pass
     ``repoc-lint --repo core``, carry Ed25519 signatures from key
     ``d91f1c2ee59a2bbd``, pass ``repoc-lint --closure`` with **0 violations**,
     and have **0 file conflicts** across 47,988 unique files.
   * Published to ``https://huggingface.co/datasets/curvelinux/curve-bin``
     (commit ``4ee99d67efbd6a16479c50c0bdec5f54434682a2``). Live internet
     HTTPS ``repoc -Sy`` + ``repoc -S curvewm foot fuzzel kestrelfs dhcpcd
     yserver`` with ``SigLevel = Required`` synced all 135 packages,
     installed 48 packages, and passed ``repoc -Dk`` and ``repoc -Qkk``
     (0 missing, 0 altered).

7. **Bare-metal desktop polish, D-Bus, ``ly`` display manager, and
   ``repoc-extra`` wave (139 core packages, verified on ``/dev/nvme1n1p2``):**

   * Consolidated and signed all 139 non-superseded ``core`` packages
     (including ``repoc 0.1.0-9`` permitting ``WTFPL`` and ``AFL-2.1``,
     ``dbus 1.16.2-1``, ``openpam 20250531-1``, ``zig 0.15.2-1``,
     ``ly 1.3.2-1``, ``curio 0.8.15-11``, ``runit-curve 0.1.0-5``,
     ``dhcpcd 10.5.3-2``, ``seatd 0.9.3-2``, ``curvewm 0.1.2-2``,
     ``foot 1.28.0-3``, ``fastfetch 2.72.0-2``,
     ``curve-install-scripts 0.3.0-2`` with ``repoc-extra``, and
     ``lovelibc 2.0.2-4``) with Curve Linux Release Verification Key
     ``726edc69f2f08427``: 139/139 ``repoc-lint --repo core`` PASS,
     ``repoc-lint --closure`` **0 violations**, and **0 file conflicts**
     across 66,211 unique files.
   * Rebuilt ``curve-linux-x86_64.iso`` (``119 MiB``, SHA-256
     ``9a28e77a652445c92568aa2277bbc4e56c7c9a49f04b5d8b89e6801bdcac93f9``) and
     ``curve-linux-livegui-x86_64.iso`` (``325 MiB``, SHA-256
     ``cb1924fa9f5134662fec34e32c86887e26d5de1e75c54540271bd2a620fd1b9d``)
     and published all 139 signed packages plus both ISOs to
     ``https://huggingface.co/datasets/curvelinux/curve-bin``
     (GPG-signed commit ``f71bd741c6ba2e0704d8101439a41479c8260e26``).
   * Upgraded bare-metal KestrelFS ``/dev/nvme1n1p2`` (UUID
     ``bd869c9d-1220-4366-b729-eeaec8e2bd53``) in-place inside a Curve Linux
     6.16.1-2 QEMU/KVM maintenance VM (115 installed packages including full
     ``base-devel`` toolchain + ``rust``, ``openpam``, ``ly``, ``dbus``,
     ``curve-install-scripts 0.3.0-2``; enabled ``/etc/sv/dbus`` and
     ``/etc/sv/ly`` on ``tty1``, disabled ``getty-tty1``, preserved user
     ``lesserfield`` uid 1001 and all 15 groups).
   * Strict OVMF UEFI QEMU/KVM ``snapshot=on`` verification on
     ``/dev/nvme1n1p2`` with ``virtio-gpu-pci`` (without ``-no-reboot``)
     passed end-to-end (``ALL_OVMF_CHECKS_PASSED rc=0``): ``ly 1.3.2`` on
     ``tty1``, zero ``dhcpcd``/``seatd`` clutter on ``tty1``/``tty2``, live
     D-Bus system bus (``/run/dbus/system_bus_socket``) and session bus
     (``DBUS_SESSION_BUS_ADDRESS``), ``fastfetch`` Curve ASCII logo,
     ``bmake``/``make``/``clang``/``rustc`` and ``repoc-extra search``, live
     HTTPS ``sudo repoc -Sy`` (139 packages), non-root ``starty`` and
     ``startcurve`` (``curvewm`` + ``foot``, zero ``/run/user/1001`` or
     ``foot.ini`` errors), and live ``sudo reboot`` from inside active
     ``foot`` completing ``/etc/runit/3`` cleanly through UEFI Boot #2 and
     clean ``poweroff``.
   * Independent read-only ``fsck.kestrel -n -f --verify-data`` on
     ``/dev/nvme1n1p2`` confirmed ``clean (errors=0, fixed=0, uncorrected=0)``
     and ``/efi/EFI/GRUB/grubx64.efi`` remains byte-identical to backup with
     ``BootOrder: 0000,0001``.
