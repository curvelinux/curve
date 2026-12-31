.. SPDX-License-Identifier: 0BSD

====================
License verification
====================

:Date: 2025-09-03
:Status: Phase 0 research result; sections D and E add the components of
         Phase 2 and Phase 3
:Method: Source trees were cloned or downloaded and checked against their
         ``LICENSE``/``COPYING`` files, per-file ``SPDX-License-Identifier``
         lines, and license header comments. Trees licensed under GPL
         (util-linux, iputils, shadow, dash) were checked only through
         their license files and license header lines; no code bodies were
         read.

Verdicts
========

``PASS``
    Everything that ends up in shipped binaries uses a permitted license.

``PASS-with-conditions``
    Passes only if the listed build or packaging conditions are met.

``FAIL``
    Prohibited code is part of the result as distributed.

``NEEDS-DECISION``
    The license is permissive but is not on the permitted list in
    ``docs/license-policy.rst``. Each case was resolved by an
    architecture decision; see `Resolutions`_.

Cross-cutting finding: autotools build scripts
==============================================

Many permissive release tarballs include generated build scripts:

* ``configure``
* ``config.guess`` and ``config.sub``
* ``ltmain.sh`` and ``libtool.m4``
* ``depcomp``, ``missing``, and ``compile``
* ``aclocal.m4``

These are licensed GPL-2.0-or-later or GPL-3.0-or-later with the Autoconf or
Libtool exceptions. They run only during the build, and their exceptions
explicitly leave the license of the resulting binaries unaffected.

This was found in sudo, xz, libarchive, flex, byacc, and libedit, and it
applies to almost every autotools package. ADR 0006 ("use pre-generated
``configure``") already depends on running these scripts, but the policy
does not list them as an exception.

Resolved by ADR 0011: these scripts are a build-time-only exception.

A) ADR 0007 candidates
======================

.. list-table::
   :header-rows: 1
   :widths: 10 16 18 26 30

   * - Package
     - Version checked
     - SPDX
     - Evidence
     - Verdict
   * - file
     - git ``dc7ba21`` (2026-11-21), https://github.com/file/file
     - BSD-2-Clause
     - ``COPYING`` (Darwin/Zoulas, clauses 1–2). The only GPL hit is
       descriptive text in ``magic/Magdir/atari`` ("GPLv2+ implementation
       called EmuTOS"), not a license grant.
     - **PASS**
   * - bzip2
     - 1.0.8 (sourceware tarball); gitlab master ``66c46b8`` (1.1.0-dev,
       last commit 2023-05-31)
     - bzip2-1.0.6
     - ``COPYING``: a 4-clause BSD-like license with no advertising clause.
       Clause 3 requires altered versions to be marked as altered. No GPL
       code in the tree (the GPL mention in ``manual.ps`` is document
       text).
     - **NEEDS-DECISION**. Permissive, but ``bzip2-1.0.6`` is not
       on the permitted list. Upstream development has been stalled since
       2023.
   * - xz
     - git master ``288448f`` (2026-11-22); latest tag v5.8.4,
       https://github.com/tukaani-project/xz
     - 0BSD for liblzma, xz, xzdec, lzmadec, lzmainfo, translations, and
       man pages
     - ``COPYING``. Non-0BSD parts:

       #. ``xzgrep``, ``xzdiff``, ``xzless``, and ``xzmore`` scripts
          (``src/scripts/``): GPL-2.0-or-later (derived from GNU gzip).
       #. ``lib/getopt*``: LGPL-2.1-or-later. Compiled in only when libc
          lacks a usable ``getopt_long``.
       #. Autotools build files: GPL (see the cross-cutting finding).
       #. ``extra/``: various licenses; not built or installed.
     - **PASS-with-conditions**:

       * configure with ``--disable-scripts``;
       * build against musl or glibc, which provide ``getopt_long``, and
         confirm that ``lib/getopt*`` is not linked;
       * do not ship ``extra/``.
   * - pkgconf
     - git master ``9f162cc`` (2026-11-17; meson ``3.0.0``),
       https://github.com/pkgconf/pkgconf
     - ISC
     - ``COPYING``. ``pkg.m4`` is GPL-2.0-or-later WITH
       Autoconf-exception, and ``meson.build:535`` installs it to
       ``share/aclocal``. ``libpkgconf/license.c`` contains only SPDX
       identifier data.
     - **PASS-with-conditions**: do not install ``pkg.m4``. Under ADR 0006
       ``aclocal`` is not used, so nothing needs it.
   * - sudo
     - git master ``0b16068`` (2026-11-22; ``PACKAGE_VERSION``
       1.9.18), https://github.com/sudo-project/sudo
     - ISC, with some ISC-, BSD-2-, BSD-3-, and Zlib-licensed files (see
       ``LICENSE.md``)
     - ``LICENSE.md``. ``plugins/sudoers/gram.c`` and ``getdate.c`` are
       pre-generated GNU Bison 3.8.2 output (GPL-3.0-or-later WITH
       Bison-exception-2.2). The ``.y`` sources are ISC and public domain,
       and ``Makefile.in`` regenerates them with ``$(YACC)``.
     - **PASS-with-conditions**: regenerate ``gram.c``, ``gram.h``, and
       ``getdate.c`` with byacc before building, so that no Bison skeleton
       code ships.
   * - flex
     - git master ``dd29dc4`` (2026-11-23; ``AC_INIT`` 2.7.4),
       https://github.com/westes/flex
     - BSD-3-Clause-style (UC Regents/LBL wording; SPDX
       ``BSD-3-Clause-flex``)
     - ``COPYING``. ``src/gettext.h`` is LGPL-2.0-or-later and is always
       included (``src/flexdef.h:99``), even with NLS disabled.
       ``tools/git2cl`` is a GPL maintainer script that is not built.
     - **PASS-with-conditions**:

       * configure with ``--disable-nls``;
       * replace ``src/gettext.h`` with a clean-room no-op stub (``msgc``
         scope).

Can flex use a non-GNU m4?
--------------------------

**Yes, with evidence.** flex requires an ``m4`` that supports ``-P``. It
checks for one in ``configure.ac:136-143`` and invokes it as
``filter_create_ext(output_chain, m4, "-P", ...)`` in
``src/main.c:325``. Portable OpenBSD m4 (``om4-6.7``) documents ``-P`` in
``m4.1:160``.

FreeBSD base, which has no GNU m4, builds flex with BSD m4:

* ``usr.bin/lex/config.h:209`` defines ``#define M4 "m4"``;
* ``usr.bin/lex/Makefile:45`` runs ``mkskel.sh ... m4``.

Bootstrap cycle: OpenBSD m4 needs lex and yacc to build, and flex needs m4.
FreeBSD breaks the cycle with pre-generated ``initscan.c``/``initparse.c``
in ``usr.bin/lex``. Curve can do the same, or build m4 from flex's
pre-generated release ``scan.c``.

B) Mixed or uncertain components
================================

.. list-table::
   :header-rows: 1
   :widths: 10 16 18 26 30

   * - Package
     - Version checked
     - SPDX
     - Evidence
     - Verdict
   * - shadow
     - git master ``4ebb49c`` (2026-11-19; 4.20.0),
       https://github.com/shadow-maint/shadow
     - BSD-3-Clause, except as listed under Evidence
     - ``COPYING``: BSD-3-Clause is the default for files without their
       own header. SPDX counts: 300 BSD-3-Clause, 2 Unlicense, 1 0BSD,
       1 BSD-2-Clause, 1 GPL-2.0-or-later. The exceptions are:

       #. ``src/vipw.c``: GPL-2.0-or-later (``vipw``/``vigr``).
       #. ``src/su.c``: its SPDX line says BSD-3-Clause, but the license
          comment states that "some parts [are] substantially derived from
          an ancestor of su for GNU" under GPL-2.0-or-later. The effective
          license is therefore GPL-2.0-or-later.
     - **PASS-with-conditions**:

       * do not build or ship ``su``, ``vipw``, or ``vigr``;
       * provide ``su`` from ``curio`` (Toybox ``su``) and write a
         clean-room ``vipw``.

       The two Unlicense files count as public domain.
   * - iputils
     - git master ``5fe14c6`` (2026-11-06),
       https://github.com/iputils/iputils
     - Per tool: ping and clockdiff are BSD-3-Clause; arping and
       tracepath are GPL-2.0-or-later
     - ``LICENSE``: the per-tool table, plus ``LICENSE.BSD3`` and
       ``LICENSE.GPL2``. ``iputils_common.c`` is linked into ``ping`` but
       has no license notice; ``md5.c`` is public domain.
     - **PASS-with-conditions** for ``ping``/``clockdiff`` only, and only
       if upstream confirms the license of ``iputils_common.c``.
       Recommendation: drop iputils and use the 0BSD Toybox ``ping``.
   * - util-linux
     - git master ``52c7e96`` (2026-11-19),
       https://github.com/util-linux/util-linux
     - Mixed: GPL-1.0+, GPL-2.0-only, GPL-2.0+, GPL-3.0+, LGPL-2.1+,
       EUPL-1.2, MIT, BSD-2/3, ISC, and public domain. Files without a
       header default to GPL-2.0-or-later.
     - ``README.licensing`` and ``Documentation/licenses/``. See the
       per-file table below. Shared libraries:

       * libmount, libblkid, libfdisk, and libsmartcols: LGPL-2.1+;
       * libuuid: BSD-3-Clause (``libuuid/COPYING``);
       * liblastlog2: BSD-2-Clause, plus one GPL-2.0+ file;
       * ``lib/`` (libcommon, linked into every program): mostly files
         with no header, so GPL-2.0-or-later by default, plus 5 LGPL,
         3 GPL-2.0+, and a few permissive files.
     - **FAIL** as a package. Even the programs whose main source file is
       BSD- or MIT-licensed link GPL libcommon code. Only **libuuid**
       passes on its own. Replace the programs with ``curio`` or BSD
       originals (for example, FreeBSD's ``col``, ``rev``, ``look``,
       ``hexdump``), not with util-linux's copies.
   * - dash
     - v0.5.13.6 (2026-11-11),
       https://git.kernel.org/pub/scm/utils/dash/dash.git
     - BSD-3-Clause, except ``src/mksignames.c`` (GPL-2.0-or-later)
     - ``COPYING``: "mksignames.c ... is not directly linked with dash.
       However, its output is." That file comes from GNU Bash.
     - **FAIL** as distributed. It could pass if ``mksignames.c`` were
       replaced by a clean-room generator. Recommendation: use oksh, per
       the roadmap.

util-linux per-file license table
---------------------------------

This table classifies the main source file of each program directory. An
entry marked ``(text)`` was classified from the wording of its license
header, because the file has no SPDX line. An entry marked ``none`` has no
notice at all, so it falls under the GPL-2.0-or-later default in
``COPYING``.

Programs whose main file is permissive still link libcommon (``lib/``),
which is GPL by default. Their license must therefore be read as "at least
GPL-2.0-or-later" for the binary as built. Directories surveyed:
``disk-utils``, ``misc-utils``, ``sys-utils``, ``login-utils``,
``term-utils``, ``text-utils``, ``schedutils``.

.. list-table::
   :header-rows: 1
   :widths: 25 10 65

   * - License (main source file header)
     - Files
     - Source files (``dir/name``)
   * - BSD (text)
     - 4
     - ``login-utils/login``, ``misc-utils/uuidparse``, ``text-utils/more``, ``text-utils/pg``
   * - BSD-2-Clause
     - 1
     - ``misc-utils/lastlog2``
   * - BSD-3-Clause
     - 22
     - ``login-utils/vipw``, ``misc-utils/cal``, ``misc-utils/kill``, ``misc-utils/logger``, ``misc-utils/look``, ``misc-utils/whereis``, ``sys-utils/renice``, ``term-utils/mesg``, ``term-utils/script``, ``term-utils/ttymsg``, ``term-utils/wall``, ``term-utils/write``, ``text-utils/col``, ``text-utils/colcrt``, ``text-utils/colrm``, ``text-utils/column``, ``text-utils/hexdump``, ``text-utils/hexdump-conv``, ``text-utils/hexdump-display``, ``text-utils/hexdump-parse``, ``text-utils/rev``, ``text-utils/ul``
   * - ISC
     - 1
     - ``sys-utils/rfkill``
   * - MIT
     - 2
     - ``misc-utils/hardlink``, ``sys-utils/flock``
   * - Public Domain (text)
     - 4
     - ``misc-utils/mcookie``, ``sys-utils/setpgid``, ``sys-utils/setsid``, ``text-utils/line``
   * - EUPL-1.2
     - 1
     - ``schedutils/coresched``
   * - GPL (text, version unparsed)
     - 12
     - ``disk-utils/sfdisk``, ``misc-utils/findfs``, ``misc-utils/pipesz``, ``misc-utils/uuidd``, ``misc-utils/uuidgen``, ``schedutils/chrt``, ``schedutils/ionice``, ``schedutils/taskset``, ``schedutils/uclampset``, ``sys-utils/fallocate``, ``sys-utils/fsfreeze``, ``sys-utils/zramctl``
   * - GPL-1.0-or-later
     - 1
     - ``disk-utils/fdisk``
   * - GPL-2.0-only
     - 2
     - ``sys-utils/lscpu-dmi``, ``sys-utils/nsenter``
   * - GPL-2.0-or-later
     - 52
     - ``disk-utils/addpart``, ``disk-utils/blockdev``, ``disk-utils/cfdisk``, ``disk-utils/cramfs_common``, ``disk-utils/delpart``, ``disk-utils/fdformat``, ``disk-utils/fdisk-list``, ``disk-utils/fdisk-menu``, ``disk-utils/fsck``, ``disk-utils/fsck.cramfs``, ``disk-utils/fsck.minix``, ``disk-utils/isosize``, ``disk-utils/mkfs``, ``disk-utils/mkfs.bfs``, ``disk-utils/mkfs.cramfs``, ``disk-utils/mkfs.minix``, ``disk-utils/mkswap``, ``disk-utils/partx``, ``disk-utils/resizepart``, ``disk-utils/swaplabel``, ``misc-utils/exch``, ``misc-utils/getino``, ``sys-utils/ctrlaltdel``, ``sys-utils/dmesg``, ``sys-utils/hwclock``, ``sys-utils/hwclock-cmos``, ``sys-utils/hwclock-rtc``, ``sys-utils/ipcrm``, ``sys-utils/ipcs``, ``sys-utils/ipcutils``, ``sys-utils/ldattach``, ``sys-utils/losetup``, ``sys-utils/lscpu``, ``sys-utils/lscpu-arm``, ``sys-utils/lscpu-cpu``, ``sys-utils/lscpu-cputype``, ``sys-utils/lscpu-riscv``, ``sys-utils/lscpu-topology``, ``sys-utils/lscpu-virt``, ``sys-utils/lsmem``, ``sys-utils/lsns``, ``sys-utils/mount``, ``sys-utils/mountpoint``, ``sys-utils/pivot_root``, ``sys-utils/prlimit``, ``sys-utils/readprofile``, ``sys-utils/rtcwake``, ``sys-utils/setpriv-landlock``, ``sys-utils/swapoff``, ``sys-utils/swapon``, ``sys-utils/swapon-common``, ``text-utils/bits``
   * - GPL-2.0-or-later (text)
     - 35
     - ``login-utils/last``, ``login-utils/lslogins``, ``login-utils/su-common``, ``login-utils/sulogin``, ``login-utils/sulogin-consoles``, ``login-utils/utmpdump``, ``misc-utils/copyfilerange``, ``misc-utils/enosys``, ``misc-utils/fadvise``, ``misc-utils/fincore``, ``misc-utils/findmnt``, ``misc-utils/getopt``, ``misc-utils/lsclocks``, ``misc-utils/lslocks``, ``misc-utils/namei``, ``misc-utils/waitpid``, ``misc-utils/wipefs``, ``sys-utils/blkdiscard``, ``sys-utils/blkpr``, ``sys-utils/blkzone``, ``sys-utils/chcpu``, ``sys-utils/chmem``, ``sys-utils/choom``, ``sys-utils/eject``, ``sys-utils/fstrim``, ``sys-utils/ipcmk``, ``sys-utils/lsipc``, ``sys-utils/setarch``, ``sys-utils/setpriv``, ``sys-utils/switch_root``, ``sys-utils/umount``, ``sys-utils/unshare``, ``sys-utils/wdctl``, ``term-utils/scriptlive``, ``term-utils/scriptreplay``
   * - LGPL (text)
     - 2
     - ``login-utils/setpwnam``, ``misc-utils/blkid``
   * - LGPL-2.1-or-later
     - 3
     - ``sys-utils/irq-common``, ``sys-utils/irqtop``, ``sys-utils/lsirq``
   * - none (GPL-2.0-or-later default)
     - 17
     - ``disk-utils/raw``, ``login-utils/auth``, ``login-utils/ch-common``, ``login-utils/chfn``, ``login-utils/chsh``, ``login-utils/islocal``, ``login-utils/libuser``, ``login-utils/newgrp``, ``login-utils/nologin``, ``login-utils/runuser``, ``login-utils/su``, ``misc-utils/findmnt-verify``, ``misc-utils/rename``, ``misc-utils/test_uuidd``, ``sys-utils/tunelp``, ``term-utils/script-playutils``, ``term-utils/setterm``

C) Proposed replacements
========================

.. list-table::
   :header-rows: 1
   :widths: 13 17 17 25 28

   * - Project
     - Version checked
     - SPDX
     - Evidence
     - Verdict
   * - Toybox (``curio`` base)
     - 0.8.15, git ``6a0c0ef`` (2026-10-05),
       https://github.com/landley/toybox
     - 0BSD
     - ``LICENSE``. ``kconfig/`` is GPL-2.0 (Linux 2.6.12 kconfig) and is
       used only for ``menuconfig``; ``kconfig/README`` says none of it
       ends up in the binary. ``defconfig`` uses the 0BSD
       ``scripts/genconfig.sh`` and ``scripts/kconfig.c``, but the
       ``Makefile:28`` line ``-include kconfig/Makefile`` still loads the
       GPL makefile.
     - **PASS-with-conditions**: in ``curio``, delete ``kconfig/`` and the
       ``-include`` line. The ``menuconfig`` target is dropped.
   * - libarchive (bsdtar)
     - git master ``0fdf26e`` (2026-11-21),
       https://github.com/libarchive/libarchive
     - BSD-2-Clause, plus BSD-3-Clause (UC Regents) for the compress
       filters and ``mtree.5``, public domain for
       ``archive_parse_date.c``, and a choice of CC0-1.0, OpenSSL, or
       Apache-2.0 for the BLAKE2 files
     - ``COPYING``. The only GPL files are autoconf macros and
       ``build/ci`` scripts.
     - **PASS**. Use the BLAKE2 files under Apache-2.0. Build scripts fall
       under the cross-cutting finding.
   * - musl
     - 1.2.6, git ``7813e91`` (2026-10-14)
     - MIT, with BSD-2-Clause (TRE regex, ARM memcpy), BSD (DES crypt),
       and public domain (blowfish) parts
     - ``COPYRIGHT``. No GPL text anywhere in the tree.
     - **PASS**
   * - runit
     - 2.2.0 (smarden.org tarball)
     - BSD-3-Clause
     - ``admin/runit-2.2.0/package/COPYING``. No GPL text in the tree.
     - **PASS**. Void's fork (last commit 2022-06-14) is also clean.
   * - oksh
     - ``oksh-7.9``, https://github.com/ibara/oksh
     - Public domain and ISC
     - ``LEGAL``: the "vast majority" is public domain. The six compat
       files (``asprintf.c``, ``strl*.c``, etc.) are ISC.
     - **PASS**
   * - mksh
     - git ``3417528`` (2026-02-15), https://github.com/MirBSD/mksh
     - MirOS
     - License header in ``main.c``.
     - **NEEDS-DECISION**. MirOS is permissive but not on the
       permitted list. oksh makes it unnecessary.
   * - mandoc
     - 1.14.6
     - ISC, plus BSD-2/3-Clause compat files
     - ``LICENSE``
     - **PASS**
   * - pigz
     - 2.8, https://github.com/madler/pigz
     - Zlib; bundled ``zopfli/`` is Apache-2.0
     - ``pigz.c`` header and ``zopfli/COPYING``
     - **PASS**
   * - byacc
     - 20260126 (invisible-island tarball)
     - Public domain
     - ``LICENSE``. The GPL hits are ``config.guess``/``config.sub`` and
       Debian packaging metadata.
     - **PASS**
   * - OpenBSD m4 (portable)
     - ``om4-6.7``, https://github.com/ibara/m4
     - BSD-3-Clause and ISC (per file)
     - License headers in every ``.c``/``.y``/``.l`` file. ``gnum4.c``
       carries a BSD notice; it is OpenBSD's own GNU-compatibility code.
     - **PASS**. Needs lex and yacc to build (see the flex bootstrap
       note).
   * - bmake
     - 20260912 (crufty.net tarball)
     - BSD-3-Clause
     - File headers (NetBSD and Simon Gerraty). ``util.c`` has no notice
       and falls under the package license.
     - **PASS**
   * - samurai
     - git ``b37524d`` (2026-10-05)
     - ISC, AND Apache-2.0 (parts written using ninja as a reference), AND
       MIT (``tree.c`` from musl, ``htab.c`` from Myrddin)
     - ``LICENSE``, lines 15-16, 222, and 245
     - **PASS**
   * - slibtool
     - 0.7.4, git (2026-02-17), https://git.foss21.org/slibtool
     - MIT
     - ``COPYING.SLIBTOOL``. The sofort build skeleton is MIT
       (``COPYING.SOFORT``). The GitHub ``midipix-project`` repository is
       now an empty pointer.
     - **PASS**
   * - onetrue-awk (nawk)
     - ``version 20250804`` (from FreeBSD ``contrib/one-true-awk``,
       because github.com/onetrue-awk/awk no longer exists)
     - Lucent Technologies permission notice (HPND-style). No exact SPDX
       identifier was confirmed.
     - ``LICENSE``
     - **NEEDS-DECISION**. Permissive but not on the list.
       Alternatively, use Toybox ``awk`` (0BSD; still in ``pending``).
   * - opendoas
     - git ``b96106b`` (2022-02-21), https://github.com/Duncaen/OpenDoas
     - ISC
     - ``LICENSE``
     - **PASS**. Upstream has been inactive since 2022.
   * - mdevd
     - 0.1.8.3, git ``b0c92e0`` (2026-10-29)
     - ISC; depends on skalibs (ISC)
     - ``COPYING``
     - **PASS**. Recommended device manager for runit.
   * - smdev
     - git ``8d07540``, https://git.suckless.org/smdev
     - MIT
     - ``LICENSE``
     - **PASS**. A lighter alternative to mdevd, but largely unmaintained.
   * - Limine
     - v12.11.1, git (2026-11-21),
       https://github.com/Limine-Bootloader/Limine (moved back from
       Codeberg)
     - BSD-2-Clause, plus third-party 0BSD, BSD-2-Clause, MIT,
       Apache-2.0, and CC0-1.0 code
     - ``COPYING`` and ``3RDPARTY.md``. The BIOS stage1 LZMA decoder
       derives from CC-BY-3.0 code that Limine states it relicensed under
       BSD-2-Clause. ``3RDPARTY.md`` must accompany binaries.
     - **PASS-with-conditions**:

       * ship ``3RDPARTY.md`` with the binaries;
       * either accept the CC-BY-3.0-derived BIOS stage1, or
         build UEFI-only.
   * - libedit
     - 20250104-3.1 (thrysoee.dk tarball)
     - BSD-3-Clause
     - ``COPYING``. The GPL hits are only autotools build files.
     - **PASS**
   * - Gavin Howard bc
     - 7.2.0, git ``1a8e2e6`` (2026-10-19)
     - BSD-2-Clause
     - ``LICENSE.md``. ``history.c`` is BSD-2-Clause (linenoise-derived).
       ``scripts/ministat.c`` is Beerware, but it is a developer tool and
       is not built.
     - **PASS**
   * - LLVM: clang, lld, compiler-rt, libunwind, libc++, libc++abi
     - main ``ba73617`` (2026-11-22; ``LLVM_VERSION_MAJOR`` 24)
     - Apache-2.0 WITH LLVM-exception. Each ``LICENSE.TXT`` also keeps a
       "legacy" NCSA (UIUC) license section for code contributed before
       relicensing.
     - ``*/LICENSE.TXT`` (sparse checkout). The legacy NCSA section
       appears in all seven subprojects. Third-party code under
       ``llvm/lib``, ``third-party/`` was not audited file by file.
     - **NEEDS-DECISION**: add NCSA to the permitted list (it is a
       BSD-3-style license). With that, the verdict is PASS.

Toybox command status (0.8.15)
------------------------------

.. list-table::
   :header-rows: 1
   :widths: 20 40 40

   * - Command
     - Location
     - Status
   * - ``awk``
     - ``toys/pending/awk.c``
     - pending, off by default
   * - ``diff``
     - ``toys/pending/diff.c``
     - pending, off by default
   * - ``patch``
     - ``toys/posix/patch.c``
     - on by default
   * - ``ip``
     - ``toys/pending/ip.c``
     - pending, off by default (incomplete)
   * - ``lspci``
     - ``toys/other/lsusb.c``
     - on by default
   * - ``ping``
     - ``toys/net/ping.c``
     - on by default
   * - ``modprobe``
     - ``toys/pending/modprobe.c``
     - pending, off by default (``insmod``, ``lsmod``, and ``rmmod`` are on
       by default)
   * - ``gzip`` / ``gunzip``
     - ``toys/lsb/gzip.c``
     - ``gzip`` off by default; ``gunzip`` on
   * - ``sh``, ``bc``, ``expr``, ``fdisk``
     - ``toys/pending/``
     - pending, off by default
   * - ``pstree``, ``mkfs.ext*``
     - (none)
     - not provided

D) Phase 2 components
=====================

Each row is the result of ``scripts/phase2/license-scan.sh`` on the tree that
Phase 2 builds (``audit/phase2-verification.rst``).

.. list-table::
   :header-rows: 1
   :widths: 13 17 17 25 28

   * - Project
     - Version checked
     - SPDX
     - Evidence
     - Verdict
   * - libarchive (``bsdtar``, ``bsdcpio``, ``bsdcat``, ``bsdunzip``)
     - 3.8.11 release tarball, SHA-256
       ``a3dc0872b1b39da34dc18ef1b944f0f11ffd37425d70ae04be679279f1cf43d2``
     - BSD-2-Clause, plus BSD-3-Clause, public domain, and Apache-2.0 for the
       BLAKE2 files
     - ``libarchive``, ``tar``, ``cpio``, ``cat``, ``unzip`` and
       ``libarchive_fe``: 820 files BSD-2-Clause (233 of them SPDX-tagged), 10
       BSD-3-Clause, 10 public domain, 15 without a notice (build files and
       test sources). No file names GPL or LGPL. The programs link zlib
       (Zlib), ``libbz2`` (bzip2-1.0.6), ``liblzma`` (0BSD), ``libzstd``
       (BSD), ``liblz4`` (BSD-2-Clause; its ``lz4`` command is GPL and is not
       used), expat (MIT) and OpenSSL ``libcrypto`` (Apache-2.0).
     - **PASS-with-conditions**: configure with ``--disable-acl``, so that
       ``libacl`` and ``libattr`` (LGPL) are not linked. Use the BLAKE2 files
       under Apache-2.0.
   * - chimerautils ``diff``, ``diff3``, ``sdiff``, ``cmp``
     - tag ``v15.1.2`` (GitHub archive, SHA-256
       ``b03e279e0e291968852094ec2946329ac450c863eda909bed0b8a2e1baf884fe``)
     - ISC, BSD-2-Clause, BSD-3-Clause, public domain (``sdiff``); Caldera
       license in ``diffreg.c`` and ``diff3.c``
     - Notice in the first 80 lines of each file. ``diffreg.c`` also has a
       BSD-3-Clause part. ``xmalloc.[ch]`` carry a notice with a "clearly
       marked" condition. The compat ``strftime.c`` is BSD-4.3-Tahoe and is
       not linked.
     - **NEEDS-DECISION**: the Caldera license has an advertising condition.
       Accepted for ``diffreg.c`` and ``diff3.c`` (ADR 0026). ``xmalloc.[ch]``
       are replaced by 0BSD files. With these, **PASS**.
   * - chimerautils ``patch``
     - tag ``v15.1.2``
     - Larry Wall's license (``BSD-1-Clause``), BSD-3-Clause
       (``mkpath.c``), public domain (``pathnames.h``)
     - ``patch.c``, ``pch.c``, ``inp.c``, ``util.c``, ``common.h``,
       ``inp.h``, ``pch.h``, ``util.h`` and ``patch.1`` carry Larry Wall's
       notice. ``backupfile.[ch]`` carry an FSF notice on code copied from a
       GNU program.
     - **NEEDS-DECISION**: accepted for the nine files (ADR 0026).
       ``backupfile.[ch]`` are replaced by 0BSD files. With these, **PASS**.
   * - chimerautils ``gzip`` and the ``z*`` scripts
     - tag ``v15.1.2``
     - BSD-2-Clause and BSD-3-Clause (``zuncompress.c``); ISC-style notices in
       the scripts
     - Notice in each file. No GPL or LGPL notice.
     - **PASS**

E) Phase 3 components
=====================

Each row is the result of the link-trace and notice scan of
``scripts/phase3/check-credere.sh`` and of the checks of
``audit/phase3-verification.rst``.

.. list-table::
   :header-rows: 1
   :widths: 13 17 17 25 28

   * - Project
     - Version checked
     - SPDX
     - Evidence
     - Verdict
   * - credere (``grep``, ``find``, ``xargs``, ``sort``, ``awk``, ``join``,
       ``unexpand``, ``pathchk``, ``stdbuf``, ``libstdbuf``)
     - commit ``9c072696ac1333efe661cc8de38ecdc90cf2c281``, a fork of
       chimerautils ``v15.1.2`` (commit ``6937121c``), built with
       ``-Dsubset=curve``
     - BSD-2-Clause and BSD-3-Clause; public domain (``find/getdate.y``);
       Lucent Technologies notice (``awk``); Caldera and Larry Wall notices in
       the Phase 2 programs of the same tree; 0BSD for the files that Curve
       replaced
     - Files linked into the programs were taken from the link trace; every
       file of the compiled directories was scanned for the advertising clause
       and for GPL and LGPL notices, with no hit apart from the known files.
       Glue code (``b64.c``, ``err.c``, ``reallocf.c``, ``strlfuncs.c``,
       ``strtonum.c``, ``rpmatch.h``) has no notice and is BSD-2-Clause by
       the project's ``LICENSE``. The parsers of ``awk`` and ``find`` are
       generated by byacc and contain no Bison text. The programs link
       ``libc``, and ``awk`` also ``libm``.
     - **PASS-with-conditions**:

       * the Lucent notice of ``awk`` is permitted (ADR 0014);
       * ``find`` is built without ACL support, so that ``libacl`` and
         ``libattr`` (LGPL) are not linked;
       * ``sort`` is built without ``libcrypto``;
       * ``xargs/strnsubst.c`` (custom notice) is replaced by a 0BSD file
         (ADR 0028);
       * ``compat/strftime.c`` (BSD-4.3-Tahoe) is not compiled in the subset.
   * - FreeBSD ``pr``, ``uname``, ``locate.updatedb.8``
     - chimerautils ``v15.1.2``
     - BSD-4-Clause
     - ``pr.c``, ``pr.h``, ``extern.h`` and ``egetopt.c`` carry the
       advertising clause; so do ``uname.c`` and the manual page.
     - Not permitted (advertising clause). Not built and not shipped
       (ADR 0028).
   * - FreeBSD ``users``
     - chimerautils ``v15.1.2``
     - not recorded
     - C++; links ``libstdc++`` and ``libgcc_s`` (GPL-3.0-or-later with the
       GCC Runtime Library Exception).
     - Not used. ``curio`` provides a ``users`` applet.
   * - curio
     - commit ``70637219d6168db4939c23b112cfd1f1d0198a1a``, a fork of Toybox
       0.8.15
     - 0BSD
     - ``COPYING``. The GPL-2.0 ``kconfig/`` snapshot is removed. The
       binary links ``libc`` and ``libm`` only.
     - **PASS-with-conditions**: the applets that call ``crypt()`` (``su``,
       ``passwd``, ``login``, ``sulogin``, ``mkpasswd``, ``chsh``) stay off
       until the C library provides ``crypt``; with them on, the binary links
       ``libcrypt`` (libxcrypt, LGPL-2.1).

F) libcurl (Phase 4, repoc sync over HTTP and HTTPS)
====================================================

Source: the ``COPYING`` file of the ``curl/curl`` repository, branch ``master``,
read in full. It is the libcurl notice: copyright Daniel Stenberg and
contributors, a permission to use, copy, modify and distribute with or without
fee, the ``AS IS`` disclaimer, and one further condition: the name of a copyright
holder shall not be used in advertising or to promote the software. The SPDX
identifier is ``curl``.

Verdict: ``PASS-with-conditions``, once ``curl`` is on the permitted list in
``docs/license-policy.rst``. It has the same shape as BSD-3-Clause, whose
no-endorsement clause is already permitted, and as the Lucent notice.

Conditions:

* The copyright and permission notice is kept with the package (the notice
  rule of ADR 0039 applies).
* The package ships libcurl with its headers and ``pkg-config`` file, and
  also the ``curl`` command-line tool, ``wcurl`` and ``curl-config``. All
  of them come from the same tarball and carry the same licence.
* The libraries libcurl is built against must also pass this audit. The build
  uses OpenSSL (Apache-2.0, permitted) for TLS. libidn2, libunistring and
  libpsl are not used, because libidn2 and libunistring are LGPL. Any other
  optional library needs its own entry before it is linked.

G) Mozilla root certificate list (CA bundle of the base image)
==============================================================

Component: the CA bundle derived from the Mozilla NSS root store
(``certdata.txt``). Licence: MPL-2.0 for the list. The certificates in it
are public data.

Verdict: ``PASS-with-conditions``, as a documented exception in
``docs/license-policy.rst`` (`License exceptions`).

Conditions:

* Only the PEM bundle is shipped, at ``/etc/ssl/cert.pem``, with the MPL-2.0
  notice and the source of the list. No MPL code is part of the bundle.
* The bundle is regenerated from a pinned ``certdata.txt`` by a script in
  ``scripts/``, and the digests of both are recorded.
* The exception is data-only. It does not allow MPL-2.0 code in any package.

H) lovelibc (C standard library, ADR 0041)
==========================================

Source: ``https://github.com/curvelinux/lovelibc``, tag ``v2.0.2`` (commit
``5591a2bc20821031a79397a14c17f265515bcbde``). ``COPYRIGHT`` states the
standard MIT licence for the library as a whole (Rich Felker et al. and
buhflipexplode), with the same permissively licensed third-party parts as musl
1.2.6: BSD-2-Clause for TRE regular expressions (``src/regex/``) and ARM
``memcpy`` (``src/string/arm/memcpy.S``), BSD for DES ``crypt``
(``src/crypt/crypt_des.c``), public domain with a permissive fallback for
Blowfish ``crypt`` (``src/crypt/crypt_blowfish.c``), MIT-style for smoothsort
(``src/stdlib/qsort.c``), and permissive Sun/BSD/Arm notices on individual
``src/math/`` and ``src/complex/`` files. Public headers and startup files
carry the attribution-waiver grant recorded at the end of ``COPYRIGHT``. A
full-tree scan found no GPL, LGPL, AGPL or other copyleft text anywhere in the
repository.

Verdict: **PASS**.

Conditions:

* Ship ``COPYRIGHT`` in ``/usr/share/licenses/lovelibc/COPYRIGHT`` (the notice
  rule of ADR 0039).
* Check ``COPYRIGHT`` and scan the tree again before advancing past ``v2.0.2``.

I) Phase 5 build tools and LLVM 23.1.7 (ADR 0042, ADR 0043)
===========================================================

Each row records the source-tree scan of the exact pinned archive built in
Phase 5.

.. list-table::
   :header-rows: 1
   :widths: 14 18 18 25 25

   * - Project
     - Pinned archive & SHA-256
     - SPDX
     - Evidence
     - Verdict
   * - samurai
     - ``samurai-1.3.tar.gz``,
       ``1bc020a9e133432df51911ac71cc34322f828934d9a2282ba2916d88c15976af``
     - ``ISC AND Apache-2.0 AND MIT``
     - ``LICENSE``: ISC overall (Michael Forney, 2017–2026), Apache-2.0 for
       Ninja-derived parts, MIT for ``tree.c`` (musl) and ``htab.c`` (Myrddin).
       0 GPL/LGPL hits across the archive.
     - **PASS**. Ship ``LICENSE``.
   * - slibtool
     - ``slibtool-0.7.4.tar.xz``,
       ``2e7a4ae528c49c82743ae91260d3fa24bee3d91d9a87066e3491a24ba745a948``
     - ``MIT``
     - ``COPYING.SLIBTOOL`` and ``COPYING.SOFORT`` (MIT). 0 GPL/LGPL hits
       across the archive.
     - **PASS**. Ship ``COPYING.SLIBTOOL`` and ``COPYING.SOFORT``.
   * - bmake
     - ``bmake-20260912.tar.gz``,
       ``b6bd32964cbe451be2838822c9d200b7c7e76a2a5947c03feb71dc6bd72988bd``
     - ``BSD-3-Clause``
     - ``LICENSE`` (Simon J. Gerraty and The NetBSD Foundation). 0 non-autotools
       GPL/LGPL hits.
     - **PASS** (ADR 0024). Ship ``LICENSE``.
   * - om4 (portable OpenBSD ``m4``)
     - ``om4-db1c369dac8768fbbe26000614e27a42b08c8f56.tar.gz``,
       ``f400667062d160ed6ccc728d07000a351944d957160725581fc80d65e17653b3``
     - ``ISC AND BSD-2-Clause AND BSD-3-Clause``
     - Per-file headers (``main.c`` BSD-3-Clause, ``parser.y`` ISC,
       ``gnum4.c`` BSD-2-Clause). 0 GPL/LGPL hits.
     - **PASS** (ADR 0023, ADR 0043). Extract and ship per-license notices.
   * - elftoolchain ``libelf``
     - ``elftoolchain-f7e9afc6f9ad0d84ea73b4659c5d6d13275d2306.tar.gz``,
       ``3d9e0513af4b7cb8ac7944d98057b8d61fcc4ff326b030a7b06006c0abb7922c``
     - ``BSD-2-Clause``
     - ``LICENSE`` and ``libelf/*.c`` headers (Joseph Koshy). Built with the
       three-line 0BSD ``gelf_update_symshndx`` patch of ADR 0023.
     - **PASS**. Ship ``LICENSE``.
   * - flex
     - ``flex-2.6.4.tar.gz``,
       ``e87aae032bf07c26f85ac0ed3250998c37621d95f8bd748b31f15b33c45ee995``
     - ``BSD-3-Clause-flex AND 0BSD``
     - ``COPYING`` (UC Regents/LBL BSD-3-Clause-flex). ``src/gettext.h`` is
       LGPL-2.0-or-later upstream.
     - **PASS-with-conditions** (section A, ADR 0043): configure with
       ``--disable-nls --disable-static``, replace ``src/gettext.h`` with
       ``msgc``'s 0BSD ``gettext.h`` before building, and ship ``COPYING``.
   * - cmake
     - ``cmake-4.5.1.tar.gz``,
       ``a79bf33cbe05686fdf79c2bbbcfe5e8e62ad16d3d540fa737cbedfeed41fb69e``
     - ``BSD-3-Clause AND MIT AND 0BSD AND Apache-2.0``
     - ``LICENSE.rst``, ``Source/kwsys/Copyright.txt``,
       ``Utilities/KWIML/Copyright.txt`` and ``Utilities/cmllpkgc/LICENSE.rst``
       are ``BSD-3-Clause``. Bundled libraries kept when system
       ``libcurl``, ``libarchive``, ``expat``, ``zlib``, ``bzip2``, ``xz`` and
       ``zstd`` are used: ``cmjsoncpp``, ``cmlibuv``, ``cmnghttp2`` and
       ``cmrapidhash`` (MIT); ``cmlibrhash`` (0BSD); ``cmcppdap`` (Apache-2.0
       with ``NOTICE``). Six pre-generated GNU Bison parser files exist in
       ``Source/LexerParser/`` whose ``.y`` sources are ``BSD-3-Clause``.
     - **PASS-with-conditions** (ADR 0042): build without the Qt GUI against
       system compression/archive/XML/HTTP libraries; delete the six
       pre-generated Bison files in ``Source/LexerParser/`` and regenerate them
       with ``byacc -B`` before compilation; ship ``LICENSE.rst`` and the
       bundled helper licenses and ``cmcppdap/NOTICE``.
   * - llvm-project
     - ``llvm-project-23.1.7.src.tar.xz``,
       ``dad1251bcc0b96000c6dc68097b571b7de9794cb77c30c0adbd35d297de6923c``
     - ``Apache-2.0 WITH LLVM-exception AND NCSA AND (CC0-1.0 OR Apache-2.0)``
     - ``{llvm,clang,lld,compiler-rt,libunwind,libcxx,libcxxabi}/LICENSE.TXT``
       (Apache-2.0 WITH LLVM-exception plus legacy NCSA, ADR 0012) and
       ``llvm/lib/Support/BLAKE3/LICENSE`` (CC0-1.0 OR Apache-2.0). Across the
       compiled subprojects, the only GPL hit is ``llvm/cmake/config.guess``
       (covered by ADR 0011).
     - **PASS** (ADR 0012, ADR 0043). Ship ``LICENSE.TXT`` in each split
       ``core`` package.

Resolutions
===========

.. list-table::
   :header-rows: 1
   :widths: 40 60

   * - Finding
     - Resolution
   * - Autotools-generated scripts
     - Build-time-only exception (ADR 0011)
   * - NCSA in LLVM
     - NCSA permitted (ADR 0012)
   * - ``bzip2-1.0.6``
     - Permitted; bzip2 kept (ADR 0013)
   * - Lucent awk license (onetrue-awk)
     - Permitted; onetrue-awk adopted (ADR 0014)
   * - MirOS (mksh)
     - Not adopted; oksh is ``/bin/sh`` (ADR 0016)
   * - Limine's CC-BY-3.0-derived BIOS stage 1
     - Accepted; Limine is the bootloader (ADR 0015)
   * - Caldera license (``diffreg.c``, ``diff3.c``) and Larry Wall's license
       (``patch``)
     - Permitted for the files named in the ADR (ADR 0026)
   * - ``xmalloc.[ch]``, ``backupfile.[ch]``, ``strnsubst.c``
     - Replaced by new 0BSD files (ADR 0026, ADR 0028)
   * - BSD-4-Clause files of chimerautils (``pr``, ``uname``,
       ``locate.updatedb.8``, ``strftime.c``)
     - Not built and not shipped (ADR 0028)
   * - ``libcrypt``, ``libacl`` and ``libattr`` (LGPL) in ``curio`` and
       ``find``
     - Applets switched off and ACL support removed (ADR 0028)
