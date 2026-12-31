.. SPDX-License-Identifier: 0BSD

====================
Phase 7 verification
====================

:Result: 60-package ``rev``-free ``core`` repository (``core.db.tar.zst``,
   Ed25519-signed, ``0`` closure violations) and self-contained bootable
   BIOS/UEFI live installer ISO ``curve-linux-x86_64.iso`` (``89 MiB``,
   SHA-256 ``0d3f828217ffad687efcd28d0970e0a41df71f803fc1daf58f7055cc7c395c8d``)
:Base and test images: ``localhost/curve/base:phase6`` (``1b09c15cb3e6``),
   ``localhost/curve/kernel-build:latest`` (``5813b5edecf0``),
   ``localhost/curve/vm-test:latest`` (``484d3a2698a4``)
:Phase 7 core packages:
   13 new/updated packages, all two-container byte-identical with
   ``SOURCE_DATE_EPOCH=1794828888``:
   ``limine`` 12.11.3-1 (``c92467a7…``), ``linux`` 6.16.1-1 (``62de39f6…``),
   ``curio`` 0.8.15-8 (``a4421fac``, ``1cd477c6…``), ``curve-install-scripts``
   0.1.0-1 (``ce0aaba9``, ``2f613459…``), ``libuuid`` 2.41.1-1
   (``27ade43d…``), ``ext4tools`` 0.1.0-1 (``1e3bfede``, ``e0814582…``),
   ``repoc`` 0.1.0-5 (``093abf4``, ``43662a86…``), ``ncurses`` 6.5.20250809-4
   (``a5c1c0cf…``), ``lz4`` 1.10.0-2 (``b10bf24d…``), ``orsync``
   0.5.0.20260730-1 (``ae66a1da…``), ``python`` 3.13.7-2 (``e3be1f18…``,
   build-time only), ``perl`` 5.42.0-2 (``1633a1aa…``, build-time only),
   ``meson`` 1.8.3-2 (``14e1b007…``, build-time only)
:Consolidated ``core`` set: 60 packages (47 non-superseded Phase 6 + 13 Phase 7;
   ``SHA256SUMS`` ``28edf960da404ad15f7206c6268c7cc331f0ac9ccc6849c1e68e63a819665091``)
:Transitional recipes: ``curvelinux/rev`` (``d391fd5``, emptied from 28 to
   **0** recipes; header-only ``index.tsv`` SHA-256 ``70c6ae8b…``)
:Extra recipes: ``curvelinux/extra`` (``9ca2dc6``, **11** Phase 6 recipes;
   ``index.tsv`` SHA-256 ``40da558b…``)
:ISO and verification scripts: ``scripts/phase7/iso/`` (``build-iso.sh``,
   ``make-iso-inner.sh``, ``mkiso.py``, ``test-iso-qemu.sh``,
   ``test-iso-qemu.py``)
:Decisions: ADR 0006, ADR 0015, ADR 0019, ADR 0020, ADR 0022, ADR 0023,
   ADR 0027, ADR 0030, ADR 0031, ADR 0032, ADR 0034, ADR 0035, ADR 0038,
   ADR 0041, ADR 0043, ADR 0044

Summary
=======

Phase 7 eliminates the last transitional ``rev`` dependencies from Curve Linux,
packages the Linux 6.16.1 kernel, Limine 12.11.3 bootloader, ``orsync``,
standalone ``libuuid``, clean-room ``ext4tools``, and clean-room
``curve-install-scripts`` in ``core``, verifies a 60-package signed
``core.db`` closure with zero violations over TLS 1.2+ HTTPS, and produces a
self-contained bootable BIOS/UEFI live installer ISO verified end-to-end under
QEMU/KVM including a bare-disk installation and direct bare-disk boot.

1. **Bootloader and kernel packages (Track 1):**

   * ``limine`` 12.11.3-1 (``limine-hf`` ``12b209a``) compiles ``/usr/bin/limine``
     natively against ``lovelibc`` on ``localhost/curve/base:phase6`` from the
     upstream ``limine-binary-12.11.3.tar.xz`` release (POSIX ``Makefile`` with
     ``bmake`` and Curve Clang/LLD, requiring zero GNU ``make``, ``nasm``, or
     GPL ``mtools``). It installs ``/usr/share/limine/`` BIOS and x86_64 UEFI
     artifacts (``BOOTX64.EFI``, ``limine-bios.sys``, ``limine-bios-cd.bin``,
     ``limine-bios-pxe.bin``, ``limine-uefi-cd.bin``) together with
     ``/usr/share/licenses/limine/LICENSE`` and ``3RDPARTY.md`` per ADR 0015
     (SPDX ``BSD-2-Clause AND 0BSD AND MIT AND Apache-2.0 AND CC0-1.0``).
   * ``linux`` 6.16.1-1 (``linux-hf`` ``1d66539``, ``GPL-2.0-only`` exception)
     builds with ``LLVM=1 LLVM_IAS=1`` in ``localhost/curve/kernel-build:latest``
     using deterministic ``KBUILD_BUILD_TIMESTAMP``, ``MODVERSIONS=y``,
     ``MODULE_SIG=n``, and uncompressed ``.ko`` modules with ``depmod`` indexes.
     The configuration enables virtio (block, SCSI, net, RNG, GPU), AHCI/PIIX/NVMe,
     XHCI/EHCI/USB storage, ``iso9660``/Joliet, ``ext4``, ``vfat``, ``tmpfs``,
     ``overlayfs``, ``devtmpfs``, serial/VT, EFI, ``efifb``, and ``simpledrm``.
     It installs ``/boot/vmlinuz-6.16.1-curve``, ``/usr/lib/modules/6.16.1/``
     (with ``modules.dep``, ``modules.alias``, and ``config``; no ``build`` or
     ``source`` symlinks), and ``/usr/share/licenses/linux/{COPYING,GPL-2.0}``.

2. **Permissive ``util-linux`` and ``e2fsprogs`` replacements (Track 2a):**

   * ``curio`` 0.8.15-8 (``curio`` ``d98a6b59``, ``1e3200a1``, ``a4421fac``;
     ``curio-hf`` ``6f37916``; ``0BSD``) enables and hardens 36 ``util-linux``
     and ``dosfstools`` replacement applets: ``mount``, ``umount``,
     ``swapon``/``swapoff`` (with ``-a`` and ``UUID=``/``LABEL=`` resolution
     via ``blkid -U``/``-L`` and post-resolution ``/proc/swaps`` check),
     ``mkswap -q``, promoted ``fsck`` (skipping absent optional
     ``fsck.<type>`` checkers during ``-A`` with status ``0``) and ``hexdump``,
     promoted ``fdisk`` and ``partprobe``, clean-room 0BSD ``mkdosfs``
     (``mkfs.vfat``/``mkfs.fat`` supporting FAT32/FAT16 ``-F``, ``-n``, ``-i``,
     ``-S``, ``-s`` with backup BPB/FSInfo and dual FATs), ``column``,
     ``flock``, ``getopt``, ``hwclock``, ``blkid``, ``losetup``, ``setsid``,
     ``renice``, ``ionice``, ``chrt``, ``taskset``, ``fallocate``, ``unshare``,
     ``nsenter``, ``uuidgen``, ``xxd``, ``rev``, ``cal``, ``blockdev``,
     ``pivot_root``, ``switch_root``, and ``fsfreeze``, with ``/usr/bin`` and
     ``/usr/sbin`` symlinks.
   * ``curve-install-scripts`` 0.1.0-1 (``curve-install-scripts`` ``ce0aaba9``,
     ``curve-install-scripts-hf`` ``179d46c``; clean-room ``0BSD`` POSIX
     ``oksh``) provides ``curvestrap``, ``curve-chroot``, and ``genfstab``
     together with ``mandoc -Tlint``-clean section 8 manual pages and a 76-case
     regression test suite.
   * ``libuuid`` 2.41.1-1 (``libuuid-hf`` ``2cf5e83``; ``BSD-3-Clause AND 0BSD``)
     uses ``noextract`` to extract only the 12 audited BSD-3-Clause files under
     ``util-linux-2.41.1/libuuid/`` plus ``COPYING.BSD-3-Clause`` and builds
     ``libuuid.so.1.3.0`` against seven standalone 0BSD compatibility headers
     with zero GPL files extracted and zero ``libcommon`` dependency.
   * ``ext4tools`` 0.1.0-1 (``ext4tools`` ``1e3bfede``, ``ext4tools-hf``
     ``2b4f0f8``; clean-room ``0BSD`` C11) provides ``mkfs.ext4``/``mke2fs``
     (supporting ``-q -F -L`` and ``-d <rootdir>`` with extents, fast/slow
     symlinks, hardlinks, device nodes, special modes, and multi-block
     directories), five-pass ``fsck.ext4``/``e2fsck`` (``-fn``, ``-a``, ``-p``,
     ``-y``, dirty ``s_state=0 -> 1`` repair), ``dumpe2fs``, ``debugfs``, and
     ``e2label``.

3. **``repoc`` closure, ``core`` promotions, ``orsync``, ``extra``, and ``rev``
   emptying (Tracks 2b and 3):**

   * ``repoc`` 0.1.0-5 (``repoc`` commits ``6ddf5ed`` and ``093abf4``,
     ``repoc-hf`` ``5d17fee``) adds ``permitted X11`` to ``license-policy.conf``
     (``t_policy`` 116/116 pass) and updates ``src/closure.c`` so
     ``makedepends``-only ``core`` build tools walk in build-time context while
     any shipped runtime dependency still fails closed (``t_closure`` 94/94
     pass).
   * ``ncurses`` 6.5.20250809-4 (``ncurses-hf`` ``b63b8c8``, ``X11``), ``lz4``
     1.10.0-2 (``lz4-hf`` ``3bc0aeb``, ``BSD-2-Clause`` ``lib/`` only, excluding
     GPL ``programs/``), and ``orsync`` 0.5.0.20260730-1 (``orsync-hf``
     ``ef0f338``, ``ISC AND BSD-2-Clause AND BSD-3-Clause AND
     LicenseRef-Public-Domain``, built natively against ``lovelibc``
     ``<fts.h>``, ADR 0022) enter ``core`` as shipped packages.
   * Build-time-only ``python`` 3.13.7-2 (``python-hf`` ``bed3001``, ``PSF-2.0``,
     built without ``gdbm``, ``_uuid``, or ``ensurepip``), ``perl`` 5.42.0-2
     (``perl-hf`` ``ce227b0``, built ``-Ui_gdbm -Ui_dbm -Ui_ndbm -Uuseshrplib``),
     and ``meson`` 1.8.3-2 (``meson-hf`` ``cf42057``, ``Apache-2.0``, pure
     stdlib) enter ``core`` for build-time dependency closure and are excluded
     from the ISO (ADR 0006, ADR 0031). ``credere``/``credere-awk``/``credere-diff``
     recipes add missing ``meson ninja`` ``makedepends``.
   * ``curvelinux/extra`` (``9ca2dc6``) publishes 11 Phase 6 opt-in recipes
     (``expect``, ``flit-core``, ``gawk``, ``jinja2``, ``markupsafe``,
     ``packaging``, ``rsync`` 3.4.1, ``setuptools`` with corrected SPDX
     accounting for vendored LGPLv3 ``autocommand``, ``tcl``, ``vim``, ``wheel``).
   * ``curvelinux/rev`` (``d391fd5``) drops all remaining transitional
     recipes (5 promoted to ``core``, 9 migrated to ``extra``, 12 obsolete
     LFS-only copyleft entries with zero ``core`` references, plus ``util-linux``
     and ``e2fsprogs`` replaced in Track 2a), reaching **0 recipes** with a
     header-only ``index.tsv`` (ADR 0030).

Package reproducibility, ABI, and closure checks
================================================

All 13 Phase 7 ``core`` packages passed two-container reproducible builds
(``SOURCE_DATE_EPOCH=1794828888``), ``repoc-compare`` (``equal``), ``cmp -s``
byte-identity, ``repoc-lint --repo core``, ``repoc -Qk``, and ELF dynamic
inspection (``llvm-readelf -d`` confirming ``lovelibc`` ``[libc.so]`` and
permissive ``core`` SONAMEs only, zero ``libc.so.6``, ``libstdc++``,
``libgcc_s``, ``libreadline``, ``libblkid``, ``libmount``, or ``libext2fs``
dependencies, and zero build-path ``RPATH``/``RUNPATH`` entries):

.. list-table::
   :header-rows: 1
   :widths: 26 24 50

   * - Package
     - License
     - SHA-256
   * - ``limine-12.11.3-1``
     - ``BSD-2-Clause AND 0BSD AND MIT AND Apache-2.0 AND CC0-1.0``
     - ``c92467a71d24f418348d8ae3d4ccc8977e356ba762aec7418a01c7c74e294fe8``
   * - ``linux-6.16.1-1``
     - ``GPL-2.0-only`` (exception)
     - ``62de39f616e3daaef7e014edef2ba2d8b924652e38c791528a10567ba7d94519``
   * - ``curio-0.8.15-8``
     - ``0BSD``
     - ``1cd477c6e21b766e2d0ccaf9d2884e37246908512575511f5f942ec85ab3ae3a``
   * - ``curve-install-scripts-0.1.0-1``
     - ``0BSD``
     - ``2f61345920b90ee1e4e1dd08118b5a3effd75105be2e2336c0a103b3bc666312``
   * - ``libuuid-2.41.1-1``
     - ``BSD-3-Clause AND 0BSD``
     - ``27ade43d03bedee1f5890bc2f8a532f9c9c74f2d3d1179421bf7a87fe467b161``
   * - ``ext4tools-0.1.0-1``
     - ``0BSD``
     - ``e08145822e0b15fb14a68bddffc1fb0280120a5457662dd565c05a52c77eaf9e``
   * - ``repoc-0.1.0-5``
     - ``0BSD``
     - ``43662a86cfa061a17460511bbc33de63430f2be65ae6a170ff6ffa2bffaccb10``
   * - ``ncurses-6.5.20250809-4``
     - ``X11``
     - ``a5c1c0cf954ff7a82a4730f1341d6f25137664c0889f5b465f6c3dd715e530f9``
   * - ``lz4-1.10.0-2``
     - ``BSD-2-Clause``
     - ``b10bf24d36419ca86c3409a224abd7e237fbe1a68165fd3c04de171b8910eae5``
   * - ``orsync-0.5.0.20260730-1``
     - ``ISC AND BSD-2-Clause AND BSD-3-Clause AND LicenseRef-Public-Domain``
     - ``ae66a1daf7ce914595c348d74200985b3c28e4400ff3227fe8e3c20c186bcc09``
   * - ``python-3.13.7-2``
     - ``PSF-2.0`` (build-time)
     - ``e3be1f18187a3ee1348d326a7ad6c361ab4355d7331e3bd75ccf13c616daa6a0``
   * - ``perl-5.42.0-2``
     - ``Artistic-1.0-Perl OR GPL-1.0-or-later`` (build-time)
     - ``1633a1aa85f44df1e542a71a7387f3e559a3abd2ad84adaca53d8e622d3f7a51``
   * - ``meson-1.8.3-2``
     - ``Apache-2.0`` (build-time)
     - ``14e1b00774a0966d7edc9c5ee721a77f24ccc4bcdae2d58899b8055859dd9996``

Repository closure and HTTPS transport checks (``repoc`` 0.1.0-5):

* **60-package signed ``core.db``:** ``repoc-lint --repo core`` and
  ``repoc -Qk`` passed 60/60; ``repoc-add -s`` produced an Ed25519-signed
  ``core.db.tar.zst`` (SHA-256 ``c94a1e1ae5c47869a95b378179e464cc8eabd274649ac0840a20811ed55325d3``)
  passing ``repoc -Dk`` (``ok (core, 60 packages, ed25519)``) and
  ``repoc-lint --closure`` with **0 violations**.
* **Clean-root install, HTTPS sync, and ``curvestrap`` container checks:**
  ``repoc -U`` (without ``-dd``, zero ``AllowLicense``) installed all shipped
  ``core`` packages cleanly into an empty root (``-Dk`` and ``-Qkk`` clean).
  A 35-check TLS 1.2+ HTTPS sync harness verified ``repoc -Sy`` and
  ``repoc -S`` (``SigLevel = Required``, no ``-dd``), HTTP 304/``-Syy``,
  database rollback rejection, untrusted CA and wrong-hostname rejection,
  rogue Ed25519 key rejection, tampered package SHA-256 rejection with cache
  purge, and ``AllowLicense`` policy enforcement. Against the 60-package
  signed ``core.db`` served over TLS 1.2+ HTTPS, ``curvestrap -N -K``
  bootstrapped all 34 ``base`` packages without ``-dd`` (``repoc -Dk``
  ``ok (34 packages)``, ``repoc -Qkk`` 0 missing / 0 altered, clean standalone
  ``/etc/repoc.conf``, initialized keyring), and ``genfstab`` (``-U``, ``-L``,
  ``-p``, ``-P``, ``-f``, bind mounts, space escaping, swap) and
  ``curve-chroot`` (default, ``-u``, ``-N``) passed all unit checks.

``rev``-free three-boot VM and BIOS/UEFI ISO verification
=========================================================

1. **100% ``rev``-free three-boot ``ext4`` QEMU/KVM suite:** An empty root
   installed exclusively from 51 shipped Phase 7 ``core`` packages via
   ``repoc -U`` (without ``-dd``, zero ``util-linux``/``e2fsprogs``/``glibc``
   files) was formatted into a 1024 MiB ``rootfs.ext4`` (17,567 files) and a
   dirty 32 MiB ``data.ext4`` with ``ext4tools mkfs.ext4 -d`` and ``swap.img``
   with ``curio mkswap -q -L``. Running the three-boot QEMU/KVM Linux 6.16.1
   suite inside ``localhost/curve/vm-test:latest`` passed all checkpoints:
   stage-1 dirty ``ext4`` repair via ``curio fsck -A -T -a`` invoking
   ``ext4tools fsck.ext4 -a``, ``rw`` mounts, ``swapon -a``, ``hwclock``,
   ``mdevd`` coldplug and ``$MODALIAS`` autoloading, ``plugd`` QMP USB hotplug,
   interactive ``tty1``/``ttyS0`` ``curio`` ``getty``/``login`` and respawn,
   Ctrl-Alt-Del reboot (Boot 2), ``/usr/sbin/reboot`` (Boot 3), clean
   ``/usr/sbin/poweroff`` (QEMU exit 0), and offline post-shutdown verification
   passing both ``ext4tools fsck.ext4 -fn`` and upstream ``e2fsck -fn`` plus
   ``dumpe2fs -h`` (``Filesystem state: clean``).

2. **Bootable BIOS and UEFI live installer ISO verification:**
   ``scripts/phase7/iso/build-iso.sh`` assembled ``curve-linux-x86_64.iso``
   (``89 MiB``, 93,374,464 bytes, SHA-256
   ``0d3f828217ffad687efcd28d0970e0a41df71f803fc1daf58f7055cc7c395c8d``) inside
   ``localhost/curve/base:phase6`` using strictly ``core`` packages (52 shipped
   runtime packages installed via ``repoc -U`` without ``-dd``, including
   ``curio`` 0.8.15-8 and ``curve-install-scripts`` 0.1.0-1; zero ``rev`` and
   zero build-time-only ``python``/``perl``/``meson`` packages), an embedded
   Ed25519-signed on-ISO binary repository at ``/repo/x86_64/``
   (``core-iso.db``, ``core-iso.db.sig``, ``core.pub``, and all 52 runtime
   ``.pkg.tar.zst`` + ``.sig`` files, each audited by ``repoc-lint --repo core``),
   a ``bsdtar --format=newc`` core-only initramfs moving the read-only ISO
   mount to ``/media/iso`` (leaving ``/mnt`` free for installation targets),
   the clean-room 0BSD ISO 9660 + Rock Ridge + El Torito hybrid image writer
   ``mkiso.py`` (zero GPL ISO tooling), and Curve's ``/usr/bin/limine
   bios-install``. ``scripts/phase7/iso/test-iso-qemu.sh`` verified both boot
   modes in QEMU/KVM:

   * **BIOS boot (SeaBIOS, ``-cdrom``):** Limine 12.11.3 loaded
     ``/boot/vmlinuz-6.16.1-curve`` and ``/boot/initramfs-curve.cpio.gz``,
     initramfs mounted ``/dev/sr0`` (``iso9660``) at ``/media/iso`` and
     switched root onto ``tmpfs`` ``/sbin/init``, ``runit`` + ``mdevd`` reached
     ``curio`` ``getty``/``login`` on ``ttyS0``, root login succeeded,
     ``uname -r`` reported ``6.16.1``, ``repoc -Q`` listed 52 ``core`` packages
     (0 ``rev``), ``mkfs.ext4``/``fsck.ext4``/``mkfs.vfat``/``mkfs.fat``/
     ``orsync``/``rsync``/``curio``/``mount``/``fdisk``/``partprobe``/
     ``curvestrap``/``curve-chroot``/``genfstab`` resolved on ``PATH``,
     ``curvestrap --version`` / ``curve-chroot --version`` / ``genfstab
     --version`` reported ``0.1.0``, ``fdisk -l`` succeeded,
     ``repoc-key --verify --repo core-iso /media/iso/repo/x86_64/core-iso.db``
     and ``repoc -Sy`` succeeded offline, ``mount`` showed ``tmpfs`` on ``/``
     and ``iso9660`` on ``/media/iso``, ``sv status /var/service/mdevd``
     reported ``run:``, ``/sys/firmware/efi`` was absent, and ``poweroff``
     exited QEMU with code 0.
   * **UEFI boot (OVMF ``edk2-x86_64-code.fd``, ``-cdrom``):** identical live
     session verification passed with ``/sys/firmware/efi`` present and clean
     ``poweroff`` (QEMU exit 0).

3. **End-to-end bare-disk installation and direct disk boot in QEMU/KVM:**
   An automated two-stage QEMU/KVM harness inside
   ``localhost/curve/vm-test:latest`` verified a complete offline bare-disk
   installation from ``curve-linux-x86_64.iso`` onto a blank 1280 MiB raw disk
   (``/dev/vda``):

   * **Stage A (Live ISO installation):** booted the live ISO, partitioned
     ``/dev/vda`` with ``curio fdisk -u`` into ``/dev/vda1`` (64 MiB FAT32
     ``/boot``, type ``0c``, bootable), ``/dev/vda2`` (1088 MiB ``ext4`` ``/``,
     type ``83``), and ``/dev/vda3`` (127 MiB swap, type ``82``) plus
     ``partprobe``; formatted with ``curio mkfs.vfat -F 32 -n CURVEBOOT``,
     ``ext4tools mkfs.ext4``, and ``curio mkswap``; mounted ``/mnt`` and
     ``/mnt/boot`` and enabled swap; ran ``curvestrap -K /mnt base linux
     limine`` offline against ``/media/iso/repo/x86_64/`` (36 packages,
     ``repoc -Qkk`` 0 missing / 0 altered); generated ``/mnt/etc/fstab`` with
     ``genfstab -U /mnt`` (``UUID=`` entries for ``/``, ``/boot`` ``vfat``,
     and ``swap``); configured hostname, root password, serial getty,
     ``/boot/limine/limine.conf``, and ``limine bios-install /dev/vda`` inside
     ``curve-chroot /mnt``; verified ``repoc -Dk`` and ``-Qkk`` inside the
     chroot; unmounted cleanly and powered off (exit 0).
   * **Stage B (Direct bare-disk BIOS boot, no ISO and no ``-kernel`` flag):**
     booted directly from ``disk.img`` via Limine 12.11.3 -> Linux 6.16.1 ->
     ``runit`` stage 1 (``mdevd-coldplug``, ``curio fsck -A -T -a``, ``mount
     -a``, ``curio swapon -a`` with ``UUID=`` resolution) -> root login;
     verified ``hostname`` (``curve-installed``), ``uname -r`` (``6.16.1``),
     ``/`` mounted ``rw`` on ``ext4``, ``/boot`` mounted ``rw`` on ``vfat`` via
     ``UUID=``, ``/dev/vda3`` active in ``/proc/swaps``, ``repoc -Q`` (36
     ``core`` packages, 0 ``rev``), ``repoc -Dk`` ok,
     ``curvestrap``/``curve-chroot``/``genfstab --version`` (``0.1.0``), clean
     standalone HTTPS ``/etc/repoc.conf``, clean ``poweroff`` (exit 0), and
     offline ``ext4tools fsck.ext4 -fn`` on ``/dev/vda2`` reporting ``clean``.
