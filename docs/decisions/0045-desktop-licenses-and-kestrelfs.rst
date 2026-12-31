.. SPDX-License-Identifier: 0BSD

===========================================================
ADR 0045: Desktop permissive licenses, KestrelFS, and ABI
===========================================================

:Status: Accepted
:Date: 2025-10-11

Context
=======

With Phase 7 complete, Curve Linux ships a self-contained BIOS/UEFI live
installer ISO built exclusively from ``core`` packages and ``lovelibc``
``v2.0.2``. Extending ``core`` to include a permissive Wayland desktop stack,
day-to-day networking and administration utilities, a native Curve filesystem,
and seamless execution of unmodified third-party Linux binaries raises three
architectural requirements:

1. **Permissive desktop, font, and SSH license coverage.** Standard permissive
   components in the Wayland graphics, font rendering, database, and SSH
   ecosystem use well-known non-copyleft licenses whose SPDX identifiers are
   not yet listed in ``docs/license-policy.rst`` or ``repoc``'s
   ``license-policy.conf`` (for example, the FreeType License ``FTL``, the
   libpng license ``Libpng``, the SIL Open Font License ``OFL-1.1``, the
   Historical Permission Notice and Disclaimer ``HPND`` / ``HPND-sell-variant``,
   OpenSSH's BSD/MIT composite notice ``SSH-OpenSSH`` / ``SSH-short``, and
   SQLite's ``blessing`` dedication).
2. **Native filesystem support.** Curve Linux benefits from adopting KestrelFS
   as a first-class native filesystem across ``core`` userspace utilities, the
   Linux kernel, ``curio`` block identification, and ``curve-install-scripts``.
3. **Unmodified third-party ELF binary compatibility.** Users opting into
   ``extra`` packages such as NVIDIA userland graphics drivers or Flatpak
   application runtimes need prebuilt ``x86_64`` Linux ELF binaries linked
   against ``/lib64/ld-linux-x86-64.so.2`` and ``libc.so.6`` to execute
   directly on ``lovelibc`` without introducing ``glibc`` into ``core``.

Decision
========

1. **Permitted SPDX license additions for ``core``:**

   Add the following non-copyleft permissive SPDX identifiers to
   ``docs/license-policy.rst`` and ``repoc``'s
   ``/usr/share/repoc/license-policy.conf`` (``repoc 0.1.0-7``):

   * Font and image licenses: ``FTL``, ``Libpng``, ``OFL-1.1``,
     ``OFL-1.1-RFN``, ``OFL-1.1-no-RFN``, ``Bitstream-Vera``
   * X11, Khronos, and historical permissive variants: ``HPND``,
     ``HPND-sell-variant``, ``MIT-modern-variant``, ``MIT-open-group``,
     ``SGI-B-2.0``, ``Khronos``, ``ICU``, ``BSD-2-Clause-Views``,
     ``BSD-4-Clause-UC``
   * OpenSSH, archive, and public-domain dedication notices: ``SSH-OpenSSH``,
     ``SSH-short``, ``Info-ZIP``, ``blessing``

   All copyleft licenses (``GPL-*``, ``LGPL-*``, ``AGPL-*``, ``MPL-*``, and
   other share-alike or copyleft notices) remain strictly prohibited in
   ``core``.

2. **KestrelFS adoption across userspace, kernel, and installer:**

   * Adopt KestrelFS (``curvelinux/kestrelfs``) as a first-class native
     filesystem in ``core``.
   * Package KestrelFS userspace (``kestrelfs``, ``0BSD``) containing
     ``libkestrel``, public headers, manual pages, and ``/usr/sbin`` utilities
     (``mkfs.kestrel``, ``fsck.kestrel``, ``dump.kestrel``, ``tune.kestrel``,
     ``resize.kestrel``, ``scrub.kestrel``, and ``defrag.kestrel``).
   * Integrate the KestrelFS Linux VFS driver (``GPL-2.0 OR 0BSD``) into
     Curve's ``linux 6.16.1-2`` kernel built-in via ``CONFIG_KESTREL_FS=y``,
     alongside DRM/KMS, input, namespace, seccomp, overlayfs, and FUSE kernel
     options required by the Live GUI desktop, Flatpak, and external kernel
     modules.
   * Extend ``curio`` (``0.8.15-10``) ``blkid`` and ``fstype`` to recognize
     KestrelFS superblocks natively (reporting ``TYPE="kestrel"``, ``UUID``,
     and ``LABEL``) alongside ``lsblk``, ``useradd``/``usermod``/``userdel``,
     ``groupadd``/``groupdel``, and long-flag ``hwclock`` support, and extend
     ``curve-install-scripts`` (``0.2.0-1``) with ``cfdisk``, ``curve-boot``,
     ``sv-enable``/``sv-disable``, ``genfstab`` ``kestrel`` pass numbers, and
     ``curvestrap`` ``base``, ``base-devel``, and ``gui``/``desktop`` groups.

3. **``lovelibc`` binary ABI compatibility links:**

   * Update ``lovelibc`` to ``2.0.2-3`` (including post-``v2.0.2`` fixes and
     ``make install-compat-links`` verified by ``tools/verify-compat.sh``) and
     ``filesystem`` to ``2026.12-3`` so ``/lib64/ld-linux-x86-64.so.2`` and
     standard ``libc.so.6`` / ``libm.so.6`` / ``libpthread.so.0`` /
     ``libdl.so.2`` / ``librt.so.1`` / ``libresolv.so.2`` / ``libmvec.so.1`` /
     ``libanl.so.1`` / ``libutil.so.1`` / ``libcrypt.so.1`` compatibility
     symlinks resolve cleanly to ``/usr/lib/libc.so``.
   * Native Curve ``core`` packages continue compiling and linking directly
     against ``lovelibc`` (``PT_INTERP: /lib/ld-musl-x86_64.so.1``,
     ``NEEDED: libc.so``); the compatibility links serve unmodified prebuilt
     binaries and ``extra`` packages such as NVIDIA userland drivers and
     Flatpak runtimes.

Consequences
============

* ``repoc-lint --repo core`` accepts the newly permitted desktop, font, SSH,
  and database licenses while continuing to reject all copyleft userland
  packages with zero exceptions.
* Systems booted from Curve Linux can format, identify, mount, install onto,
  and verify KestrelFS volumes out of the box using only ``core`` packages.
* Unmodified prebuilt ``x86_64`` ELF binaries expecting
  ``/lib64/ld-linux-x86-64.so.2`` and ``libc.so.6`` execute directly on Curve
  Linux without installing ``glibc``.
