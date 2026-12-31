.. SPDX-License-Identifier: 0BSD

=======
Roadmap
=======

Curve bootstraps from Linux From Scratch in nine phases. Phases 0–6
build the base system. Phases 7 and 8 assemble the console and graphical
live images. Each phase requires verification in rootless Podman.

The linked reports record the versions, image IDs and test results for
each build. For the current build scripts, see the
`workspace guide <workspace.rst>`_.

Phase 0: Environment and audit
==============================

#. Build the ``curve/lfs-host`` image and LFS 12.4 SysV, chapters 5–8. Tag
   the result ``curve/base:phase0``.
#. Verify each base and base-devel component's license against its source
   tree (``audit/license-verification.rst``).
#. Gather the GNU-only flags used by the stress-test packages' build
   systems (``audit/gnu-flags.rst``).
#. Complete the component audit (``audit/components.rst``).

`Phase 0 verification <../audit/phase0-build.rst>`_

Phase 1: Command-line tools and build helpers
=============================================

.. list-table::
   :header-rows: 1
   :widths: 20 80

   * - Component
     - Replacement or build choice
   * - ``which``
     - ``curio``
   * - ``groff``
     - mandoc
   * - ``texinfo``
     - ``texforge``
   * - ``gettext``
     - ``lovelibc`` ``libintl`` (ADR 0041; musl ``libintl`` in earlier plans)
       plus ``msgc``, including the ``gettext`` and ``ngettext``
       commands that shell scripts call
   * - ``debugedit``
     - Eliminate with ``-ffile-prefix-map``
   * - ``file``, ``pkgconf``
     - Keep if license verification passes (ADR 0007)

`Phase 1 verification <../audit/phase1-verification.rst>`_

Phase 2: Archive and diff tools
===============================

.. list-table::
   :header-rows: 1
   :widths: 20 80

   * - Component
     - Replacement or build choice
   * - ``tar``
     - ``bsdtar`` (libarchive 3.8.11, ``--disable-acl``), with ``bsdcpio``,
       ``bsdcat`` and ``bsdunzip`` (ADR 0027)
   * - ``gzip``
     - FreeBSD ``gzip`` and its ``z*`` scripts from chimerautils
   * - ``bzip2``, ``xz``
     - Keep (``xz`` without its scripts, ``bzip2`` without its three
       scripts); the script names are links to the FreeBSD ``zdiff``,
       ``zmore`` and ``zgrep``
   * - ``patch``, ``diffutils``
     - FreeBSD ``patch``, ``diff``, ``diff3``, ``sdiff`` and ``cmp`` from
       chimerautils, with a patch series in this repository (ADR 0026,
       ADR 0027)

The Phase 2 image removes GNU tar, gzip, diffutils and patch, along
with the GPL scripts from xz and bzip2. It retains the lz4 library for
libarchive. Phase 3 disables overlapping applets in ``curio`` and checks
``zgrep`` against the new ``grep``. Phase 6 repeats the UTF-8 archive
tests under lovelibc.

`Phase 2 verification <../audit/phase2-verification.rst>`_

Phase 3: Core userland and text processing
==========================================

.. list-table::
   :header-rows: 1
   :widths: 20 80

   * - Component
     - Replacement or build choice
   * - ``coreutils``
     - ``curio`` for the programs it provides; ``join``, ``pathchk``,
       ``sort``, ``stdbuf`` and ``unexpand`` from ``credere``. ``b2sum``,
       ``basenc``, ``chcon``, ``dircolors``, ``numfmt``, ``pinky``, ``pr``,
       ``ptx``, ``runcon`` and ``sum`` are dropped (ADR 0028)
   * - ``sed``
     - ``curio``, with the GNU extensions that package builds use
   * - ``procps-ng``, ``psmisc``
     - ``curio`` (``ps``, ``pgrep``, ``pkill``, ``pidof``, ``killall``,
       ``free``, ``uptime``, ``vmstat``, ``top``, ``w``, ``watch``, ``pmap``,
       ``pwdx``, ``sysctl``, ``pstree``, ``fuser``). procps-ng is not ported;
       ``kill`` stays with util-linux
   * - ``findutils``, ``grep``
     - FreeBSD ``find``, ``xargs``, ``grep``, ``egrep`` and ``fgrep`` from
       ``credere``, the chimerautils fork (ADR 0028)
   * - ``gawk``
     - FreeBSD ``awk`` from ``credere`` (Lucent notice, ADR 0014); ``gawk``
       moves to ``extra`` (ADR 0019)

The replacements provide 117 command names. The 19-package comparison
included the Linux kernel and ran before the final manual search path
change. The verification report lists the remaining differences in
command options, formatting and locale handling.

`Phase 3 verification <../audit/phase3-verification.rst>`_

Phase 4: Shell and package tooling
==================================

* ``/bin/sh``: oksh 7.9, built without curses and with ``sh`` as a link, and
  bash removed from the base image (ADR 0016, ADR 0036).
* ``repoc`` replaces pacman and makepkg. The C99 implementation
  records each package's SPDX license, rejects base packages whose dependency
  closure includes a copyleft package, and enforces a license allow-list
  (ADR 0019, ADR 0029, ADR 0031).
* Set up the base repository ``core`` and the repository ``extra`` for packages
  that are not in ``core``, under any public licence; it publishes build recipes
  only (ADR 0019, ADR 0020). A
  transitional repository holds the components that are not yet replaced and
  is excluded from the ISO (ADR 0030).
* Eliminate fakeroot by using user namespaces and ``bsdtar`` mtree
  ownership. Recipes build in a rootless container first, and packages are
  reproducible (ADR 0033, ADR 0034).
* Switch init to runit 2.3.1 (ADR 0003), with mdevd 0.1.8.2 and skalibs
  2.16.0.0 as the device manager (ADR 0017, ADR 0037) and ``plugd`` as
  libudev (ADR 0025). ``curio`` provides ``getty``, ``modprobe`` and
  ``syslogd`` (ADR 0038).
* Package the license notices of ``credere`` and ``diff``, ``diff3`` and
  ``patch`` (ADR 0014, ADR 0026), with ``credere`` split into packages by
  license class (ADR 0039), and publish the ``gawk`` recipe in ``extra``.
* Test boot and init in a VM: QEMU runs in a rootless container as a
  test-time-only tool (ADR 0035).

The `repoc design <repoc-design.rst>`_ covers package formats, signing,
dependency checks and the build sandbox. The Phase 4 report covers
package tests and three VM boots with a test kernel and root filesystem.
Phase 7 tests the installer itself.

Work item numbers in the scripts and reports refer to these changes.

* W0–W3 cover the decisions, oksh installation, bash removal and init builds.
* W4–W8 cover the repoc design, package builder, sandbox, index and client.
* W9–W11 establish the ``core``, ``rev`` and ``extra`` repositories.
* W12–W15 cover plugd, init integration, VM tests and the verification report.

`Phase 4 verification <../audit/phase4-verification.rst>`_

Phase 5: Build system and compiler toolchain
============================================

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Component
     - Replacement or build choice
   * - ``make``
     - bmake 20260912 (ADR 0024, ADR 0043)
   * - ``ninja``
     - samurai 1.3 (ADR 0043)
   * - ``m4``
     - OpenBSD m4 (``om4`` 6.7; ADR 0043)
   * - ``bison``
     - byacc 20260126 (ADR 0043)
   * - ``flex``
     - flex 2.6.4 built ``--disable-nls --disable-static`` with ``msgc``'s
       0BSD ``gettext.h`` (``BSD-3-Clause-flex``, ADR 0043)
   * - ``libtool``
     - slibtool 0.7.4 (ADR 0043)
   * - ``libelf``
     - ``elftoolchain`` ``libelf`` 0.8.13 (ADR 0043)
   * - ``cmake``
     - CMake 4.5.1 in ``core``, with pre-generated Bison parsers deleted and
       regenerated via ``byacc -B`` (ADR 0042)
   * - binutils and gcc
     - Self-hosted LLVM 23.1.7 split into six ``core`` packages: ``libunwind``,
       ``libc++`` (with ``libc++abi``), ``compiler-rt``, ``lld``, ``clang`` and
       ``llvm`` (ADR 0012, ADR 0043)

The kernel build uses Clang's integrated assembler and LLVM tools
(``LLVM=1 LLVM_IAS=1``). GNU make remains isolated in
``curve/kernel-build`` (ADR 0023). The verification compares package
outputs before and after removal of the bootstrap toolchain.

`Phase 5 verification <../audit/phase5-verification.rst>`_

Phase 6: C runtime transition
=============================

The base switches from glibc and libxcrypt to lovelibc (ADR 0041,
ADR 0044). The build targets ``x86_64-pc-linux-musl`` and rebuilds 49
``core`` packages with LLVM. ``libedit`` replaces readline. The login and
password tools in ``curio`` use the new runtime's ``crypt()``.

The runtime checks cover ELF dependencies, UTF-8 archive names,
``stdbuf`` preloading and ``sort`` collation. The VM tests boot a root
filesystem without glibc.

`Phase 6 verification <../audit/phase6-verification.rst>`_

Phase 7: Console installer
==========================

The 60-package ``core`` repository supplies the installer without any
dependencies on the transitional ``rev`` repository. ``curio``, standalone
``libuuid`` and ``ext4tools`` provide disk and filesystem utilities.
``orsync`` supplies ``rsync`` in ``core`` (ADR 0022).

The installer boots with Limine on BIOS and UEFI systems. The installation
test partitions a blank virtual disk, installs from the signed on-image
repository with ``curvestrap``, generates ``fstab`` and boots from the
installed disk with the ISO detached.

`Phase 7 verification <../audit/phase7-verification.rst>`_

Phase 8: Graphical installer and KestrelFS
==========================================

KestrelFS support spans the kernel, filesystem tools and installer
(ADR 0045). The graphical image adds a Wayland session with ``curvewm``,
``foot`` and ``fuzzel``. The X11 stack includes ``yserver`` and
``curvewm-x11`` (ADR 0046).

The Phase 8 audit covers 135 signed ``core`` packages, checks for missing
dependencies and file conflicts, and records boot tests for both live
images. Its checksums identify those specific builds.

`Phase 8 verification <../audit/phase8-verification.rst>`_

Remaining compatibility work
============================

* The `Phase 3 report <../audit/phase3-verification.rst>`_ lists GNU
  options and output differences under “Not fixed”. A package build,
  test failure or user report can establish the need for a change.
* ``texforge`` generates stub Info documents, so Curve omits ``info``.
  Mandoc renders manual pages. Add ``nroff`` or ``tbl`` if a package
  build requires them.
