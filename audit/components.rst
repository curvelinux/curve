.. SPDX-License-Identifier: 0BSD

=========================
Phase 0 component audit
=========================

:Status: Verified against ``license-verification.rst``. Components that the
         verification does not cover are marked ``unverified``; for GNU
         packages that Curve replaces, verifying the license is not needed. Decisions
         are recorded in ADR 0001 through ADR 0016 (``docs/decisions/``).

Legend
======

``keep``
    The component is already permissive.

``adopt``
    Use an existing permissive project.

``fork``
    Extend a permissive fork.

``new``
    Write a clean-room implementation.

``exc``
    Approved exception.

``open``
    Undecided.

``drop``
    Not used, or made unnecessary by another mechanism. Nothing replaces
    it as a package.

Components
==========

The license column gives the SPDX expression recorded in
``license-verification.rst``. The notes give the replacement and the build
or packaging conditions that apply.

.. list-table::
   :header-rows: 1
   :widths: 18 24 10 48

   * - Target
     - Verified license
     - Action
     - Replacement and notes
   * - filesystem
     - 0BSD
     - new
     - Curve's own package (ADR 0009).
   * - glibc
     - unverified
     - fork
     - Replaced in Phase 6 by ``lovelibc`` ``v2.0.2`` (MIT, ``5591a2bc``,
       ``audit/phase6-verification.rst``, ADR 0041, ADR 0044).
   * - bash
     - unverified
     - adopt
     - oksh is ``/bin/sh`` (ADR 0016). dash and mksh are not used. bash is
       allowed only as a fallback in ``curve/kernel-build`` (ADR 0023).
   * - coreutils
     - 0BSD (``curio``)
     - fork
     - ``curio`` (Toybox 0.8.15 fork), in ``/opt/curve/bin``. 94 names have a
       link in ``/usr/bin`` or ``/usr/sbin``: 89 to ``curio`` and 5 to
       ``credere`` (``join``, ``pathchk``, ``sort``, ``stdbuf`` and
       ``unexpand``, FreeBSD programs). 10 programs are dropped: ``b2sum``,
       ``basenc``, ``chcon``, ``dircolors``, ``numfmt``, ``pinky``, ``pr``,
       ``ptx``, ``runcon`` and ``sum``. ``dir`` and ``vdir`` are ``curio``
       applets. ``libstdbuf.so`` is in ``/opt/curve/lib``.
       FreeBSD ``pr`` is BSD-4-Clause and is not used. The applets that
       link ``libcrypt`` (LGPL) are off. ``sort`` is built without ``libcrypto``.
       Done in Phase 3 (``audit/phase3-verification.rst``, ADR 0028).
   * - file
     - BSD-2-Clause
     - keep
     - Verified PASS. No replacement.
   * - findutils
     - BSD-2-Clause and BSD-3-Clause; public domain (``getdate.y``)
     - adopt
     - FreeBSD ``find`` and ``xargs`` from ``credere`` (the chimerautils
       fork), with ACL support removed so that ``libacl`` and ``libattr``
       (LGPL) are not linked, and ``strnsubst.c`` replaced by a 0BSD file.
       ``locate`` and ``updatedb`` are dropped. Done in Phase 3
       (``audit/phase3-verification.rst``, ADR 0028).
   * - gawk
     - Lucent Technologies notice (``awk`` of ``credere``)
     - adopt
     - FreeBSD ``awk`` (onetrue-awk) from ``credere``, under the Lucent
       Technologies notice permitted by ADR 0014; the parser is generated
       with byacc. The ``AWK`` applet of ``curio`` is off (Toybox ``awk``
       rejects a literal ``{`` in a regular expression). ``gawk``, ``gawkbug``
       and the gawk extensions are removed; ``gawk`` moves to ``extra``
       (ADR 0019). Done in Phase 3 (``audit/phase3-verification.rst``).
   * - grep
     - BSD-2-Clause and BSD-3-Clause
     - adopt
     - FreeBSD ``grep`` with ``egrep`` and ``fgrep`` (links) from ``credere``.
       The ``curio`` ``grep``, ``egrep`` and ``fgrep`` applets are off. Done in
       Phase 3 (``audit/phase3-verification.rst``, ADR 0028).
   * - procps-ng
     - 0BSD (``curio``)
     - fork
     - ``curio`` provides ``ps``, ``pgrep``, ``pkill``, ``pidof``, ``free``,
       ``uptime``, ``vmstat``, ``top``, ``w``, ``watch``, ``pmap``, ``pwdx``
       and ``sysctl`` (13 links). procps-ng is not ported, and ``libproc2``
       is removed because no other file links it. ``kill`` stays with
       util-linux. ``hugetop``, ``pidwait``, ``slabtop`` and ``tload`` are
       dropped. Done in Phase 3 (``audit/phase3-verification.rst``).
   * - sed
     - 0BSD (``curio``)
     - fork
     - ``curio`` ``sed`` with the GNU extensions that the package builds use.
       Done in Phase 3 (``audit/phase3-verification.rst``).
   * - tar
     - BSD-2-Clause
     - adopt
     - ``bsdtar`` (libarchive 3.8.11), in ``/opt/curve/bin`` with ``bsdcpio``,
       ``bsdcat`` and ``bsdunzip`` (ADR 0027). Verified PASS: BSD-2-Clause,
       with BSD-3-Clause, public domain, and Apache-2.0 (BLAKE2) files.
       Built ``--disable-acl`` so that ``libacl`` and ``libattr`` (LGPL) are
       not linked. ``rmt`` is dropped. Done in Phase 2
       (``audit/phase2-verification.rst``).
   * - gettext
     - unverified
     - new
     - ``lovelibc`` ``libintl`` (ADR 0041) plus ``msgc`` (installed in Phase 1).
       The remaining GNU ``gettext`` libraries (``libtextstyle``,
       ``libgettextlib``, ``libgettextsrc``, ``libgettextpo``, ``libasprintf``,
       ``preloadable_libintl.so``) are removed in Phase 5
       (``audit/phase5-verification.rst``, ADR 0043).
   * - pciutils
     - unverified
     - fork
     - ``curio`` lspci.
   * - psmisc
     - 0BSD (``curio``)
     - fork
     - ``curio`` ``killall``, ``pstree`` and ``fuser``. Toybox has no
       ``pstree`` or ``fuser``; both are new applets written for ``curio``.
       ``peekfd``, ``prtstat``, ``pslog`` and ``pstree.x11`` are dropped. Done
       in Phase 3 (``audit/phase3-verification.rst``).
   * - shadow
     - BSD-3-Clause
     - fork
     - Replaced and removed in Phase 6 (``audit/phase6-verification.rst``,
       ADR 0028, ADR 0044). ``curio`` 0.8.15-5 provides ``login``,
       ``passwd``, ``su``, ``chsh``, ``sulogin``, ``mkpasswd``, and
       ``getty`` against ``lovelibc`` ``crypt()`` and ``utmpx``.
   * - util-linux
     - 0BSD (``curio``); BSD-3-Clause AND 0BSD (``libuuid``)
     - new
     - Replaced in Phase 7 (``audit/phase7-verification.rst``). ``curio``
       0.8.15-8 (``a4421fac``) provides 33 ``util-linux`` replacement applets
       (including ``mount``, ``umount``, ``swapon``, ``swapoff`` with
       ``UUID=``/``LABEL=`` resolution, ``mkswap``, ``fsck``, ``fdisk``,
       ``partprobe``, ``hexdump``, ``column``, ``flock``, ``getopt``,
       ``hwclock``, ``blkid``, ``losetup``, ``setsid``, ``pivot_root``, and
       ``switch_root``). Standalone ``libuuid`` 2.41.1-1 extracts only the
       audited BSD-3-Clause ``libuuid/`` sources with 0BSD compatibility
       headers and zero GPL ``libcommon`` dependency. ``util-linux`` is removed
       from ``rev``.
   * - dosfstools
     - 0BSD (``curio``)
     - new
     - Replaced in Phase 7 by clean-room 0BSD ``mkdosfs`` (``mkfs.vfat`` and
       ``mkfs.fat``) in ``curio`` 0.8.15-8 (``a4421fac``,
       ``audit/phase7-verification.rst``), formatting FAT32/FAT16 boot
       partitions without GPL ``dosfstools``.
   * - arch-install-scripts
     - 0BSD (``curve-install-scripts``)
     - new
     - Replaced in Phase 7 by clean-room 0BSD ``curve-install-scripts``
       0.1.0-1 (``ce0aaba9``, ``audit/phase7-verification.rst``), providing
       ``curvestrap``, ``curve-chroot``, and ``genfstab`` in POSIX ``oksh``
       for ``repoc``-based bare-disk installation.
   * - bzip2
     - bzip2-1.0.6
     - keep
     - Permitted under ADR 0013. Program and library are kept. The scripts
       ``bzdiff``, ``bzgrep`` and ``bzmore``, their four links and their
       manual pages are removed in Phase 2, because they are adapted from
       GNU gzip scripts and carry no verifiable license. The names are links
       to the FreeBSD ``zdiff``, ``zgrep`` and ``zmore`` (ADR 0027).
   * - gzip
     - BSD-2-Clause, BSD-3-Clause (scripts: ISC-style and BSD-2-Clause)
     - adopt
     - FreeBSD ``gzip`` from chimerautils 15.1.2, with ``gunzip``, ``zcat``,
       ``uncompress``, ``zdiff``, ``zcmp``, ``zmore``, ``zless``, ``znew``,
       ``zforce``, ``gzexe`` and the ``zgrep`` family (ADR 0027). Done in
       Phase 2. ``pigz`` (Zlib, verified PASS; bundled ``zopfli/`` is
       Apache-2.0) is not part of Phase 2.
   * - xz
     - 0BSD
     - keep
     - PASS-with-conditions:

       * configure with ``--disable-scripts``, so the GPL-2.0-or-later
         ``xzgrep``, ``xzdiff``, ``xzless``, and ``xzmore`` scripts are not
         built;
       * build against ``lovelibc`` or glibc, which provide ``getopt_long``, and
         confirm that ``lib/getopt*`` (LGPL-2.1-or-later) is not linked;
       * do not ship ``extra/``.

       Phase 2: the LFS 5.8.1 build is kept, and its four scripts, ten
       links and their manual pages are deleted in the removal stage. A
       later ``xz`` is built with ``--disable-scripts``. The script names
       are links to the FreeBSD ``zdiff``, ``zmore`` and ``zgrep``.
   * - pacman
     - unverified
     - new
     - ``repoc`` 0.1.0, written clean-room in C99 (ADR 0004, ADR 0029).
       Packages use the ``.pkg.tar.zst`` format, written with ``bsdtar``.
       Recipes are restricted to POSIX ``sh``. Installed in Phase 4
       (``audit/phase4-verification.rst``).
   * - init (sysvinit)
     - unverified
     - adopt
     - runit 2.3.1 (BSD-3-Clause, verified PASS) with ``runit-curve`` 0.1.0
       (0BSD) and ``curio`` ``getty``, ``syslogd``, ``klogd`` and ``killall5``
       (ADR 0003, ADR 0037, ADR 0038). sysvinit and sysklogd are removed in
       Phase 4 (W13).
   * - device manager
     - ISC (mdevd)
     - adopt
     - mdevd 0.1.8.2 (ADR 0017, ADR 0037), run in stage 1 with
       ``mdevd-coldplug -O 4`` and supervised in stage 2. Built against static
       skalibs 2.16.0.0 (ISC). systemd's udev is removed in Phase 4 (W13).
   * - libudev
     - ISC and 0BSD (``plugd``)
     - fork
     - ``plugd`` 1.0.5, a fork of libudev-zero 1.0.5 with Curve patches, used
       with ``mdevd -O 4`` (ADR 0025, ADR 0037). Installed as
       ``/usr/lib/libudev.so.1`` in Phase 4 (W12, W13).
   * - bootloader (BIOS and UEFI)
     - BSD-2-Clause AND 0BSD AND MIT AND Apache-2.0 AND CC0-1.0
     - adopt
     - Packaged as ``limine`` 12.11.3-1 in ``core`` in Phase 7 (ADR 0015,
       ``audit/phase7-verification.rst``). Compiles ``/usr/bin/limine``
       natively against ``lovelibc`` and ships BIOS/UEFI loaders together with
       ``/usr/share/licenses/limine/LICENSE`` and ``3RDPARTY.md`` (the BIOS
       stage 1 derives from CC-BY-3.0 code relicensed under BSD-2-Clause,
       accepted under ADR 0015).
   * - iputils
     - Mixed: BSD-3-Clause (ping, clockdiff); GPL-2.0-or-later (arping,
       tracepath)
     - fork
     - Dropped. Replaced by ``curio`` ping (Toybox ping, 0BSD). Because
       ``curio`` ping replaces it, the open question about
       ``iputils_common.c`` (no license notice) does not arise.
   * - iproute2
     - unverified
     - fork
     - Replaced and removed in Phase 6 by ``curio``'s ``ip`` applet
       (``audit/phase6-verification.rst``, ADR 0018, ADR 0044).
   * - rsync
     - ISC AND BSD-2-Clause AND BSD-3-Clause AND LicenseRef-Public-Domain
       (``orsync``)
     - fork
     - Packaged as ``orsync`` 0.5.0.20260730-1 in ``core`` in Phase 7
       (ADR 0022, ``audit/phase7-verification.rst``), built natively against
       ``lovelibc`` ``<fts.h>`` (ADR 0041) with unused BSD-4-Clause/IBM compat
       code removed, providing ``/usr/bin/orsync`` and ``/usr/bin/rsync``.
       GNU ``rsync`` 3.4.1 is offered as an opt-in recipe in ``extra``. Kernel
       ``headers_install`` uses the single-purpose shell script (ADR 0021).
   * - autoconf, automake
     - unverified
     - drop
     - Not shipped. Builds use pre-generated ``configure`` scripts (ADR
       0006). The generated build scripts are a build-time-only exception
       (ADR 0011).
   * - binutils
     - Apache-2.0 WITH LLVM-exception AND NCSA
     - adopt
     - LLVM binary utilities and ``lld`` 23.1.7 (``curvelinux/llvm``
       ``4b4f549``), with compatibility links in ``/usr/bin`` and a 0BSD
       ``/usr/bin/as`` wrapper over ``clang -c -x assembler``. GNU ``binutils``
       2.45 is removed in Phase 5 (``audit/phase5-verification.rst``, ADR 0012,
       ADR 0043).
   * - bison
     - LicenseRef-Public-Domain
     - adopt
     - ``byacc`` 20260126-2 (public domain, verified PASS;
       ``curvelinux/byacc`` ``5aefab0``). The kernel build also uses
       ``byacc``, behind a 0BSD ``bison`` front end (ADR 0023). GNU ``bison``
       3.8.2 is removed in Phase 5 (``audit/phase5-verification.rst``,
       ADR 0043).
   * - debugedit
     - unverified
     - drop
     - Eliminated by ``-ffile-prefix-map``. No package is installed.
   * - fakeroot
     - unverified
     - drop
     - Eliminated by user namespaces and ``bsdtar`` mtree ownership (ADR
       0004). No package is installed.
   * - flex
     - BSD-3-Clause-flex AND 0BSD
     - keep
     - PASS-with-conditions:

       * configure with ``--disable-nls --disable-static``;
       * replace ``src/gettext.h`` (LGPL-2.0-or-later, always included by
         ``src/flexdef.h``) with ``msgc``'s 0BSD ``gettext.h``;
       * flex uses ``om4`` 6.7 (which supports ``-P``);
       * ``tools/git2cl`` (GPL maintainer script) is not built.

       Packaged as ``flex`` 2.6.4-1 in ``core`` (``curvelinux/flex``
       ``12dd111``) in Phase 5 (``audit/phase5-verification.rst``, ADR 0043).
   * - gcc
     - Apache-2.0 WITH LLVM-exception AND NCSA
     - adopt
     - Self-hosted ``clang``, ``compiler-rt``, ``libunwind`` and ``libc++``
       (with ``libc++abi``) 23.1.7-2 (``curvelinux/llvm`` ``4b4f549``;
       ADR 0012, ADR 0043), with ``/usr/lib/libgcc_s.so.1 -> libunwind.so.1``
       exporting ``__gcc_personality_v0`` for transitional glibc
       ``pthread_cancel()``. ``gcc`` 15.2.0, ``gmp``, ``mpfr``, ``mpc`` and
       ``gperf`` are removed in Phase 5 (``audit/phase5-verification.rst``).
   * - groff
     - unverified
     - adopt
     - mandoc (ISC, with BSD-2-Clause and BSD-3-Clause compat files; verified
       PASS).
   * - libtool
     - MIT
     - adopt
     - ``slibtool`` 0.7.4-1 (MIT, verified PASS; ``curvelinux/slibtool``
       ``f8da1d8``). GNU ``libtool`` 2.5.4 and ``libltdl`` are removed in
       Phase 5 (``audit/phase5-verification.rst``, ADR 0043).
   * - m4
     - ISC AND BSD-2-Clause AND BSD-3-Clause
     - adopt
     - OpenBSD ``m4`` (``om4`` 6.7-1, verified PASS; ``curvelinux/om4``
       ``b00dcbe``). GNU ``m4`` 1.4.20 is removed in Phase 5
       (``audit/phase5-verification.rst``, ADR 0043).
   * - make
     - BSD-3-Clause AND BSD-2-Clause
     - adopt
     - ``bmake`` 20260912-1 (verified PASS; ``curvelinux/bmake``
       ``c8c5859``, ADR 0024). ``samurai`` 1.3-1 (ISC AND Apache-2.0 AND MIT,
       verified PASS; ``curvelinux/samurai`` ``654f91e``) replaces C++
       ``ninja``, and ``cmake`` 4.5.1-1 (BSD-3-Clause, verified PASS;
       ``curvelinux/cmake`` ``0f36e47``, ADR 0042) is packaged in ``core``.
       GNU ``make`` 4.4.1 is removed from ``curve/base:phase5`` and kept only
       inside ``curve/kernel-build`` (``audit/phase5-verification.rst``,
       ADR 0023, ADR 0043).
   * - patch
     - BSD-1-Clause (Larry Wall), BSD-3-Clause (``mkpath.c``)
     - adopt
     - FreeBSD ``patch`` from chimerautils 15.1.2 with the Curve patch series
       (``scripts/phase2/patches/``). Exception: ADR 0026. ``backupfile.[ch]``
       is replaced by a 0BSD file. ``curio`` ``patch`` cannot apply the LFS
       patches (it does not take ``-Np1``).
   * - diffutils
     - ISC, BSD-2-Clause, BSD-3-Clause, public domain; Caldera license in
       ``diffreg.c`` and ``diff3.c``
     - adopt
     - FreeBSD ``diff``, ``diff3``, ``sdiff`` and ``cmp`` from chimerautils
       15.1.2 with the Curve patch series. Exception: ADR 0026. ``xmalloc.[ch]``
       is replaced by a 0BSD file. ``curio`` ``diff`` is pending upstream and
       lacks too many options.
   * - pkgconf
     - ISC
     - keep
     - PASS-with-conditions: do not install ``pkg.m4``. It is GPL-2.0-or-later
       WITH Autoconf-exception, and ``meson.build:535`` installs it to
       ``share/aclocal``. ADR 0006 does not use ``aclocal``, so nothing needs
       it.
   * - sudo
     - ISC, with BSD-2-Clause, BSD-3-Clause, and Zlib files
     - keep
     - Packaged in Phase 8 (``sudo`` 1.9.17p2-1 in ``core``, built without PAM
       against ``lovelibc`` shadow crypt, ``%wheel`` enabled;
       ``audit/phase8-verification.rst``), alongside ``opendoas`` 6.8.2-1
       (``ISC``).
   * - texinfo
     - unverified
     - new
     - ``texforge``.
   * - which
     - unverified
     - fork
     - ``curio``.
   * - readline
     - unverified
     - adopt
     - Replaced and removed in Phase 6 by ``libedit`` (BSD-3-Clause,
       ``curvelinux/libedit``, ``audit/phase6-verification.rst``,
       ADR 0044).
   * - kmod
     - unverified
     - fork
     - ``curio`` ``modprobe``, ``insmod``, ``rmmod``, ``lsmod`` and
       ``modinfo`` (0BSD, ``curio`` ``8cd2ab7c``, ADR 0038). kmod 34.2 is
       removed from the base image in Phase 4 (W13); ``depmod`` stays in
       ``curve/kernel-build`` (ADR 0023).
   * - e2fsprogs
     - 0BSD (``ext4tools``)
     - new
     - Replaced in Phase 7 by clean-room 0BSD C11 ``ext4tools`` 0.1.0-1
       (``1e3bfede``, ``audit/phase7-verification.rst``), providing
       ``mkfs.ext4``/``mke2fs`` (with ``-d``), five-pass
       ``fsck.ext4``/``e2fsck``, ``dumpe2fs``, ``debugfs``, and ``e2label``.
       ``e2fsprogs`` is removed from ``rev``.
   * - bc
     - BSD-2-Clause (Gavin Howard bc)
     - adopt
     - Gavin Howard bc (BSD-2-Clause, verified PASS). ``scripts/ministat.c``
       is Beerware but is a developer tool and is not built. The GNU bc
       exception in ``license-policy.rst`` applies only if no permissive bc
       is sufficient.
   * - dash
     - BSD-3-Clause; GPL-2.0-or-later (``src/mksignames.c``)
     - drop
     - FAIL as distributed. Not used. oksh is ``/bin/sh`` (ADR 0016).
       ``mksignames.c`` comes from GNU Bash, and its output is linked into
       dash.
