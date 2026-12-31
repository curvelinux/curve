.. SPDX-License-Identifier: 0BSD

==============================
Phase 4 verification
==============================

:Result: ``localhost/curve/base:phase4`` (image ID ``d4505905d122``)
:Rollback image: ``localhost/curve/base:phase4-shadow`` (image ID
   ``a182a7452652``)
:Parent: ``localhost/curve/base:phase3`` (image ID ``d12a81bd8565``)
:Previous images:
   * ``phase4-prev7`` ``feefab43086b`` / ``phase4-shadow-prev7`` ``52947d4489b5``
     (W14 VM verification before ``repoc`` 0.1.0-2 and ``ca-certificates``
     policy update)
   * ``phase4-prev6`` ``4d0e73ae5d97`` / ``phase4-shadow-prev6`` ``2428f4524111``
     (W13 init before ``runit-curve`` 0.1.0-2 stage-1/stage-2 coldplug fix)
   * ``phase4-prev5`` ``ae7e50f1467e`` / ``phase4-shadow-prev5`` ``42f4dcdffdea``
     (``repoc`` 0.1.0, ``libcurl`` 8.23.0 and CA bundle, before W13 init)
   * ``phase4-prev4`` ``51da7388351e`` / ``phase4-shadow-prev4`` ``537a0ba8df07``
   * ``phase4-prev3`` ``f593f1da0791`` / ``phase4-shadow-prev3`` ``57290cbdf07a``
   * ``phase4-prev2`` ``9ed325523e22`` / ``phase4-shadow-prev2`` ``9ef8c5682e37``
   * ``phase4-prev`` ``757d9de95aef`` / ``phase4-shadow-prev`` ``d2de2240fd85``
:Pinned sources: curio ``8cd2ab7c6141e0b3953b303427eeefc4523cd764``, credere
   ``87bf3ca0``, texforge ``d869123b159764a60e40907efb59c977f2014fc9``, msgc
   ``cf69a993943daa89dbe5bf26cb5532c5f75ad8ab``, oksh 7.9, mandoc 1.14.6,
   libarchive 3.8.11, runit 2.3.1 (``runit-2.3.1-1-x86_64.pkg.tar.zst``,
   SHA-256 ``15851b87…``), skalibs 2.16.0.0
   (``skalibs-2.16.0.0-1-x86_64.pkg.tar.zst``, SHA-256 ``965bb06e…``), mdevd
   0.1.8.2 (``mdevd-0.1.8.2-1-x86_64.pkg.tar.zst``, SHA-256 ``16a5bd9c…``),
   plugd 1.0.5 (``plugd-1.0.5-1-x86_64.pkg.tar.zst``, SHA-256 ``7a47ac22…``),
   runit-curve 0.1.0-2 (``runit-curve-0.1.0-2-any.pkg.tar.zst``, SHA-256
   ``9b60987c…``), libcurl 8.23.0 (``libcurl-8.23.0-1-x86_64.pkg.tar.zst``,
   SHA-256 ``47d25935…``), repoc 0.1.0-2 (commit
   ``13e8ad94048404785916f083ae56f10cbd92c8f1``,
   ``repoc-0.1.0-2-x86_64.pkg.tar.zst``, SHA-256 ``c0aed8e5…``),
   ``/usr/share/repoc/license-policy.conf`` (SHA-256 ``0dd76f6a…``),
   ``/etc/ssl/cert.pem`` (118 Mozilla roots, SHA-256 ``7b991e1a…``), and
   ``lovelibc`` ``v2.0.2`` (``lovelibc-2.0.2.tar.gz``, SHA-256 ``d331f16b…``)
   in the 19-package verification suite
:Build files: ``containers/Containerfile.phase4``,
   ``containers/Containerfile.kernel-build``,
   ``containers/Containerfile.vm-test``, ``scripts/phase4/``
:Decisions: ADR 0003, ADR 0016, ADR 0017, ADR 0021, ADR 0023, ADR 0025,
   ADR 0029 to ADR 0041

Summary
=======

* ``/bin/sh`` is oksh 7.9 with five patches (ADR 0016). Bash is removed from
  the ``phase4`` image alongside the files that cannot run without it
  (ADR 0036).
* ``repoc`` 0.1.0-2 (ADR 0029, ADR 0031 to ADR 0034), ``/usr/share/repoc/license-policy.conf``,
  libcurl 8.23.0 (ADR 0040), and the 118-root Mozilla CA bundle at
  ``/etc/ssl/cert.pem`` (``docs/license-policy.rst``) are installed in both
  images from pinned SHA-256 digests.
* Init, device management, console ``getty``, system logging and kernel module
  tools (W13; ADR 0003, ADR 0017, ADR 0025, ADR 0037, ADR 0038) are installed
  and wired:

  * runit 2.3.1 provides ``/usr/sbin/runit``, ``runit-init``, ``utmpset``,
    ``runsv``, ``runsvdir``, ``runsvchdir``, ``sv``, ``svlogd`` and ``chpst``.
  * ``runit-curve`` 0.1.0-2 provides ``/usr/sbin/init -> runit-init``, stages
    ``/etc/runit/{1,2,3,ctrlaltdel}``, ``/etc/sv/{mdevd,syslogd,klogd,getty-tty1..6,getty-ttyS0}``,
    ``/var/service -> /etc/runit/runsvdir/current``, ``/service -> /var/service``,
    ``/etc/mdev.conf``, ``/etc/syslog.conf``, ``/etc/issue``, and the POSIX
    ``sh`` shutdown wrappers ``/usr/sbin/{halt,poweroff,reboot,shutdown}`` with
    section 8 ``mdoc`` manual pages.
  * mdevd 0.1.8.2 (built against static skalibs 2.16.0.0) runs with
    ``-C -O 4`` in stage 2 and two ``mdevd-coldplug -O 4`` barriers in stage 1
    so device nodes emitted asynchronously by modules loaded in pass 1 settle
    before ``fsck`` and ``mount -a``; ``plugd`` 1.0.5 replaces
    ``/usr/lib/libudev.so.1`` (linking ``libc.so.6`` only).
  * ``curio`` ``8cd2ab7c`` ports ``configure`` and ``scripts/*.sh`` to POSIX
    ``sh``, hardens and promotes ``getty``, ``modprobe``, ``syslogd`` and
    ``klogd`` from ``toys/pending`` to ``toys/other``, normalizes hyphens in
    ``rmmod``, adds nine clean-room section 8 manual pages (9/9
    ``mandoc -Tlint -Werror``), compiles with 0 warnings, links only
    ``libc.so.6`` and ``libm.so.6``, and passes 69/69 multicall, 19/19
    standalone and 19/19 ASAN+UBSAN applet tests.
  * ``remove-init.sh`` removes sysvinit 3.14 (19 files), systemd udev 257.8 and
    ``udev-lfs-20230818`` (167 files), sysklogd 2.7.2 (16 files), kmod 34.2
    (23 files), and ``64-ext4.rules`` (1 file), links ``getty``, ``killall5``,
    ``syslogd``, ``klogd``, ``modprobe``, ``insmod``, ``rmmod``, ``lsmod`` and
    ``modinfo`` in ``/usr/sbin`` to ``curio``, and rebuilds ``ldconfig`` and
    ``makewhatis``.

* All image, removal and live container checks pass with 0 failures
  (``run-w13-checks.sh``):

  * ``check-image.sh`` passes in ``phase4-shadow`` and ``phase4`` (0 failures),
    and the Phase 3 ``check-image.sh`` and ``check-removal.sh`` suites pass
    under oksh (0 failures).
  * ``check-removal.sh`` (bash removal) and ``check-init-removal.sh`` pass in
    ``phase4`` (0 failures): 0 leftover files from ``sysvinit.files``,
    ``udev.files``, ``sysklogd.files``, ``kmod.files`` and
    ``init-dependents.list``; whole-image ``ldd`` and ``readelf -d`` over all
    1,190 ELF files report 0 missing libraries and 0 ``NEEDED`` entries for
    ``libsyslog*``, ``libsystemd*`` or ``libkmod*``; ``ldd -r`` on ``findmnt``
    and ``lsblk`` reports 0 undefined symbols against ``plugd`` and both
    commands execute cleanly; ``pkg-config libudev`` succeeds while ``udev``,
    ``libsyslog`` and ``libkmod`` are absent; 0 unexpected dangling symlinks;
    ``shebang-scan.py`` reports 0 problems; ``whatis`` resolves ``runit``,
    ``sv``, ``halt``, ``poweroff``, ``reboot``, ``shutdown``, ``getty``,
    ``modprobe``, ``syslogd``, ``klogd`` and ``killall5`` and has no entries
    for ``inittab``, ``udevadm``, ``udevd`` or ``syslogp``.
  * ``tests/plugd-mdevd.sh`` verifies ``mdevd -O 4 -D 3 -f /etc/mdev.conf``
    rebroadcasting ``dummy0`` ``add`` and ``remove`` uevents on netlink group 4
    to a compiled ``plugd`` ``udev_monitor("udev")`` client.
  * Live PID-1 ``/usr/sbin/init`` (``runit-init``) containers boot through
    stage 1 into stage 2, supervise ``syslogd`` (``sv status syslogd`` via
    ``/service``), route ``AF_UNIX`` ``/dev/log`` messages by facility to
    ``/var/log/syslog``, ``/var/log/user.log`` and ``/var/log/auth.log``, and
    shut down cleanly through stage 3 on ``/usr/sbin/shutdown -h now`` and on
    ``SIGINT`` (``/etc/runit/ctrlaltdel``).

* The full 19-package verification (``run-all.sh`` and ``compare-passes.sh``;
  ``summary: OK``, exit 0) ran on a fresh ``phase3`` baseline, ``phase4-shadow``
  and ``phase4``, with ``lovelibc`` ``v2.0.2`` replacing musl 1.2.6 (ADR 0041):

  * Every build and install phase exited 0 across all 19 packages and all three
    passes.
  * Installed file lists equal the baseline's in every package. Installed file
    digests equal the baseline's apart from the nine archive-timestamp files
    that also differ between two baseline builds (``lovelibc``
    ``usr/local/lovelibc/lib/libc.a`` and eight ``binutils`` archives) and two
    ``curl`` files (``usr/bin/curl-config`` and ``usr/lib/libcurl.so.4.8.0``)
    that record ``/etc/ssl/cert.pem`` (present in ``phase4`` and absent in
    ``phase3``) and are byte-identical between ``shadow`` and ``removal``.
  * ``bzImage`` (``f407ca14b25d65b2b97c475d18b6fd29f94d98fa2e9d444d6ab40c4c9128b9e8``)
    and ``vmlinux`` (``ff3add107a5fbe98d9350966c2f101606aeda2c932b3cacdd49ecd03b9aa7e98``)
    are identical in all three passes.

Test suites
===========

* ``flex`` (114 PASS), ``xz`` (18 PASS), ``libffi`` (2,460 expected passes),
  ``libarchive`` (5 PASS), ``lovelibc`` (``verify-compat: PASS``: exported ABI
  symbols, IFUNCs, compatibility symlinks, and dynamic runtime smoke test),
  ``bzip2`` (``make test rc=0``), ``bash`` (86 tests), ``m4`` (366 total, 319
  PASS, 47 SKIP), ``libtool`` (4 PASS, 2 SKIP) and ``perl`` (2,915 files, same
  5 network-sandbox ``Net-Ping``/``todo`` files) match the baseline in both
  ``shadow`` and ``removal``.
* **Python.** The removal pass skips three tests that require ``/bin/bash``
  (``test_execute_zip2``, ``test_execute_zip64``, ``test_specific_shell``: 738
  skipped vs 735 in baseline and shadow). ``test_subprocess`` (``SIGPIPE``
  reset, ADR 0028) and ``test_posix`` fail identically across baseline, shadow
  and removal.
* **autoconf.** Under oksh, tests 156, 226 and 246 run and pass where the
  baseline skips them (560 passed / 49 skipped in shadow vs 557 / 52 in
  baseline); the removal pass skips test 1, which checks bash (559 passed / 50
  skipped).

Repository tools, oracle suites and published packages (W9, W10, W11)
=====================================================================

* ``repoc`` 0.1.0-2 (commit ``13e8ad94048404785916f083ae56f10cbd92c8f1``) and
  ``/usr/share/repoc/license-policy.conf`` (including the shipped ``MPL-2.0``
  data exception and notice marker for ``ca-certificates``) are installed in
  the Phase 4 image.
* ``repoc`` passes all unit, fuzz and integration tests under both ``-O2`` and
  ``-fsanitize=address,undefined`` (0 memory leaks, 0 undefined behaviour), and
  passes the host-side ``pacman`` black-box oracle suites (``docs/license-policy.rst``,
  ADR 0029, ADR 0035): ``test/oracle/arch-check.sh`` and
  ``test/oracle/db-check.sh`` inside ``localhost/curve-rsync/arch-ref:1``, and
  ``test/oracle/client-w4-check.sh`` (29/29 checks, including rejection of
  Arch's ``core.db`` under ``[core]`` with 3,041 closure violations and sync of
  all 15,598 Arch entries under non-``core`` sections).
* All 20 Phase 4 ``core`` Hugging Face recipe repositories pass two-directory
  ``repoc-build`` reproducibility (byte-identical ``.pkg.tar.zst`` output under
  ``SOURCE_DATE_EPOCH`` from an empty ``SRCDEST``), ``repoc-lint --repo core``,
  conflict-free co-installation into an empty root without ``--overwrite``, and
  ``repoc -Qkk`` (0 missing files, 0 altered files), and their 20 permissive
  ``.pkg.tar.zst`` packages and ``SHA256SUMS`` are published in
  ``curvelinux/curve-bin`` (commit ``215d79c9d355a8abef7096ebb42ad0d5fea1e3e8``)
  under ``packages/x86_64/``:

  * ``byacc`` 20260126-1 (SHA-256 ``c60b55f7…``)
  * ``ca-certificates`` 20261202-1 (SHA-256 ``10721fb7…``, ``ff82a99``)
  * ``credere`` 15.1.2.curve-1 (SHA-256 ``c93edbc7…``)
  * ``credere-awk`` 15.1.2.curve-1 (SHA-256 ``91571aad…``)
  * ``credere-diff`` 15.1.2.curve-1 (SHA-256 ``7b2301b7…``)
  * ``curio`` 0.8.15-2 (SHA-256 ``59183466…``, commit ``8cd2ab7c``)
  * ``filesystem`` 2026.12-1 (SHA-256 ``5efc6311…``, ``cc5f4d1``, ADR 0009)
  * ``libarchive`` 3.8.11-1 (SHA-256 ``fbaaa051…``, ``5700630``, ``--disable-acl``)
  * ``libcurl`` 8.23.0-1 (SHA-256 ``47d25935…``, ``curl`` recipe)
  * ``lovelibc`` 2.0.2-1 (SHA-256 ``597b69cb…``, coexisting ``/usr/lib/lovelibc``, ADR 0041)
  * ``mandoc`` 1.14.6-1 (SHA-256 ``239a731e…``, ``5a7b143``)
  * ``mdevd`` 0.1.8.2-1 (SHA-256 ``16a5bd9c…``)
  * ``msgc`` 0.1.0-1 (SHA-256 ``89c7b6ca…``, ``eae0480``, commit ``cf69a993``)
  * ``oksh`` 7.9-1 (SHA-256 ``3620eec6…``, ``28a7768``, ADR 0016)
  * ``plugd`` 1.0.5-1 (SHA-256 ``7a47ac22…``)
  * ``repoc`` 0.1.0-2 (SHA-256 ``c0aed8e5…``, ``76c8d94``, commit ``13e8ad94``)
  * ``runit`` 2.3.1-1 (SHA-256 ``15851b87…``)
  * ``runit-curve`` 0.1.0-2 (SHA-256 ``9b60987c…``)
  * ``skalibs`` 2.16.0.0-1 (SHA-256 ``965bb06e…``)
  * ``texforge`` 0.1.0-1 (SHA-256 ``5b994f37…``, ``464fef1``, commit ``d869123b``)

* Recipe-only repositories (no binaries distributed):

  * ``extra`` (``curvelinux/extra``) and ``gawk`` 5.4.2-1 (ADR 0019, ADR 0020).
  * ``rev`` (``curvelinux/rev``, commit ``9a2503dd10c07ef5a5dcbf30fe387dd5c817b782``,
    ADR 0030): 63 ``<pkg>/PKGBUILD`` subdirectories and ``index.tsv`` covering
    every unreplaced LFS component remaining in ``phase4`` (tracked in
    ``scripts/phase4/rev/packages.list`` and indexed by
    ``scripts/phase4/rev/make-rev-index.sh``). All 63 recipes pass ``oksh -n``
    and ``repoc-lint --repo rev``; ``repoc-lint --repo core`` and ``repoc-add``
    enforce strict ``core`` binary / ``rev`` recipe separation; and
    representative packages (``iana-etc``, ``zlib``, ``m4``) build cleanly into
    local ``.src.tar.zst`` and ``.pkg.tar.zst`` archives.

Kernel-build and VM test containers (ADR 0021, ADR 0023, ADR 0035)
==================================================================

Neither ``curve/kernel-build`` nor ``curve/vm-test`` is shipped or used as a
parent of any ``curve/base`` image. Both are built from
``localhost/curve/base:phase4`` (``4d0e73ae5d97``) without network access from
pinned SHA-256 source archives, and their contents are recorded here before VM
test execution (ADR 0035 item 2).

* ``localhost/curve/kernel-build:latest`` (image ID ``b51847df36ba``,
  ``containers/Containerfile.kernel-build``, ``scripts/phase4/kernel-build/``):

  * Removes GNU ``bison`` and ``yacc``, GNU ``m4``, ``elfutils`` ``libelf`` and
    headers, and GNU ``binutils`` development headers and links (``bfd.h``,
    ``dis-asm.h``, ``libopcodes.{so,a}``, ``libbfd.{so,a}``); ``bash`` is
    already absent from ``phase4`` and ``/bin/sh`` is ``oksh``.
  * Installs under ``/opt/curve/kernel-build`` and ``/usr/lib``: ``byacc``
    20260126 (public domain, ``byacc-20260126.tgz``, SHA-256 ``b618c5fb…``)
    behind the 0BSD ``bison`` front-end script; unpatched OpenBSD ``m4``
    (``om4-6.7``, commit ``db1c369dac8768fbbe26000614e27a42b08c8f56``, ISC /
    BSD-2-Clause / BSD-3-Clause, SHA-256 ``f4006670…``); ``elftoolchain``
    ``libelf`` (commit ``f7e9afc6f9ad0d84ea73b4659c5d6d13275d2306``,
    BSD-2-Clause / BSD-3-Clause, SHA-256 ``3d9e0513…``) with the three-line
    ``gelf_update_symshndx`` NULL extended-index patch; ``kmod`` 34.2
    (``kmod-34.2.tar.xz``, GPL-2.0-or-later, SHA-256 ``5a5d5073…``) staged as
    ``depmod`` only while ``modprobe``, ``insmod``, ``rmmod``, ``lsmod`` and
    ``modinfo`` remain links to ``curio``; and the single-purpose 0BSD
    ``rsync`` script for ``make headers_install`` (ADR 0021).
  * Passes all 28 checks in ``scripts/phase4/kernel-build/check-image.sh`` and
    builds the guest Linux 6.16.1 kernel (``bzImage`` SHA-256
    ``6d53eec53227ad858607dac9eb64a1c5361685b1e3d9ca56d7804bb4fe2d28b6``,
    ``vmlinux`` SHA-256
    ``d6544ff07d9c73d989fb5f9216d61a268d8a83694f1cc8f43b1e42c547224ba7``, 29
    uncompressed ``.ko`` modules with ``CONFIG_MODVERSIONS=y``, ``depmod``
    indexes, and 1,018 UAPI headers via the ADR 0021 ``rsync`` script;
    ``tools/objtool/objtool`` links ``libelf.so.1`` and ``libc.so.6`` only).

* ``localhost/curve/vm-test:latest`` (image ID ``484d3a2698a4``,
  ``containers/Containerfile.vm-test``, ``scripts/phase4/vm/``):

  * Adds only ``/etc/ld.so.conf.d/vm-test.conf`` and 294 files under
    ``/opt/curve/vm-test`` (listed in ``/opt/curve/vm-test/MANIFEST.txt`` inside
    the image; static archives, C headers, pkg-config files and documentation
    removed):

    * ``pcre2`` 10.45 (BSD-3-Clause, ``pcre2-10.45.tar.bz2``, SHA-256
      ``21547f35…``): ``libpcre2-8.so.0.14.0``, ``libpcre2-posix.so.3.0.6``,
      ``pcre2-config``, ``pcre2grep``, ``pcre2test``.
    * ``pixman`` 0.46.4 (MIT, ``pixman-0.46.4.tar.gz``, SHA-256 ``d09c44eb…``):
      ``libpixman-1.so.0.46.4``.
    * ``glib`` 2.84.4 (LGPL-2.1-or-later, ``glib-2.84.4.tar.xz``, SHA-256
      ``8a9ea109…``, required runtime library of QEMU under the QEMU test-time
      exception of ``docs/license-policy.rst`` and ADR 0035, built with
      ``-Dlibelf=disabled``): ``libglib-2.0.so.0.8400.4``,
      ``libgobject-2.0.so.0.8400.4``, ``libgio-2.0.so.0.8400.4``,
      ``libgmodule-2.0.so.0.8400.4``, ``libgthread-2.0.so.0.8400.4``,
      ``libgirepository-2.0.so.0.8400.4``, companion ``gio``/``glib`` utilities
      and ``glib20.mo`` catalogs.
    * ``qemu`` 10.0.2 (GPL-2.0-only, LGPL-2.1-or-later, and bundled BSD/MIT
      firmware; ``qemu-10.0.2.tar.xz``, SHA-256 ``ef786f23…``; host-side
      test-time-only exception of ADR 0035 and ``docs/license-policy.rst``;
      ``distlib-0.3.9-py2.py3-none-any.whl``, PSF-2.0, SHA-256 ``47f8c22f…``,
      is unpacked only in the discarded ``build`` stage for QEMU's ``mkvenv``):
      ``bin/qemu-system-x86_64`` (configured with
      ``--target-list=x86_64-softmmu --without-default-features --enable-tcg
      --enable-kvm --enable-system --enable-tools --enable-pixman``),
      ``bin/{qemu-img,qemu-io,qemu-nbd,qemu-edid,qemu-pr-helper,qemu-storage-daemon,qemu-vmsr-helper}``,
      ``libexec/qemu-bridge-helper``, and ``share/qemu/*`` BIOS, EFI ROM and
      keymap data files.

VM boot, device, console and shutdown verification (W14; ADR 0035)
==================================================================

``scripts/phase4/vm/make-rootfs.sh`` assembles an unprivileged ``rootfs.ext4``
(1 GiB, installing the 11 built Curve ``core`` packages ``curio``, ``credere``,
``credere-awk``, ``credere-diff``, ``libcurl``, ``repoc``, ``plugd``, ``mdevd``,
``runit``, ``runit-curve`` and ``lovelibc`` into the local ``repoc`` database
plus the 29 uncompressed Linux 6.16.1 ``.ko`` modules), an unclean-marked
``data.ext4`` (32 MiB, ``s_state = 0`` to force stage-1 ``fsck`` recovery), and
``swap.img`` (32 MiB). ``scripts/phase4/vm/run-w14.sh`` and
``scripts/phase4/vm/run-vm-tests.py`` boot the guest under QEMU 10.0.2 inside
``localhost/curve/vm-test`` (passing ``/dev/kvm`` when present, falling back to
TCG otherwise) across three consecutive real boots, passing all 12 checks with
0 failures:

* **Real kernel boot and stage-1 initialisation.** Linux 6.16.1 boots
  ``init=/sbin/init`` (``runit-init``); ``/etc/runit/1`` mounts ``/proc``,
  ``/sys``, ``/dev`` (``devtmpfs``), ``/dev/pts`` (``devpts``), ``/dev/shm``
  (``tmpfs``) and ``/run`` (``tmpfs``), repairs the unclean ``data.ext4``
  volume with ``fsck -A -T -a``, remounts ``/`` read-write, mounts
  ``/mnt/data`` (``/dev/vdb``) from ``/etc/fstab``, activates swap on
  ``/dev/vdc``, reads the virtual RTC with ``hwclock -r``, applies
  ``/etc/sysctl.conf`` (``kernel.domainname = curve.vm``), sets
  ``/etc/hostname`` (``curve-vm``) and brings ``lo`` up.
* **Coldplug defect caught and fixed.** On the initial VM run with
  ``runit-curve`` 0.1.0-1, child device uevents (``snd/controlC0``,
  ``dri/card0``) emitted asynchronously after ``mdevd-coldplug`` triggered PCI
  ``$MODALIAS`` module loads arrived while stage-1 ``mdevd`` was exiting and
  before stage-2 ``mdevd`` opened its netlink socket, leaving those nodes at
  ``devtmpfs`` ``root:root 0600``. ``runit-curve`` 0.1.0-2 adds a second
  ``mdevd-coldplug -O 4`` barrier in ``/etc/runit/1`` and ``-C`` to stage-2
  ``/etc/sv/mdevd/run``. Re-running verified ``/etc/mdev.conf`` ownership and
  modes across ``/dev/{null,zero,urandom}`` (``root:root 0666``), ``/dev/tty2``
  (``root:tty 0620``), ``/dev/ttyS1`` (``root:dialout 0660``),
  ``/dev/vd{a,b,c}`` (``root:disk 0660``), ``/dev/snd/controlC0``
  (``root:audio 0660``), ``/dev/dri/card0`` (``root:video 0660``) and
  ``/dev/input/event0`` (``root:input 0660``).
* **Kernel module ``$MODALIAS`` autoloading and ``curio`` module applets.**
  Stage-1 coldplug automatically loaded ``virtio_net``, ``usbhid``,
  ``snd_hda_intel``, ``snd_hda_codec_generic``, ``virtio_gpu`` and
  ``virtio_rng`` through ``@modprobe -q -b "$MODALIAS"``; interactive
  ``modinfo dummy``, ``modprobe dummy``, ``lsmod``, ``modprobe -r dummy``,
  ``insmod .../dummy.ko`` and ``rmmod dummy`` all succeeded.
* **Service supervision, ``klogd`` to ``syslogd``, and live ``repoc -Qkk``.**
  All ten supervised services (``mdevd``, ``syslogd``, ``klogd``,
  ``getty-tty1..6``, ``getty-ttyS0``) report ``run:`` under ``sv status``;
  ``curio klogd`` forwards live ``/proc/kmsg`` lines into ``curio syslogd``
  (populating ``/var/log/kern.log`` and ``/var/log/syslog``); and ``repoc -Q``
  and ``repoc -Qkk`` verify the installed Curve ``core`` packages inside the
  running guest.
* **``plugd`` enumeration and live QMP USB hotplug.**
  ``plugd-vm-probe`` (linked against ``plugd`` ``libudev.so.1`` and
  ``libc.so.6`` only) enumerated ``block`` (``/dev/vd{a,b,c}``,
  ``DEVTYPE=disk``), ``net`` (``virtio_net``), ``usb`` (``usb-tablet``,
  ``ID_VENDOR_ID=0627``, ``ID_MODEL_ID=0001``), ``input`` filtered by
  ``udev_enumerate_add_match_parent()`` (``/dev/input/event*``,
  ``ID_INPUT=1``), ``sound`` (``SOUND_INITIALIZED=1``) and ``drm``
  (``/dev/dri/card0``, ``ID_SEAT=seat0``), and received live ``add`` and
  ``remove`` ``usb``/``input`` uevents over ``udev_monitor("udev")`` (netlink
  group 4 rebroadcast by ``mdevd -O 4``) during QMP ``device_add`` /
  ``device_del`` of a virtual ``usb-kbd`` device.
* **Console ``getty`` + ``/bin/login`` on ``tty1`` and ``ttyS0``.**
  ``curio getty`` expanded ``/etc/issue`` (``Curve Linux 6.16.1 (ttyS0)`` and
  ``(tty1)``), authenticated interactive logins through ``/bin/login`` on
  serial ``ttyS0`` and on virtual console ``tty1`` (driven via QMP
  ``send-key`` and checked via ``/dev/vcs1``), recorded ``utmp``/``wtmp``
  entries, cleared them on logout through ``utmpset -w``, and respawned both
  ``getty-tty1`` and ``getty-ttyS0`` under ``runsv`` with fresh PIDs.
* **Stage-3 shutdown, reboot, Ctrl-Alt-Del and clean ext4 unmount.**
  Console ``Ctrl-Alt-Del`` (QMP ``send-key`` ``ctrl-alt-delete``) ran
  ``/etc/runit/ctrlaltdel`` and stage 3 (saving ``/var/lib/runit/random-seed``
  mode ``0600`` and persisting ``/mnt/data``) and booted into Boot 2;
  ``/usr/sbin/reboot`` rebooted cleanly through stage 3 into Boot 3;
  ``/usr/sbin/poweroff`` ran stage 3 (``killall5``, ``swapoff -a``,
  ``umount -a``, ``mount -o remount,ro /``) and exited QEMU with status 0; and
  offline ``e2fsck -fn`` and ``dumpe2fs -h`` confirmed ``Filesystem state:
  clean`` with 0 errors on both ``rootfs.ext4`` and ``data.ext4``.
