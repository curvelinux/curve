.. SPDX-License-Identifier: 0BSD

==============================
Phase 3 verification
==============================

:Result: ``localhost/curve/base:phase3`` (image ID ``d12a81bd8565``)
:Rollback image: ``localhost/curve/base:phase3-shadow`` (image ID
   ``6c3d7f6225c8``)
:Parent: ``localhost/curve/base:phase2`` (image ID ``01115189e997``)
:Pinned sources: curio ``b3eb575f``, credere ``87bf3ca0``
   (``scripts/phase3/curio.rev``, ``scripts/phase3/credere.rev``)
:Build files: ``containers/Containerfile.phase3``, ``scripts/phase3/``
:Decisions: ADR 0014, ADR 0026, ADR 0027, ADR 0028

Summary
=======

* The replacements for GNU ``coreutils``, ``findutils``, ``grep``, ``sed``,
  ``gawk``, ``procps-ng`` and ``psmisc`` build from source, install into
  ``/opt/curve/bin`` and sit first in ``$PATH``. ``curio`` (the Toybox fork)
  provides the coreutils programs, ``sed`` and the process tools: its binary
  has 232 applets, and 106 names of ``scripts/phase3/programs.list`` are
  links to it. ``credere`` (the chimerautils fork) provides 11 names: nine
  programs (``grep``, ``find``, ``xargs``, ``sort``, ``awk``, ``join``,
  ``unexpand``, ``pathchk`` and ``stdbuf``, with ``libstdbuf.so``) and
  ``egrep`` and ``fgrep`` as links to ``grep``. Every one of the 117 names
  has a link in ``/usr/bin`` or ``/usr/sbin``.
* ``check-image.sh`` passes in the shadow and the removal image (95 ok, 0
  FAIL each) and ``check-removal.sh`` passes in the removal image (0 FAIL).
  The 95 checks include the license notices in ``/usr/share/licenses``, the
  manual pages (162 pages in ``/opt/curve/share/man/man1``), ``zgrep``,
  ``bzgrep`` and ``xzgrep`` with the Phase 3 ``grep``, and ``man sysctl``.
* The 19 packages of the verification, among them the Linux kernel, Perl,
  Python, bash and binutils, were built in the baseline image (``phase2``,
  GNU tools only), the shadow image and the removal image: 57 builds. In all
  57, every phase except the test phases exited with status 0. These passes
  ran on the images ``67b70f085dc2`` (shadow) and ``6933966699fe`` (removal),
  built from the pinned commits. The final images were built afterwards from
  the same commits; their build scripts differ in the file ``/etc/man.conf``
  (the search order of ``man``) and in one added check. The passes were not
  repeated on the final images, and the file systems of the two builds were
  not compared (see `Changes since the earlier images`_).
* The digest of every file that the install phases put into ``DESTDIR`` (1,562
  files in eight packages) equals the baseline's, except nine files that also
  differ between two builds with the GNU tools alone. The Linux ``bzImage``
  and ``vmlinux`` of the shadow and the removal pass equal the baseline's.
* Of the 11 test suites, ten give the baseline result in both passes. Python
  fails ``test_subprocess`` in addition to the baseline's ``test_posix``
  (SIGPIPE, `Not fixed (differences that remain)`_ D10). The Perl harness
  reports ``Tests=`` 1,338,856 in all three passes. Earlier it differed from
  run to run, also between two GNU runs, because ``lib/charnames.t`` tests a
  random sample of names and ``porting/checkcase.t`` counts temporary files;
  the Perl recipe now fixes the seed of the first (D20).
* The tool call logs and the tripwires show where the Phase 3 programs ran.
  In the removal pass no call of a removed program was recorded (0 in 19
  packages). In the shadow pass the GNU programs were called 26,066 times
  (15,699 for the earlier images), by absolute path or by a probe of ``PATH``
  that goes past ``/opt/curve/bin``. The rise is the calls of ``grep``
  (10,367, against 2): the ``--version`` line of ``grep`` no longer names GNU,
  and ``configure`` scripts then prefer ``/usr/bin/grep`` when it exists
  (`Why the shadow pass calls GNU grep`_). The other causes are listed under
  `Proof that the Phase 3 tools ran`_.
* The comparison suite in the repository (3,096 cases) gives 2,906 passed
  cases for curio before the fixes of this verification (``d95c03eb``) and
  2,932 at the pinned commit, with the GNU programs as helpers for the tools
  that are not under test; all counts are for the C locale (D26). The
  counts for credere at the pinned commit are not measured
  (`Compatibility with the GNU tools`_).
* The removal stage removed 844 manifest paths of the seven packages: 117
  became links, 23 programs were dropped, 699 other files were removed.
* The problems found on the way (`Problems found`_) are fixed in curio and
  credere or recorded as differences. Of the 23 differences that the first
  version of this audit listed (D1 to D23), 13 are fixed, five are fixed in
  part and five remain as they were; D24 to D29 were found later, three of
  them fixed.

Sources and versions
====================

.. list-table::
   :header-rows: 1
   :widths: 14 20 30 36

   * - Component
     - Version
     - Source
     - Checksum
   * - curio
     - commit ``8d47c6a64cb7c70ba960144e85d20c056d151078`` (Toybox 0.8.15
       fork)
     - local repository, ``git archive`` of the commit in
       ``scripts/phase3/curio.rev``
     - SHA-256 of the ``git archive`` file (``COMMITS.txt`` of the build
       context):
       ``ab962166d54a3d181f8d2c86925856179cb351b218c11a9e5d938c638341a694``
   * - credere
     - commit ``87bf3ca078768a1ae968601da8c9a2c2f93ce92e`` (chimerautils
       ``v15.1.2`` fork)
     - local repository, ``git archive`` of the commit in
       ``scripts/phase3/credere.rev``
     - SHA-256 of the ``git archive`` file:
       ``e5306e187cae9a4165fbfead6cd1ef6280e5521f2c6cbc822fc30885089df3aa``
   * - byacc
     - 20260126
     - ``byacc-20260126.tgz``
     - SHA-256
       ``b618c5fb44c2f5f048843db90f7d1b24f78f47b07913c8c7ba8c942d3eb24b00``,
       checked by ``make-context.sh`` and again by ``build-credere.sh``. It is
       a build tool of ``awk`` and ``find`` only and is not installed.
   * - LFS 12.4 packages
     - see `Test passes`_
     - ``curve-sources`` volume
     - md5 against the LFS 12.4 ``md5sums``
   * - libarchive, curl, musl
     - 3.8.11, 8.23.0, 1.2.6
     - ``STRESS_SRC``
     - the values of ``audit/phase1-verification.rst``

Both images are built from the two archives; no ``.git`` directory goes into
the build context (``make-context.sh`` refuses an archive that contains one),
and the working tree of either repository is not read. ``build-tools.sh``
reads the commit id that ``git archive`` writes into each archive and compares
it with the id in ``phase3/revs``.

curio
-----

curio at ``8d47c6a6`` is the Toybox 0.8.15 release plus 35 commits. The 31
commits from ``90b73a92`` to ``8d47c6a6`` are the Phase 3 changes (17 up to
``70637219``, the commit of the first version of this audit, and 14 after it);
the four before them (removal of the GPL-2.0 ``kconfig/`` snapshot,
``COPYING``, the rename of the binary and ``docs/curio.rst``) come first in
the history.

.. list-table::
   :header-rows: 1
   :widths: 14 86

   * - Commit
     - Subject
   * - ``90b73a92``
     - expr: fix use-after-free in the ``|`` operator; add match, substr,
       index, length and enable by default
   * - ``83e7e30b``
     - sed: add GNU extensions used by package builds
   * - ``cdfbd0a3``
     - date, touch: a shared parser for relative and textual dates (``-d``),
       plus ``date -f``, ``-R``, ``--rfc-3339`` and ``--reference``
   * - ``8027e67a``
     - install: split out of ``cp``; umask-independent modes, ``-b -S -T -t
       -C -o -g`` and long options; ``cp`` and ``mv`` long options
   * - ``16580c6f``
     - GNU long options and messages for ``rm``, ``rmdir``, ``mkdir``,
       ``ln``, ``chmod``, ``chown``, ``chgrp``, ``du``, ``mktemp``,
       ``readlink``, ``realpath`` and ``stat``
   * - ``a0d81f62``
     - ``cat -e/-t/-A`` imply ``-v``; ``ls -R`` titles match GNU; ``ps`` BSD
       letters and ``-o`` lists; ``free`` rewritten in the procps layout;
       ``pgrep`` and ``pkill`` ``-i``
   * - ``9c11aea0``
     - tr, head, tail, tac, wc, od: GNU-compatible options and output
   * - ``3ded5ef8``
     - add the ``users`` applet
   * - ``1e041afa``
     - applet defaults: ``csplit`` and ``stty`` on; the applets that use
       ``crypt()`` and the tools provided by other Curve components off
   * - ``f6ed7133``
     - docs: the Phase 3 behaviour changes
   * - ``d28d4dfa``
     - add the ``pstree`` and ``fuser`` applets
   * - ``d3249547``
     - killall, uptime, w, pwdx, pmap, vmstat, sysctl, watch, top, pgrep,
       pkill: procps and psmisc options and output
   * - ``48746e54``
     - ls: GNU quoting, ignore, sort and time-style options and column
       layout; add ``dir`` and ``vdir``; ``df`` and ``du`` rewritten with GNU
       options
   * - ``3f9491b2``
     - md5sum family and cksum: GNU check options and ``cksum -a``
   * - ``f9bc2192``
     - cut, uniq, seq, timeout, tail, od, split, csplit, fmt:
       GNU-compatible options and output
   * - ``c8f006f5``
     - docs: the second set of Phase 3 changes
   * - ``70637219``
     - hostid: out of the examples, on by default, prints 32 bits
   * - ``d95c03eb``
     - add manual pages for the curio programs and ``scripts/install-man.sh``
   * - ``89eab8ee``
     - lib: add ``show_version()`` for one ``NAME (curio) VERSION`` line and
       ``locale_is_utf8()``; true, false: answer ``--version``
   * - ``18cc9192``
     - top, ps, pgrep, pkill: procps row layout and sort options, ``ps
       --forest`` and the ``-l`` and ``-f`` layouts, ``pkill`` signal anywhere,
       ``pgrep -t`` silent; ``--version`` through ``show_version()``
   * - ``c42c5d26``
     - ls: GNU default time style and ``-w`` column fit
   * - ``4dd3f5c7``
     - watch: procps header, ``-r`` is a flag; fmt: line breaking closer to
       the reference
   * - ``ffc0461e``
     - date: ignore weekday words after a day of the month, ``--debug``; sed:
       ``--debug`` and ``-l``/``--line-length``
   * - ``edd87c7b``
     - uname ``-o`` prints ``Linux``; mktemp replaces every trailing ``X``;
       ``chown OWNER:`` sets the login group; ``logname`` uses
       ``getlogin()``; tail long options
   * - ``6120d1c0``
     - killall, fuser, pmap, pstree, pwdx, sysctl, uptime, vmstat, w, du,
       split: ``-V`` and ``--version`` print the common version line
   * - ``1984847b``
     - man: update the pages for the Phase 3 fixes
   * - ``b09e3821``
     - docs: describe the third set of Phase 3 changes
   * - ``e7ee5d61``
     - follow the locale for the character type: bytes in the C and POSIX
       locales and with no locale, UTF-8 in a UTF-8 locale; one cached state
       in ``lib/utf8.c``
   * - ``9d039f9f``
     - wc, cut, sed, expr, fold, expand, paste, grep, file, echo, find, ls,
       fmt, watch: count and match characters through the locale helpers
   * - ``4e087288``
     - tests: C, unset and UTF-8 locale cases for the character-type change
   * - ``8d47c6a6``
     - man, docs: describe the locale-dependent character type

credere
-------

credere starts at the upstream tag ``v15.1.2`` (commit ``6937121c``). The fork
adds ``COPYING`` and ``docs/credere.rst`` (``e0259a4``), then 26 commits, in
this order. The subjects are the commit subjects.

.. list-table::
   :header-rows: 1
   :widths: 14 24 62

   * - Commit
     - Program
     - Subject
   * - ``77b4eaa``
     - patch (Phase 2)
     - no backup files unless ``-b`` is given
   * - ``631e7fa``
     - diff3, sdiff, zgrep, gzexe (Phase 2)
     - find the Curve tools
   * - ``f95f311``
     - patch (Phase 2)
     - remove files that the patch header says do not exist
   * - ``6b1031d``
     - patch (Phase 2)
     - ignore file names from the patch that leave the directory
   * - ``d9d2e0a``
     - patch (Phase 2)
     - accept ``--binary``
   * - ``6f2c7cc``
     - cmp (Phase 2)
     - do not report EOF when ``-n`` stops the comparison
   * - ``ffdf08b``
     - diff (Phase 2)
     - replace ``xmalloc.c`` and ``xmalloc.h``
   * - ``4edd8e9``
     - patch (Phase 2)
     - replace ``backupfile.c`` and ``backupfile.h``
   * - ``c0b7ce4``
     - find
     - remove ACL support
   * - ``e25b114``
     - find
     - GNU primaries and ``-printf`` directives
   * - ``f2a3b2b``
     - sort
     - ``-R`` without OpenSSL
   * - ``8477cbc``
     - grep
     - GNU options and messages
   * - ``f27b73b``
     - xargs
     - GNU exit statuses, empty input and options
   * - ``42dcc30``
     - stdbuf
     - stop option parsing at the command
   * - ``0cea2ee``
     - xargs
     - replace ``strnsubst.c``
   * - ``c7d8e8e``
     - build
     - meson: add the ``subset`` option for the programs Curve uses
   * - ``97ea8bd``
     - docs
     - list the changes from upstream and the licenses
   * - ``e8320ea``
     - grep
     - matches around NUL bytes
   * - ``9c07269``
     - pathchk
     - an empty name is an error
   * - ``e390d11``
     - all programs
     - every program prints ``NAME (credere) VERSION`` for ``--version``
   * - ``3c9428f``
     - xargs
     - no limit of 255 bytes for an argument replaced by ``-I``
   * - ``89dce82``
     - grep
     - empty pattern with ``-w`` and ``-v -c``, directory error text
   * - ``86b9ba5``
     - find
     - ``,``, ``-fls``, ``-files0-from``, ``--help``, GNU messages, newline in
       ``-regex``
   * - ``df6ca7f``
     - xargs
     - ``--show-limits``, ``--process-slot-var``, ``-p``, ``-o``, ``-L`` with a
       trailing blank
   * - ``280f68d``
     - join
     - ``-i``, ``-j N``, ``-o auto``, ``-z``, ``--check-order``,
       ``--nocheck-order``, ``--header``
   * - ``87bf3ca``
     - docs
     - the readers of the ``--version`` output

The Phase 2 series of eight patches (``scripts/phase2/patches/``) became the
first eight of these commits; the Phase 3 series of six patches became
``c0b7ce4`` to ``42dcc30``. Up to ``9c07269``, the Phase 3 series changes 724
lines in the upstream files (475 added, 249 removed; 1,663 lines in the patch
files), the two series together 1,228 lines. That is above the 500 lines at
which ADR 0027 asks for a fork (ADR 0028). The line counts of the seven later
commits are not measured.

Licenses of the shipped sources
===============================

The files that went into the programs were taken from the link trace of the
credere subset build (``-Wl,-t``): the project files of each program, plus
the compat members ``err.c``, ``reallocf.c``, ``strtonum.c``, ``heapsort.c``,
``merge.c``, ``mktemp.c``, ``setmode.c`` and ``strmode.c``. The static library
``libutil_static`` (``fts.c``, ``rpmatch.c``) is built but linked into
nothing, and ``libchimerautils.so`` is not installed. Every file of the
compiled directories was also scanned for the advertising clause of the
BSD-4-Clause license and for GPL and LGPL notices;
``scripts/phase3/check-credere.sh`` repeats the scan on each build and fails on
a hit, apart from the two known files named in its header. The number of files
in each class was not measured.

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Files
     - Result
   * - ``awk`` (``src.freebsd/awk``)
     - Every ``.c``, ``.h`` and ``awkgram.y`` carries the Lucent Technologies
       permission notice (HPND-style, no exact SPDX identifier); the text is
       in ``src.freebsd/awk/LICENSE``. Accepted by ADR 0014. The parser is
       generated by byacc.
   * - ``diff/diffreg.c``, ``diff3/diff3.c``, and ``patch`` (``patch.c``,
       ``pch.c``, ``inp.c``, ``util.c``, ``common.h``, ``inp.h``, ``pch.h``,
       ``util.h``, ``patch.1``)
     - Caldera International license and Larry Wall's one-condition license
       (``BSD-1-Clause``). These are Phase 2 programs; the credere subset
       builds them with the Phase 3 programs and their notices are unchanged.
       Accepted for these files and nothing else (ADR 0026). The advertising
       condition of the Caldera license applies to advertising that names
       ``diff`` or ``diff3``.
   * - ``find/getdate.y``
     - Public domain (its header: "in the public domain and has no
       copyright"). byacc generates the parser; the generated file contains
       byacc's skeleton and no Bison text.
   * - ``sdiff``, ``patch/pathnames.h``, ``src.compat/signames.c``
     - Public domain.
   * - ``src.compat/b64.c``, ``err.c``, ``reallocf.c``, ``strlfuncs.c``,
       ``strtonum.c``, ``src.freebsd/include/rpmatch.h``
     - No notice of their own. The project's ``LICENSE`` states that custom
       glue code has always been BSD-2-Clause, and these files are covered by
       that statement.
   * - ``grep``, ``find`` (except ``getdate.y``), ``xargs`` (except
       ``strnsubst.c``), ``sort``, ``join``, ``pathchk``, ``stdbuf``,
       ``unexpand``, ``libstdbuf``, the compat and util libraries
     - BSD-2-Clause and BSD-3-Clause. Some files have a notice without an
       SPDX line but with the same conditions.
   * - ``xargs/strnsubst.c``
     - The original carries a custom notice (2002) that allows any use "as
       long as the above copyright and this notice remain intact, along with
       the following statement" and a closing sentence. It is permissive but
       is not on the list of ``docs/license-policy.rst``. Replaced by a
       new file under 0BSD (``0cea2ee``), written from the manual page and the
       interface the caller uses; the original was not read.
   * - ``src.freebsd/compat/strftime.c``
     - BSD-4.3-Tahoe, with an acknowledgement clause (BSD-4-Clause style). It
       stays in the credere tree because the full build uses it. It is not
       compiled in the subset: ``strftime_bsd`` is defined as ``strftime``
       for the whole build, so ``find`` calls the C library. The check
       finds no ``strftime_bsd`` symbol in the installed programs (``check-image.sh``
       and ``check-credere.sh``).
   * - ``pr`` (``pr.c``, ``pr.h``, ``extern.h``, ``egetopt.c``), ``uname.c``,
       ``locate.updatedb.8``
     - BSD-4-Clause. Not built and not shipped (the subset has none of them;
       ``pr`` is a dropped program).
   * - ``users`` (FreeBSD)
     - C++ (links ``libstdc++``). Not used; the ``users`` applet of curio
       replaces it.
   * - byacc 20260126
     - Public domain, according to its ``LICENSE``. A build tool only.
   * - curio
     - 0BSD (``COPYING``), on top of Toybox 0.8.15 (0BSD). The GPL-2.0
       ``kconfig/`` snapshot was removed from the tree before Phase 3.

Libraries and the options that remove them
------------------------------------------

* **libcrypt (libxcrypt, LGPL-2.1).** The curio binary of the research
  configuration linked ``libcrypt.so.2`` through six applets that call
  ``crypt()``: ``su``, ``passwd``, ``login``, ``sulogin``, ``mkpasswd`` and
  ``chsh``. Their default is off at ``1e041afa``. ``readelf -d`` of the
  binary lists only ``libm.so.6`` and ``libc.so.6``. They stay off until the C
  library provides ``crypt`` (ADR 0028; Phase 6).
* **libacl and libattr (LGPL-2.1-or-later).** ACL support is removed from
  ``find`` (``c0b7ce4``). ``find`` needs ``libc`` only. In the removal image
  no program of Phase 3 links ``libcrypt``, ``libacl``, ``libattr``,
  ``libcrypto`` or ``libstdc++`` (``check-removal.sh``: 0).
* **libcrypto (Apache-2.0).** The stock ``sort`` links it for ``-R``. The
  subset builds ``sort`` without it, and ``f2a3b2b`` gives ``-R`` a keyed
  hash instead; ``sort`` needs ``libc`` only.
* ``bsdtar``, ``bsdcpio``, ``bsdcat`` and ``bsdunzip`` (Phase 2) link
  ``libcrypto.so.3`` through ``libarchive``. This is accepted (Apache-2.0)
  and is reported as a note by ``check-removal.sh``.

The license scan found no GPL, LGPL or AGPL notice in the files that the
subset compiles. ``audit/license-verification.rst`` has entries for the
Phase 2 and Phase 3 components.

Notices in the image
--------------------

``build-tools.sh`` installs the licenses and the notices that the BSD-style
licenses require to be kept with binaries into ``/usr/share/licenses``:

* ``curio/``: ``LICENSE`` and ``COPYING``.
* ``credere/``: ``LICENSE``, ``COPYRIGHT`` and ``COPYING`` of the project;
  ``awk.LICENSE`` (the Lucent notice of ``awk``, ADR 0014); and
  ``diffreg.notice``, ``diff3.notice`` and ``patch.notice`` (the Caldera and
  Larry Wall notices of ADR 0026), each the first comment block with a
  Copyright line of ``diffreg.c``, ``diff3.c`` and ``patch.c``. The three
  notice files are 1,910, 1,933 and 1,304 bytes.

The build stops when a notice file is empty or lacks the Caldera text (the
two ``diff`` files) or the Larry Wall text (``patch``). ``check-image.sh``
checks that eight of the files exist and are not empty, and that the notices
carry the Caldera and Larry Wall text. Shipping the notices inside the
``repoc`` packages is Phase 4 work (`Decisions needed`_).

Method
======

Images
------

``containers/Containerfile.phase3`` has three stages.

``build``
    Compiles curio and credere in a throwaway stage from ``phase2``
    (``scripts/phase3/build-tools.sh``, which calls ``build-credere.sh`` and
    ``check-credere.sh``). It checks the SHA-256 of byacc, builds byacc into
    ``/build`` (not installed), builds credere with ``-Dsubset=curve``, builds
    curio with ``make defconfig``, and installs into ``/stage``. Of what credere
    installs, only the Phase 3 programs of ``programs.list``, ``libstdbuf.so``
    and their manual pages go to the image. Only the names that
    ``programs.list`` gives to curio are linked to the curio binary, because
    other applets (``readelf``, ``strings``, ``file``, ``mount``) would shadow
    the programs of other packages. A name that Phase 1, Phase 2 or credere
    already provides is an error, and so is an applet that is missing from
    the binary. The stage also installs the manual pages of curio
    (``scripts/install-man.sh`` of the curio commit, into
    ``/opt/curve/share/man``), the license notices (`Notices in the
    image`_) and ``/etc/man.conf``, which lists ``/opt/curve/share/man``
    before ``/usr/share/man``. ``man`` is mandoc's, which searches the manpath
    in order; without the file ``man sysctl`` rendered sysctl(2) from
    ``/usr/share/man/man2`` instead of the sysctl(8) page of curio. Only
    ``/stage`` leaves the stage.
``shadow``
    Copies ``/stage`` into ``phase2``, puts ``/opt/curve/bin`` first in
    ``PATH`` and indexes the manual pages. The result is ``phase3-shadow``.
    The GNU tools are still installed.
``removal``
    Removes the GNU components (``scripts/phase3/remove-gnu.sh``). The result
    is ``phase3``.
``removal``
    Removes the GNU components (``scripts/phase3/remove-gnu.sh``). The result
    is ``phase3``.

The image builds run without network access under the limits of
``scripts/config.sh``. The manifests used by the removal stage were generated
with ``scripts/phase3/gen-manifests.sh`` (the seven packages built from the
LFS tarballs in ``phase0``) and are in ``scripts/phase3/manifests/``.

Test passes
-----------

``scripts/phase3/run-pass.sh`` runs each package in its own container
(``curve-phase3v-<pass>-<package>``) from the image under test, with the
limits of ``scripts/config.sh``, ``LC_ALL=C.UTF-8`` and the sources mounted
read-only. Passes: ``baseline`` (``phase2``: GNU tools only), ``shadow``
(``phase3-shadow``) and ``removal`` (``phase3``).

* Each package is built in phases (``prepare``, ``configure``, ``build``,
  ``check``, ``install`` into a ``DESTDIR``, or the phases of the recipe).
  The ``check`` phase never stops a run.
* ``scripts/trace/mkwrappers.sh`` writes PATH wrappers for the names of the
  tool lists of Phase 1 and Phase 2 and for ``programs.list``. A wrapper logs
  the call and runs the first match on the image's ``PATH``. The resolved
  target of every wrapper is recorded.
* In the shadow pass, ``pkg-inner.sh`` moves the GNU programs of the seven
  packages to ``/opt/gnu-orig`` and leaves a tripwire at each old path. A
  tripwire writes one line to a log and runs the real program, so calls by
  absolute path (``/usr/bin/sed``, ``#!/usr/bin/env``) are recorded too.
* In the removal pass the GNU programs do not exist. The 21 names without a
  replacement that no ``configure`` script searches for (``gawk`` and
  ``gawk-5.3.2`` are left out of the stubs) have a stub at the end of
  ``PATH``. The stub logs the call and exits with status 127.
* ``pkg-inner.sh`` hashes (SHA-256, Python ``hashlib``, so not with the tools
  under test) every file and symbolic link that the install phase put into
  ``DESTDIR``.
* After each pass ``check-image.sh`` runs in a container of the image; in the
  removal pass ``check-removal.sh`` runs as well.
* ``scripts/phase3/compare-passes.sh`` summarises the passes and compares
  them with the baseline.

The 19 packages are the six Phase 1 stress packages (``flex``, ``xz``,
``libffi``, ``libarchive``, ``curl``, ``musl``), two Phase 2 recipes
(``p2-bzip2-patched``, ``p2-automake-dist``) and eleven recipes of
``scripts/phase3/recipes``:

.. list-table::
   :header-rows: 1
   :widths: 24 28 48

   * - Recipe
     - Source
     - Phases
   * - ``p3-coreutils-distro``
     - coreutils 9.7 with the LFS patches
     - ``autoreconf``, ``configure``, ``build``
   * - ``p3-gcc-configure``
     - gcc 15.2.0
     - ``configure`` (the largest configure scripts of the set)
   * - ``p3-bash``
     - bash 5.3
     - ``configure``, ``build``, ``check`` (``make tests``), ``install``
   * - ``p3-binutils``
     - binutils 2.45
     - out-of-tree ``configure``, ``build``, ``install``
   * - ``p3-python``
     - Python 3.13.7
     - ``configure``, ``build``, 17 test files (``test_subprocess``,
       ``test_shutil``, ``test_os``, ``test_posix``, ``test_glob``,
       ``test_fnmatch``, ``test_pathlib``, ``test_tarfile``,
       ``test_zipfile``, ``test_sysconfig``, ``test_site``,
       ``test_tempfile``, ``test_pty``, ``test_select``, ``test_re``,
       ``test_locale``, ``test_time``)
   * - ``p3-linux``
     - Linux 6.16.1
     - x86_64 ``defconfig``, ``bzImage`` with ``KBUILD_BUILD_TIMESTAMP='Thu
       Jan  1 00:00:00 UTC 1970'``, ``KBUILD_BUILD_USER=u`` and
       ``KBUILD_BUILD_HOST=h``; SHA-256 of ``bzImage`` and ``vmlinux``
   * - ``p3-perl``
     - perl 5.42.0
     - ``Configure``, ``build``, the whole test harness (2,915 files) with
       ``PERL_TEST_CHARNAMES_SEED=12345`` (D20)
   * - ``p3-m4``
     - m4 1.4.20
     - ``configure``, ``build``, test suite
   * - ``p3-gettext``
     - gettext 0.26
     - ``configure``, ``build``
   * - ``p3-autoconf``
     - autoconf 2.72
     - ``configure``, ``build``, the whole test suite
   * - ``p3-libtool``
     - libtool 2.5.4
     - ``configure``, ``build``, test suite

The three passes ran in this order: baseline (30 minutes), removal (33
minutes) and shadow (32 minutes).

Comparison tests
----------------

The research that preceded this phase wrote a black-box comparison suite
(``cases/*.t``, 2,694 cases; 2,688 counted, as the cases in which the GNU
program itself times out are left out) and a Python 3 driver (``compat.py``).
A case is a shell snippet that runs in a fresh directory with a fixed set of
fixture files. It runs once with the GNU programs of ``phase2-shadow`` and once
with the candidate first in ``PATH``; the candidate run has no GNU fallback for
the programs of the seven packages (a missing program gives status 127). A
case passes when the standard output and the exit status equal the GNU
run's. Messages that differ only in wording count as differences. The results
are single runs, and the cases that count processes are noisy. The driver and
the case files are in ``scripts/phase3/compat/``.

The suite has grown since the research: it holds 3,096 cases now (more cases
for the credere programs and more tools), so its totals are not comparable
with the 2,688 counted above. The driver sets the locale of each case from
``CASE_LC_ALL`` (``C``, the default, ``C.UTF-8`` or ``UNSET`` for no
``LC_ALL``; ``0d614ef``). Before that option existed it forced ``LC_ALL=C``
in every case, whatever the environment of ``run-compat.sh`` said, so every
count of the comparison suite in the first version of this audit is a count
for the C locale (D26). The ``run-compat.sh`` of the repository puts only
curio on the candidate path; the tools that are not under test (``grep``,
``awk``, ``sort``, ``find``, ``xargs``) are then missing, and the cases that
call them as helpers fail with "command not found". The counts below that say
"with the GNU programs as helpers" are runs with those tools taken from the
GNU image.

Results per package and pass
============================

Every phase except the test phases exited 0 in all 57 builds. In the table
the test result is the one of the baseline pass; it is the same in the shadow
and the removal pass except for the two rows that say otherwise.

.. list-table::
   :header-rows: 1
   :widths: 20 24 10 46

   * - Package
     - Phases
     - Files
     - Test result
   * - ``flex``
     - prepare, configure, build, check, install
     - 38
     - 114 PASS, 0 FAIL/ERROR
   * - ``xz``
     - prepare, configure, build, check, install
     - 153
     - 18 PASS, 0 FAIL/ERROR
   * - ``libffi``
     - prepare, configure, build, check, install
     - 13
     - 2460 expected passes
   * - ``libarchive``
     - configure, build, check, install
     - 56
     - 5 PASS, 0 FAIL/ERROR
   * - ``curl``
     - configure, build, install
     - 550
     - no test suite
   * - ``musl``
     - configure, build, install
     - 235
     - no test suite
   * - ``p2-bzip2-patched``
     - prepare, build, check
     - -
     - ``make test`` exit 0
   * - ``p3-coreutils-distro``
     - prepare, configure, build
     - -
     - no test suite
   * - ``p2-automake-dist``
     - ``distcheck`` with ``tar-v7``, ``tar-ustar``, ``tar-pax``
     - -
     - all three exit 0
   * - ``p3-gcc-configure``
     - prepare, configure
     - -
     - no test suite
   * - ``p3-bash``
     - configure, build, check, install
     - 163
     - exit 0, 86 tests run
   * - ``p3-binutils``
     - configure, build, install
     - 354
     - no test suite
   * - ``p3-python``
     - configure, build, check
     - -
     - 17 test files; baseline: 4,113 tests run, 735 skipped, 1 file failed
       (``test_posix``). Shadow and removal: 4,113 run, 1 failure, 735
       skipped, 2 files failed (``test_posix``, ``test_subprocess``). The
       check phase exits 2 in all three passes.
   * - ``p3-linux``
     - configure, build
     - -
     - ``bzImage`` and ``vmlinux`` digests equal in the three passes
       (`Kernel`_)
   * - ``p3-perl``
     - configure, build, check
     - -
     - 2,915 files in each pass; the same five files fail in each (below).
       The check phase exits 2 in all three passes.
   * - ``p3-m4``
     - configure, build, check
     - -
     - 366 total, 319 PASS, 47 SKIP, 0 FAIL
   * - ``p3-gettext``
     - configure, build
     - -
     - no test suite
   * - ``p3-autoconf``
     - configure, build, check
     - -
     - 557 tests behaved as expected, 52 skipped
   * - ``p3-libtool``
     - configure, build, check
     - -
     - 6 total, 4 PASS, 2 SKIP, 0 FAIL

``p2-automake-dist`` exits 0 with each of the three tar formats in all three
passes.

Python
------

The baseline fails ``test_posix`` (three errors). With curio ``test_subprocess``
fails as well, in both the shadow and the removal pass:
``test_restore_signals`` expects a child to inherit an ignored ``SIGPIPE``
different from the restored one, and the ``grep`` child shows ``SigIgn:
0000000000000000`` in both cases, because curio resets ``SIGPIPE`` to the
default when it starts (ADR 0028).

Perl
----

The files that fail are the same in all three passes: ``run/todo.t`` and four
``Net-Ping`` tests that need a raw socket (``001_new.t``, ``110_icmp_inst.t``,
``500_ping_icmp.t``, ``520_icmp_ttl.t``). They fail in the baseline too.
``Files=2915`` is the same in every run. The ``Tests=`` figure of the harness
summary used to differ from run to run; it is now the same in the three
passes.

.. list-table::
   :header-rows: 1
   :widths: 50 25 25

   * - Pass (this verification, seed fixed by the recipe)
     - ``Files=``
     - ``Tests=``
   * - baseline (GNU tools)
     - 2915
     - 1,338,856
   * - shadow
     - 2915
     - 1,338,856
   * - removal
     - 2915
     - 1,338,856

The three counts are equal (difference 0). In the removal pass
``lib/charnames.t`` and ``porting/checkcase.t`` both reported ``ok``. With one
run per pass this shows that the figure is equal here, not how far it could
vary.

Before the seed was fixed, the figure was this:

.. list-table::
   :header-rows: 1
   :widths: 50 25 25

   * - Run
     - ``Tests=``
     - Difference to the baseline of that verification
   * - baseline, first verification (GNU tools)
     - 1,338,848
     - 0
   * - shadow, first verification
     - 1,338,773
     - -75
   * - removal, first verification
     - 1,338,750
     - -98
   * - baseline, research (``phase2-shadow``, GNU tools)
     - 1,338,810
     - -38
   * - removal, dry run with an earlier curio (``f6ed7133``)
     - 1,338,909
     - +61
   * - research runs with curio (earlier builds)
     - 1,338,746 and 1,338,780
     - -102 and -68
   * - Phase 2 baseline (``phase1``, GNU tools)
     - 1,338,746
     - -102
   * - Phase 2 shadow and removal
     - 1,338,714 and 1,338,661
     - -134 and -187

The figure differed between two runs with the GNU tools alone, and the Phase 2
runs differed in the same way, so it was not a property of the Phase 3 tools.
A later measurement found the cause (six runs in the ``phase2-shadow`` image
with the GNU tools, three in a Phase 3 image and three more in the GNU image
with the seed fixed; the logs of these runs were not kept, and the figures
come from a summary of them):

* Two test files produce the whole variation. The other 2,913 files report
  the same number of tests in every run, and the same five files fail each
  time.
* ``lib/charnames.t`` calls ``srand`` without a seed and tests a random sample
  of about 10 percent of the regular Unicode names, plus one algorithmic name
  for every block of 256 code points. It reported 27,419, 27,455, 27,249,
  27,428, 27,350 and 27,234 tests in the six GNU runs and 27,384, 27,386 and
  27,340 in the three Phase 3 runs. With ``PERL_TEST_CHARNAMES_SEED=12345``
  three GNU runs gave the same total (1,338,855).
* ``porting/checkcase.t`` reported 11,522 tests in two of 12 runs and 11,521
  in the others. It runs one test for every distinct case-folded file name in
  the build tree, so temporary files of tests that run in parallel show up
  (inferred from reading the test).
* ``mbi_rand.t`` always runs 512 tests; its number of
  skips varies (4 skips when a random number is zero) and does not change
  ``Tests=``.
* Without the first two files the total is 1,299,897 in all six GNU runs. The
  totals of the whole harness ranged from 1,338,652 to 1,338,873 in the GNU
  runs and from 1,338,758 to 1,338,804 in the Phase 3 runs, so the variation
  is the same with the GNU and the Phase 3 tools.

The recipe ``scripts/phase3/recipes/p3-perl.sh`` now sets
``PERL_TEST_CHARNAMES_SEED=12345`` in its ``check`` phase. The remaining
variation, one test of ``porting/checkcase.t``, is consistent with the
difference of one between the earlier seeded measurement (1,338,855) and this
verification (1,338,856); no allowance was needed in this verification.
``compare-passes.sh`` compares ``Files=`` and the list of failing files and
shows ``Tests=`` for information (see `Fixed`_ P16).

Digests of the installed files
==============================

Eight packages have an install phase: ``flex``, ``xz``, ``libffi``,
``libarchive``, ``curl``, ``musl``, ``p3-bash`` and ``p3-binutils``.

.. list-table::
   :header-rows: 1
   :widths: 18 12 12 20 20 18

   * - Package
     - Files
     - Shadow: other differences
     - Shadow: known unstable
     - Removal: other differences
     - Removal: known unstable
   * - ``flex``
     - 38
     - 0
     - 0
     - 0
     - 0
   * - ``xz``
     - 153
     - 0
     - 0
     - 0
     - 0
   * - ``libffi``
     - 13
     - 0
     - 0
     - 0
     - 0
   * - ``libarchive``
     - 56
     - 0
     - 0
     - 0
     - 0
   * - ``curl``
     - 550
     - 0
     - 0
     - 0
     - 0
   * - ``musl``
     - 235
     - 0
     - 1
     - 0
     - 1
   * - ``p3-bash``
     - 163
     - 0
     - 0
     - 0
     - 0
   * - ``p3-binutils``
     - 354
     - 0
     - 8
     - 0
     - 8

The file lists (names and kinds) equal the baseline's in all eight packages
and both passes.

Files allowed to differ
-----------------------

These nine files also differ between two builds with the GNU tools alone
(measured with two baseline runs in the research; the fresh baseline of this
verification differs from the research baseline in the same nine files).
``compare-passes.sh`` lists them explicitly and accepts no other difference.

* ``musl``: ``usr/local/musl/lib/libc.a``
* ``p3-binutils``: ``usr/lib/libbfd.a``, ``usr/lib/libctf-nobfd.a``,
  ``usr/lib/libctf.a``, ``usr/lib/libgprofng.a``, ``usr/lib/libopcodes.a``,
  ``usr/lib/libsframe.a``, ``usr/lib/gprofng/libgp-collectorAPI.a`` and
  ``usr/share/doc/gprofng/examples.tar.gz`` (a tar archive made from some of
  the static archives' sources)

In both the shadow and the removal pass these nine files differ from the
baseline; every other installed file (1,553 of the 1,562 files of the eight packages)
has the baseline digest.

Kernel
------

.. list-table::
   :header-rows: 1
   :widths: 20 12 68

   * - Pass
     - Equal?
     - SHA-256
   * - baseline (fresh)
     - -
     - ``arch/x86/boot/bzImage``
       ``f407ca14b25d65b2b97c475d18b6fd29f94d98fa2e9d444d6ab40c4c9128b9e8``;
       ``vmlinux``
       ``ff3add107a5fbe98d9350966c2f101606aeda2c932b3cacdd49ecd03b9aa7e98``
   * - shadow
     - yes
     - same two digests
   * - removal
     - yes
     - same two digests

The fresh baseline also equals the research baseline (made with
``phase2-shadow``), so the GNU build of the kernel is reproducible across runs
and images. With the Toybox ``awk`` of the research the image differed (a
literal ``{`` in a regular expression made the ORC table go missing, with every
step exiting 0); with credere's ``awk`` it does not.

Proof that the Phase 3 tools ran
================================

* ``compare-passes.sh`` records where the wrapped names of ``programs.list``
  resolve. Baseline: 0 of 133 names resolve to ``/opt/curve/bin`` (all to
  ``/usr/bin``). Shadow: 110 of 133 resolve to ``/opt/curve/bin``; the other
  names are the programs without a replacement, which resolve to the GNU
  files in ``/usr/bin``. Removal: 110 of 131 resolve to ``/opt/curve/bin``;
  the others resolve to the logging stubs in ``/opt/trip-bin``.
* In the removal pass the GNU programs of the seven packages do not exist, so
  a call can only reach a replacement or a stub. The stubs recorded **no
  call** in any of the 19 packages (0 hits).
* In the shadow pass the tripwires at the old GNU paths recorded 26,066
  calls in total (0 in the baseline, which has no tripwires). They show that
  the mechanism records calls by absolute path. The calls per program were:
  ``grep`` 10,367, ``mkdir`` 7,447, ``uname`` 4,040, ``stty`` 1,558, ``pwd``
  1,107, ``gawk`` 676, ``env`` 659, ``rm`` 44, ``echo`` 44, ``sed`` 37,
  ``cat`` 34, ``touch`` 15, ``ls`` 13, ``true`` 9, ``chmod`` 6, ``false`` 5,
  and one each of ``sleep``, ``rmdir``, ``printf``, ``ln`` and ``cp``. The
  first verification of the Phase 3 images counted 15,699 calls: the same
  figures except ``grep`` (2) and ``uname`` (4,038).
* The large counts have three causes. ``configure`` scripts probe ``PATH`` for
  a ``mkdir`` that identifies itself as GNU and for ``gawk``, so in the shadow
  pass they select the GNU programs, which the removal pass does not offer
  (the scripts then use ``install-sh -d`` and the ``awk`` they find).
  ``uname``, ``stty``, ``pwd``, ``env`` and ``echo`` are called by absolute
  path by ``configure`` scripts and test suites (autoconf, libtool, libffi,
  gettext). The calls of ``grep`` come from the ``--version`` line of
  credere's ``grep`` (`Why the shadow pass calls GNU grep`_).
* The call logs show the Phase 3 programs in the places where the GNU
  programs ran. For example, in the removal pass ``p3-linux`` called ``rm``
  3,925 times, ``sed`` 1,066, ``mkdir`` 901, ``wc`` 399, ``tr`` 364, ``xargs``
  286, ``grep`` 69, ``awk`` 4 and ``find`` 4; ``p3-coreutils-distro`` called
  ``rm`` 3,003, ``mkdir`` 1,545, ``cat`` 1,297, ``sed`` 1,175 and ``grep``
  1,033; ``p3-perl`` called ``rm`` 1,434, ``touch`` 1,259, ``chmod`` 1,247,
  ``grep`` 585, ``cat`` 585, ``sed`` 534 and ``awk`` 32.
* Versions: ``ls (curio) 0.8.15`` (every curio applet prints ``NAME (curio)
  0.8.15``), ``grep (credere) 15.1.2-curve`` (every credere program prints
  ``NAME (credere) 15.1.2-curve``). The earlier forms were ``curio 0.8.15``,
  ``grep (BSD grep, GNU compatible) 2.6.0-FreeBSD``, ``sort 2.3-FreeBSD`` and
  ``awk version 20250804``.

.. list-table:: Tripwire hits per package
   :header-rows: 1
   :widths: 28 24 24 24

   * - Package
     - Shadow pass (calls of GNU programs)
     - Shadow pass, first verification
     - Removal pass (calls of removed programs)
   * - ``flex``
     - 72
     - 45
     - 0
   * - ``xz``
     - 250
     - 229
     - 0
   * - ``libffi``
     - 1,693
     - 1,675
     - 0
   * - ``libarchive``
     - 974
     - 956
     - 0
   * - ``curl``
     - 1,246
     - 1,246
     - 0
   * - ``musl``
     - 0
     - 0
     - 0
   * - ``p2-bzip2-patched``
     - 0
     - 0
     - 0
   * - ``p3-coreutils-distro``
     - 1,560
     - 1,533
     - 0
   * - ``p2-automake-dist``
     - 75
     - 75
     - 0
   * - ``p3-gcc-configure``
     - 157
     - 68
     - 0
   * - ``p3-bash``
     - 195
     - 185
     - 0
   * - ``p3-binutils``
     - 439
     - 136
     - 0
   * - ``p3-python``
     - 9
     - 6
     - 0
   * - ``p3-linux``
     - 0
     - 0
     - 0
   * - ``p3-perl``
     - 1,017
     - 1,017
     - 0
   * - ``p3-m4``
     - 939
     - 820
     - 0
   * - ``p3-gettext``
     - 2,625
     - 2,485
     - 0
   * - ``p3-autoconf``
     - 9,064
     - 3,883
     - 0
   * - ``p3-libtool``
     - 5,751
     - 1,340
     - 0
   * - Total
     - 26,066
     - 15,699
     - 0

Why the shadow pass calls GNU grep
----------------------------------

The calls of ``grep`` come from the ``configure`` and ``libtool`` scripts and
from the autoconf and libtool test suites, which call ``/usr/bin/grep`` by
absolute path (arguments in the call log such as ``--version``, ``-E -v
^(a[cs]_.*|(exec_)?prefi...``, ``^# Generated by .*libtool``, ``AC_INIT``).
The rise from 2 to 10,367 follows the change of the ``--version`` line of
``grep`` (``grep (BSD grep, GNU compatible) 2.6.0-FreeBSD`` before, ``grep
(credere) 15.1.2-curve`` now; D17). One experiment in the final
``phase3-shadow`` image shows the effect: a ``configure.ac`` with only
``AC_INIT``, ``AC_PROG_GREP``, ``AC_PROG_EGREP`` and ``AC_PROG_FGREP``, run
through the ``autoconf`` of the image and the generated ``configure`` (the
program output and ``config.log`` were read, not the macro sources).

.. list-table::
   :header-rows: 1
   :widths: 50 50

   * - Setup (``PATH=/opt/curve/bin:/usr/bin:/usr/sbin``)
     - Result
   * - as in the image (``/opt/curve/bin/grep`` is ``grep (credere)
       15.1.2-curve``, ``/usr/bin/grep`` is ``grep (GNU grep) 3.12``)
     - ``GREP=/usr/bin/grep``, ``EGREP='/usr/bin/grep -E'``,
       ``FGREP='/usr/bin/grep -F'``
   * - a wrapper first in ``PATH`` that prints ``grep (GNU grep) 3.12 [wrapper
       over credere]`` for ``--version`` and runs credere's ``grep`` for
       everything else
     - ``GREP`` is the wrapper, and the same for ``EGREP`` and ``FGREP``
   * - control: the same wrapper, whose ``--version`` prints ``grep (credere)
       15.1.2-curve``
     - ``checking for grep that handles long lines and -e... /usr/bin/grep``

The generated ``configure`` does not take the first working ``grep`` in
``PATH``. It takes ``/usr/bin/grep``, which identifies itself as GNU, over
credere's ``grep``, whose version line does not name GNU, and it takes a
``grep`` that is first in ``PATH`` when only its ``--version`` text says GNU
(the wrapper behaves as credere's ``grep`` otherwise). In this test the version
line alone changes the choice: the wrapper is chosen when its text says GNU
and ``/usr/bin/grep`` when it does not. The scripts that ``configure`` and
libtool generate keep ``$GREP`` and call it by absolute path, which explains
the calls. ``docs/credere.rst`` of credere describes the same reader of the
line (the ``configure`` scripts of autoconf take a ``grep`` whose ``--version``
has the word ``GNU`` at once and test any other).

The limits of the experiment: one minimal ``configure.ac`` and one autoconf
version (2.72, the one in the image). The selection was not traced in the
builds of the 19 packages: the figure of 10,367 calls is explained by this
experiment and not traced per package. The effect is limited to the
shadow pass. In the removal pass no GNU ``grep`` exists, the scripts use
credere's ``grep``, and every result equals the baseline's. In the shadow pass
these test suites exercise credere's ``grep`` less than before.

Compatibility with the GNU tools
================================

The numbers are cases that give the same standard output and exit status as
the GNU program. The counts are for the C locale unless a locale is named
(see D26).

curio
-----

The results of two measurements are given. The first is the research
measurement that the first version of this audit reported (2,688 counted
cases, before the Phase 3 changes and after the first and second sets of
changes). The second is the measurement of the fixes of this verification, on
the suite as it is in the repository now (3,096 cases).

First measurement
~~~~~~~~~~~~~~~~~

The suite was run against curio before the Phase 3 changes (the unmodified
tree, with the research configuration) and after them. The count covers
2,688 cases and every tool of the suite; the table lists the tools whose count
changed, as ``before / cases`` and ``after / cases``. A run with the
research configuration keeps ``grep``, ``find``, ``xargs`` and ``sort`` in
the binary so that every tool can be compared; the final ``defconfig``
binary omits them. "After" is the result recorded at the end of the second set of
changes (``c8f006f5``).

.. code-block:: text

   tool        before    after
   cat          12/22    22/22
   chgrp         4/5      5/5
   chmod        20/23    22/23
   chown         7/11     9/11
   cksum         4/7      7/7
   cp           28/46    45/46
   csplit        5/15    15/15
   cut          16/24    22/24
   date         57/84    80/84
   df            8/20    20/20
   dir           0/1      1/1
   du           12/28    28/28
   expr         27/39    38/39
   fmt           2/11    11/11
   free          8/23    23/23
   fuser         0/17    17/17
   head         20/25    24/25
   install      23/36    36/36
   killall      10/24    21/24
   ln           11/17    17/17
   ls           31/47    42/47
   md5sum        7/22    22/22
   mkdir        10/14    14/14
   mkfifo        2/4      3/4
   mknod         1/3      2/3
   mktemp       15/18    18/18
   mv           14/20    19/20
   od           16/32    32/32
   pgrep        20/39    32/39
   pkill        11/19    13/19
   pmap          5/12    12/12
   ps           32/72    63/72
   pstree        0/23    22/23
   pwdx          2/4      4/4
   realpath     16/21    19/21
   rm           13/22    22/22
   rmdir         3/5      5/5
   sed         132/178  175/178
   seq          19/25    24/25
   sha256sum     5/10    10/10
   split         7/23    23/23
   stat         18/28    27/28
   sysctl       15/27    27/27
   tac           3/6      6/6
   tail         20/28    28/28
   timeout      15/20    19/20
   top           5/28    16/28
   touch        22/29    29/29
   tr           38/42    41/42
   uniq         11/20    20/20
   uptime        5/7      7/7
   users         0/1      1/1
   vdir          0/1      1/1
   vmstat        5/18    18/18
   w             1/10    10/10
   watch         6/12    11/12
   wc           17/29    25/29
   ALL        1705/2688  2214/2688

The run after the first set of changes counted 1,968 of 2,688.
The 57 tools above account for the whole difference of 509 cases. The ``pgrep``,
``pkill``, ``killall`` and other process cases count processes, and a single
run is noisy. The tools that the table does not list did not change.
``pmap`` and ``vmstat`` print values that change between runs (``Pss``,
context switches per second), so those cases cannot be compared byte for
byte; the figures are those of the record.

After the Phase 3 fixes
~~~~~~~~~~~~~~~~~~~~~~~

The suite in the repository has 3,096 cases. The comparison is between
``d95c03eb`` (``70637219`` plus the manual pages) and the pinned commit
``8d47c6a6``, in the C locale and with the GNU programs as helpers for the
tools that are not under test. The counts of the first measurement are for a
different set of cases and are not comparable with these: ``d95c03eb`` passes
2,906 of 3,096. For the tools that the fixes of D1 to D9 changed:

.. list-table::
   :header-rows: 1
   :widths: 16 12 20 20 32

   * - Tool
     - Cases
     - ``d95c03eb``
     - ``8d47c6a6``
     - ``8d47c6a6`` under ``LC_ALL=C.UTF-8``
   * - ``top``
     - 28
     - 16
     - 27
     - 26
   * - ``ls``
     - 47
     - 45
     - 46
     - 44
   * - ``date``
     - 84
     - 80
     - 81
     - 79
   * - ``pgrep``
     - 39
     - 33
     - 35
     - 35
   * - ``pkill``
     - 22
     - 13
     - 17
     - 17
   * - ``pidof``
     - 17
     - 13
     - 14
     - 14
   * - ``ps``
     - 72
     - 63
     - 65
     - 65
   * - ``sed``
     - 178
     - 175
     - 177
     - 177
   * - Total
     - 3,096
     - 2,906
     - 2,932
     - 2,918

No case that passed at ``d95c03eb`` failed at ``8d47c6a6`` in the C locale.
Further runs of the same suite:

* The change of the character type (D18) moved ``cut`` from 22 to 23 of 24,
  ``sed`` from 176 to 177 of 178 and ``wc`` from 25 to 27 of 29 (``b09e3821``
  to ``8d47c6a6``, C locale; the totals went from 2,928 to 2,932). Under
  ``LC_ALL=C.UTF-8`` the same three tools improved, and the total went from
  2,915 to 2,918 (``wc`` from 26 to 27). With no locale variable set the total
  went from 2,927 to 2,930; ``ls`` 46 to 44 of 47 in that run is not the
  change: two cases (``t``, ``sort-time``) sort files that the fixture creates
  in the same instant, and three further ``ls`` runs with no locale gave 46 of
  47 on ``b09e3821`` three times and 46, 46 and 45 of 47 on ``8d47c6a6``.
* The unmodified ``run-compat.sh`` (candidate path with curio only) gave 1,538
  at ``d95c03eb``, 1,550 at ``b09e3821`` and 1,554 at ``8d47c6a6``. ``sed``
  gives 173 of 178 there at ``d95c03eb`` and 175 with the GNU programs as
  helpers: two cases (``i-inplace-bak-star``, ``long-line``) call ``grep`` and
  ``awk``, which the candidate path removes.
* ``ls -C`` and ``-x`` with ``-w`` against GNU: 1,300 comparisons that
  fix the widths where GNU changes the number of columns, and 4,800 random
  ones: 0 differences (D2).
* 152 command lines of probes against GNU for the character type. The lines
  that differ from GNU, from ``b09e3821`` to ``8d47c6a6``: C locale 68 to 21,
  no locale 68 to 21, ``C.UTF-8`` 30 to 21, ``en_US.ISO-8859-1`` 65 to 30; no
  line got worse. ``ja_JP.eucjp``: 11 of 11 lines equal to GNU.
* ``make tests`` of curio: the same 20 tests fail at ``d95c03eb`` and at
  ``8d47c6a6`` (``chattr`` five, ``du`` nine, ``hostname set``, ``losetup``
  four, ``rm`` on a read-only file system), all because of the container
  environment; every test added by the fixes passes. The binary links
  ``libc`` and ``libm`` only.

credere
-------

The table is the measurement of the build that ended at ``9c07269``, before the
changes that fixed D11 and D13 to D16 (``3c9428f``, ``89dce82``, ``86b9ba5``,
``df6ca7f``, ``280f68d``) and before the version line (``e390d11``). The
suite ran in ``phase2-shadow`` with the ten programs of the build in the
candidate path; every other program of the seven packages fell back to GNU, so
pipelines such as ``| od`` or ``| sort`` use the GNU programs. GNU against GNU
passes every case by construction. The pinned build (``87bf3ca``) was not run
through the comparison suite in this verification (not measured); the
repository holds comparison cases for its ``grep``, ``find``, ``xargs`` and
``join`` changes (``f9bf5dc``: 375 added lines in ``cases/``). The curio
runs above take ``grep``, ``find``, ``sort``, ``xargs`` and ``join`` from the
GNU image, so their per-tool counts for these tools are GNU against GNU and say
nothing about credere.

.. list-table::
   :header-rows: 1
   :widths: 14 10 18 18 18 22

   * - Tool
     - Cases
     - Research chimerautils
     - Unpatched subset
     - Patched subset
     - Cases that still differed
   * - ``grep``
     - 149
     - 128
     - 136
     - 146
     - ``-vc ''``, the text of the directory error, ``--version``
   * - ``find``
     - 143
     - 110
     - 115
     - 132
     - 3 are clock artefacts of the case; ``-fls``, ``-files0-from``, ``,``,
       messages, ``--version``, a newline in ``-regex``
   * - ``xargs``
     - 53
     - 35
     - 36
     - 46
     - ``-p``, ``-o``, ``--show-limits``, ``--process-slot-var``, ``-L`` with a
       trailing blank, messages
   * - ``sort``
     - 68
     - 62
     - 63
     - 65
     - ``-R --random-source`` order, messages, ``--version``
   * - ``awk``
     - 265 (the record also gives 261)
     - 203
     - 214
     - 214
     - gawk-only features and messages (the program is unpatched)
   * - ``join``
     - 17
     - 10
     - 10
     - 10
     - ``-i``, ``-j N``, ``-o auto``, ``-z``, ``--check-order``, ``--header``
   * - ``unexpand``
     - 4
     - 4
     - 4
     - 4
     -
   * - ``pathchk``
     - 4
     - 3
     - 3
     - 3
     - message text
   * - ``stdbuf``
     - 12
     - 5
     - 5
     - 12
     -

The column "Research chimerautils" is the stock chimerautils 15.1.2 of the
research, built with its own meson files. Its numbers are lower in part
because that candidate path also held BSD ``od``, ``stat`` and other programs
that are not in the subset. "Unpatched subset" is the same harness on the
subset build without the Phase 3 patches.

The NUL-byte fixes of ``grep`` and the ``pathchk`` fix (``e8320ea``,
``9c07269``) came with new cases for the suite. With them, ``grep`` passes 171
of 174 cases (the old 146 of 149 and 25 of 25 new ones) and ``pathchk`` 13 of
14 (the old 3 of 4 and 10 of 10 new ones). In the probe commands that were
used to find the NUL-byte differences (outputs of 4,131 and 4,774 lines), the
final build differs from GNU in neither standard output nor exit status,
except for the empty-pattern cases with ``-v`` and ``-w`` (D13), which were left
out on purpose and were fixed later by ``89dce82``.

The Phase 2 tests (``scripts/phase2/tests``) gave identical counts for the
Phase 2 programs built from the patch series and from the credere commits:
``gzip`` 95 passed and 3 failed, the ``diff`` group 167 and 12, ``patch`` 100
and 12, ``tar`` 152 and 45.

The differences that remain are listed under `Not fixed (differences that
remain)`_; D11 and D13 to D16, which the table lists as differences, are fixed
in the pinned build (`Fixed`_).

GNU components removed
======================

``scripts/phase3/gen-manifests.sh`` builds each of the seven packages from its
LFS tarball into a ``DESTDIR`` with the book's options and records the
installed paths in ``scripts/phase3/manifests/``. ``remove-gnu.sh`` first
replaces the ``/usr/bin`` or ``/usr/sbin`` entry of every program with a
replacement by a link into ``/opt/curve/bin``, one ``rename`` per name, so the
name never stops resolving. It then removes the other files, the directories
they leave empty, rebuilds ``/usr/share/info/dir`` and re-indexes the manual
pages.

.. list-table::
   :header-rows: 1
   :widths: 18 10 14 16 20 22

   * - Package
     - Manifest files
     - Replaced by a link
     - Dropped programs
     - Other files removed
     - Kept
   * - coreutils 9.7
     - 300
     - 94
     - 10
     - 195
     - ``/usr/share/info/dir`` (shared)
   * - findutils 4.10.0
     - 53
     - 2
     - 2
     - 48
     - ``/usr/share/info/dir``
   * - grep 3.12
     - 51
     - 3
     - 0
     - 47
     - ``/usr/share/info/dir``
   * - sed 4.9
     - 45
     - 1
     - 0
     - 43
     - ``/usr/share/info/dir``
   * - gawk 5.3.2
     - 127
     - 1
     - 3
     - 122
     - ``/usr/share/info/dir``
   * - procps-ng 4.0.5
     - 162
     - 13
     - 4
     - 145
     - nothing
   * - psmisc 23.7
     - 106
     - 3
     - 4
     - 99
     - nothing
   * - Total
     - 844
     - 117
     - 23
     - 699
     -

The counts are for the manifests. The removal log of ``remove-gnu.sh`` counts
the files that were present and removed: 205, 50, 47, 42, 125, 148 and 103 for
the seven packages. Each equals "dropped programs" plus "other files removed"
of its row, except for two files that the manifests list and the image does
not have (``/usr/share/man/man1/sed.1`` and ``/usr/lib/libproc2.la``). The
links are not counted as removed. The manifests share no path with the
util-linux manifest of the research.

Links (117)
    106 curio names and 11 credere names (``awk``, ``egrep``, ``fgrep``,
    ``find``, ``grep``, ``join``, ``pathchk``, ``sort``, ``stdbuf``,
    ``unexpand``, ``xargs``). ``/usr/sbin`` holds ``chroot`` and ``sysctl``;
    the rest are in ``/usr/bin``.

Dropped programs (23)
    ``b2sum``, ``basenc``, ``chcon``, ``dircolors``, ``gawk``,
    ``gawk-5.3.2``, ``gawkbug``, ``hugetop``, ``locate``, ``numfmt``,
    ``peekfd``, ``pidwait``, ``pinky``, ``pr``, ``prtstat``, ``pslog``,
    ``pstree.x11``, ``ptx``, ``runcon``, ``slabtop``, ``sum``, ``tload``,
    ``updatedb``.

Other files removed (699)
    Manual pages, Info files, message catalogs, the gawk extensions,
    ``/usr/share/awk``, ``/usr/libexec/awk``,
    ``/usr/libexec/coreutils/libstdbuf.so``, ``/usr/libexec/frcode``,
    ``gawkapi.h``, libproc2 with its headers and pkg-config file, and the
    documents of the packages. libproc2 was removed after the script found no
    file outside procps-ng that links it.

Kept
    ``kill`` (util-linux), ``/usr/bin/env`` and the other links,
    ``/usr/share/info/dir`` (rebuilt with ``install-info``), and the shared
    directories. ``libstdbuf.so`` is in ``/opt/curve/lib``.

``dir`` and ``vdir`` are curio applets in this build. The build script has a
fallback of two scripts (``ls -C -b`` and ``ls -l -b``) for a curio without
them; it was not used.

Verification of the removal
---------------------------

``scripts/phase3/check-removal.sh`` runs in the removal image (exit status 0,
``failed checks: 0``).

* Names with a replacement that resolve outside ``/opt/curve/bin``: 0.
* Links in ``/usr/bin`` and ``/usr/sbin`` checked: 117, bad: 0.
  ``/usr/bin/env`` exists; ``/usr/bin/awk`` points to
  ``/opt/curve/bin/awk``; ``egrep`` and ``fgrep`` resolve to ``grep``;
  ``/usr/bin/kill`` is the util-linux file.
* Programs without a replacement (23 names of ``programs.list``): none is
  found in ``PATH``, ``/usr/bin``, ``/usr/sbin`` or ``/opt/curve/bin``.
* Files of the seven manifests that are still present: 0. Directories of the
  packages that are still present: none, apart from shared directories.
* libproc2 (library, headers, pkg-config file), ``/usr/libexec/coreutils``,
  ``/usr/lib/gawk``, ``/usr/libexec/awk``, ``/usr/share/awk``,
  ``/usr/libexec/frcode`` and ``gawkapi.h`` are gone; ``libstdbuf.so`` is in
  ``/opt/curve/lib``.
* GNU message catalogs of the seven packages left: 0.
* ELF files under ``/usr`` and ``/opt``: 1,231; with a missing library: 0;
  linking libproc2: 0.
* Libraries of the Phase 3 programs: ``curio`` needs ``libc`` and ``libm``;
  ``awk`` needs ``libc`` and ``libm``; ``grep``, ``find``, ``xargs``,
  ``sort``, ``join``, ``unexpand``, ``pathchk``, ``stdbuf`` and
  ``libstdbuf.so`` need ``libc`` only. Forbidden links (``libcrypt``,
  ``libacl``, ``libattr``, ``libcrypto``, ``libstdc++``) in the Phase 3
  programs: 0.
* The only dangling symbolic link is ``/var/lock`` (it points into ``/run``).
* ``#!/usr/bin/env sh`` works.

``check-removal.sh`` is written for the removal image only. On the shadow
image it would report the GNU files that remain, by design; it was not run
there.

``scripts/phase3/check-image.sh`` ran in the final shadow and removal images
(95 ok, 0 FAIL each; ``check-removal.sh`` in the removal image: 7 ok lines, 0
failed checks). On the images of the 19-package passes (``67b70f085dc2`` and
``6933966699fe``) it gave 94 ok, 0 FAIL; the final images differ by the check
``man sysctl shows the curio page, SYSCTL(8)``. The first version of this
audit had 73 checks. The checks cover:

* the resolution of every program that has a replacement;
* the libraries of the Phase 3 programs and the absence of FSF text, of
  ``strftime_bsd`` and of a Bison banner in the credere programs;
* the manual pages: ``man -w`` finds each page of the credere programs and
  the curio pages of ``ls``, ``cp``, ``sed``, ``ps``, ``top``, ``pstree``,
  ``fuser``, ``hostid`` and ``sysctl``; every page in
  ``/opt/curve/share/man/man1`` renders (162 pages, 56 of them before the
  curio pages were installed); ``man sysctl`` renders the curio page
  ``SYSCTL(8)``;
* about 40 functional checks of the text programs (``sed``, ``grep``,
  ``egrep``, ``fgrep``, ``find``, ``xargs``, ``sort``, ``awk``, ``join``,
  ``pathchk`` including the empty name, ``unexpand``, ``stdbuf``), the
  coreutils programs and the process tools, among them the literal ``{`` in an
  ``awk`` regular expression, ``grep -F`` on a line that contains a NUL byte,
  ``expr`` with ``A : RE | B : RE``, ``install -m`` under a umask, the
  ``date -d`` forms of the kernel build, ``ls -R`` titles, ``pstree``,
  ``fuser`` and ``hostid``;
* ``zgrep``, ``bzgrep`` and ``xzgrep`` with the Phase 3 ``grep`` (one match
  counted in a three-line file; ``zgrep -n`` and ``zgrep -F -i``; ``zgrep -q``
  without a match exits 1);
* the license notices (`Notices in the image`_);
* ``kill`` is the util-linux program.

The ``man -w`` loop of ``check-image.sh`` prints ``ok: man sysctl ->
/usr/share/man/man2/sysctl.2`` in the final images: ``man -w`` lists the
section 2 path first (D27), while ``man sysctl`` renders the curio page.

Images
======

.. list-table::
   :header-rows: 1
   :widths: 38 20 22 20

   * - Tag
     - Image ID
     - Image size
     - Root filesystem (``du -sx /``)
   * - ``localhost/curve/base:phase2``
     - ``1eae6aff36aa``
     - 7,728,266,648 bytes
     - not measured
   * - ``localhost/curve/base:phase3-shadow``
     - ``d4890e59e81a``
     - 7,731,112,034 bytes (+2,845,386 over ``phase2``)
     - not measured
   * - ``localhost/curve/base:phase3``
     - ``17a91d30e982``
     - 7,732,864,777 bytes (+4,598,129 over ``phase2``)
     - not measured

Full image IDs: ``d4890e59e81a2a948ec0223d69e4433bce81a58f18801bb84cb2dc76138277d9``
(shadow) and ``17a91d30e982866e3056b0ad8e9903414cc5d9dbf1575de48fd2a78310dc212d``
(removal). The images of the first version of this audit were ``3b411d873d95``
(shadow, 7,730,712,674 bytes) and ``90a12ca4a575`` (removal, 7,732,427,529
bytes); the final images are 399,360 and 437,248 bytes larger (not analysed
further).

The image sizes are cumulative layer sizes; the removal stage deletes files in
a new layer, so the removed files still count (as in Phase 1 and Phase 2).

The images were built three times from the pinned commits. The first build
(``build-images.sh``) produced shadow ``2a693e84987e`` and removal
``96edd4a185c9``. ``run-all.sh`` runs ``build-images.sh`` again, which
re-committed the cached layers: shadow ``67b70f085dc2`` (7,731,110,497 bytes)
and removal ``6933966699fe`` (7,732,863,240 bytes), the images that the three
passes and their image checks used. The third build, after ``/etc/man.conf``
was added, came from a fresh context of the same commits and produced the
final images. The last layers differ between builds with the same inputs
(for the shadow image the ``makewhatis`` layer, with digests ``c1fb236d...``
and ``a3184bae...``); which files differ was not investigated. The first and
the second build and the images of the first version of this audit were
removed after their history had been checked (each layer came from
``Containerfile.phase3``); the untagged parent layers of the final images and
every image of the earlier phases were kept.

Changes since the earlier images
--------------------------------

#. **Image checks**: 95 ok instead of 73 (new checks for the notices, the man
   pages, ``zgrep``, ``bzgrep``, ``xzgrep`` and ``man sysctl``); 0 failed in
   both images.
#. **Perl ``Tests=``**: 1,338,856 in all three passes; the first
   verification had 1,338,848 (baseline), 1,338,773 (shadow) and 1,338,750
   (removal). ``Files=2915`` and the five failing files are unchanged.
#. **Tripwires, shadow pass**: 26,066 calls instead of 15,699 (removal: 0 in
   both). ``grep`` rose from 2 to 10,367; ``uname`` from 4,038 to 4,040; the
   other tools are equal. The per-package counts are in the table under
   `Proof that the Phase 3 tools ran`_.
#. **Versions**: ``ls (curio) 0.8.15`` (uniform ``NAME (curio) 0.8.15``) and
   ``grep (credere) 15.1.2-curve`` replace ``curio 0.8.15`` and ``grep (BSD
   grep, GNU compatible) 2.6.0-FreeBSD`` in ``--version``.
#. **Manual pages and notices**: 108 curio pages, the notices in
   ``/usr/share/licenses`` and ``/etc/man.conf`` are new; ``man sysctl``
   renders ``SYSCTL(8)``, where the first images rendered sysctl(2).
#. **Digests, kernel, test suites, exit codes**: no difference. The nine known
   unstable files are the same nine; the kernel hashes (``f407ca14...`` and
   ``ff3add10...``) are those of the first version of this audit. Python
   ``test_subprocess`` fails as before; every other suite equals the
   baseline. 57 of 57 package builds exited 0, as before.

The 19-package passes ran on the images before ``/etc/man.conf``
(``67b70f085dc2`` and ``6933966699fe``) and were not repeated on the final
images. The build
scripts of the two builds differ in that file and in the new check, which is
not part of the image. The file is read only by ``man`` and ``mandoc``, and
the package builds and test suites of the verification do not run ``man``.
The file systems of the two builds were not compared (the earlier images were
removed first), so the statement that the only difference is
``/etc/man.conf`` rests on the difference of the scripts and on the identical
inputs, not on a file-by-file comparison. The passes ran with the scripts as
committed at ``5f4d610``; the final images were built with the scripts of ``037611c``,
which differ from ``5f4d610`` in ``build-tools.sh`` (the ``man.conf`` file)
and ``check-image.sh`` (the ``man sysctl`` check).

The tarballs of the stress packages (libarchive, curl, musl) and of byacc had
to be downloaded again for this verification. They were checked against the
SHA-256 values of ``audit/phase1-verification.rst`` and of ``make-context.sh``,
and all four matched.

Spot checks of the final images
===============================

Run in a container of the final ``phase3`` and ``phase3-shadow`` (the same
results in both unless a line says otherwise).

* ``man ls`` renders the curio page ``LS(1)``; ``man grep`` renders
  ``GREP(1)`` (``egrep.1``, the page of ``grep``, ``egrep``, ``fgrep`` and
  ``rgrep``); ``man printf`` renders ``PRINTF(1)``, the curio page, not
  ``printf(3)``. All exit 0.
* ``man sysctl`` renders ``SYSCTL(8)`` from curio; ``man 8 sysctl`` renders
  ``SYSCTL(8)`` and ``man 2 sysctl`` renders ``sysctl(2)`` of the Linux
  man-pages 6.15 (``/usr/share/man/man2/sysctl.2``). In the build before
  ``/etc/man.conf``, ``man sysctl`` rendered sysctl(2): mandoc's ``man``
  searches the manpath in order, and section 2 of ``/usr/share/man`` came
  first.
* ``man -w sysctl`` prints ``/usr/share/man/man2/sysctl.2`` and then
  ``/opt/curve/share/man/man8/sysctl.8``; ``man -w printf`` prints the curio
  page first, then ``printf(3)`` (and in the shadow image the GNU
  ``printf.1`` as well). The order of the paths of ``-w`` is not the order
  of ``man NAME`` (D27).
* ``/etc/man.conf`` holds ``manpath /opt/curve/share/man`` and then ``manpath
  /usr/share/man``.
* ``/usr/share/licenses/curio/`` holds ``COPYING`` and ``LICENSE``;
  ``/usr/share/licenses/credere/`` holds ``LICENSE``, ``COPYRIGHT``,
  ``COPYING``, ``awk.LICENSE`` and the three notice files (1,933, 1,910 and
  1,304 bytes for ``diff3.notice``, ``diffreg.notice`` and ``patch.notice``).
* ``grep --version``: ``grep (credere) 15.1.2-curve``. ``ls --version``:
  ``ls (curio) 0.8.15``. ``uname -o``: ``Linux``.
* ``printf 'caf\303\251\n' | wc -m``, with ``wc`` resolved to
  ``/opt/curve/bin/wc``:

  .. list-table::
     :header-rows: 1

     * - Locale
       - Result
     * - ``LC_ALL=C``
       - 6
     * - ``LC_ALL=C.UTF-8``
       - 5
     * - ``LC_ALL=POSIX``
       - 6
     * - ``LC_ALL``, ``LANG`` and ``LC_CTYPE`` unset
       - 6

Problems found
==============
Each problem lists the tool, the reproducer or the evidence, the expected
result and the actual result. The research that preceded this phase found P1
to P6; P7 to P15 were found while building and testing the integration; P16 was
found while writing the first version of this document. That version also
listed 23 differences that were not fixed (D1 to D23). Their final state is
below: the ones that are fixed are in `Fixed`_, and the ones that remain,
wholly or in part, in `Not fixed (differences that remain)`_. D24 to D29 were
found in the final verification.

Fixed
-----

P1. curio ``awk`` rejects a literal ``{`` in a regular expression
    Not used: ``awk`` comes from credere (ADR 0028). Reproducer: the kernel
    script that matches ``^struct orc_entry {$``. Expected (GNU, FreeBSD
    ``awk``): the pattern matches and the ORC table is generated. Actual (Toybox
    ``awk``): "Unmatched \\{", the build continues without the table, every step
    exits 0 and the ``bzImage`` differs from the GNU build. Bisection with one
    FreeBSD program at a time (``sort``, ``find`` with ``xargs``, ``grep`` or
    ``sed`` alone: the image still differs; ``awk`` alone: identical) showed the
    cause. With credere ``awk`` the image equals the baseline's, and
    ``check-image.sh`` has a check for the literal ``{``.

P2. curio ``expr`` returns garbage for ``A : RE | B : RE``
    Fixed by ``90b73a92``. ``re()`` freed the previous capture while the left
    operand still pointed to it (use after free). The research showed it in the
    autoconf test suite (tests 90 and 253). The commit adds the autoconf case
    as a test; ``check-image.sh`` checks it.

P3. curio ``cat -e``, ``-t`` and ``-A`` do not imply ``-v``
    Fixed by ``a0d81f62`` (the options ``-E -T -n -b -s`` and the long names
    were added at the same time). Found with the bash test suite (``run-exp-tests``).

P4. curio ``ls -R`` prints ``lib:`` for the argument ``lib/``
    Fixed by ``a0d81f62``: the title is the argument as typed (GNU prints
    ``lib/:``, and ``d//sub/:`` for ``d//sub/``).

P5. curio ``ps`` rejects the ``h`` letter
    Fixed by ``a0d81f62``, with the other BSD letters, ``-o`` lists in the
    procps form and the procps column titles. Found by the Perl test
    ``op/magic.t`` (``ps h -o args -p PID``).

P6. ``/usr/bin/env`` and other absolute paths must exist
    The first research run without ``/usr/bin/env`` failed in curl and in
    ``autoreconf``. Every program of the seven packages that Curve provides
    gets a link in ``/usr/bin`` or ``/usr/sbin`` (117 links; ADR 0028).

P7. credere ``grep -F`` misses a match in a line that contains a NUL byte
    Fixed by ``e8320ea``. Reproducer: ``printf 'abc\0libproc2.so\n' | grep -F
    libproc2``. Expected (GNU): the line is printed. Actual: no match (the
    regular-expression path matched). Cause: the literal matcher uses string
    functions that stop at a NUL. Found during the integration, with the
    ``check-image.sh`` cases. The same commit fixes the ``-w`` boundary at a NUL
    byte and makes a NUL byte end a line in a binary file, as in GNU
    (``-c`` and ``-v`` counts). After the fix a set of probe commands gave no
    difference from GNU in standard output and exit status; ``check-image.sh``
    has the ``grep -F`` check.

P8. credere ``pathchk`` accepts an empty name and rejects ``-p`` components that start with ``-``
    Fixed by ``9c07269``: an empty name is an error with or without ``-p`` and
    ``-P``, and ``-p`` accepts a component that starts with ``-`` (only ``-P``
    rejects it). ``check-image.sh`` has the empty-name check.

P9. curio links ``libcrypt`` (LGPL)
    Fixed by ``1e041afa``: the six applets that call ``crypt()`` are off by
    default (see `Libraries and the options that remove them`_).

P10. credere ``find`` links ``libacl`` and ``libattr`` (LGPL)
    Fixed by ``c0b7ce4``; ``find`` needs ``libc`` only.

P11. credere ``sort -R`` is missing without OpenSSL
    The meson branch for a build without ``libcrypto`` gave no ``-R`` or
    ``--random-sort`` (``sort -R`` printed the usage message). Fixed by
    ``f2a3b2b``: ``-R``, ``--random-sort``, ``--sort=random``, ``-Ru`` and ``-R
    -k1,1`` work, equal lines stay together, the output is a permutation (checked
    on 100,000 lines), and ``--random-source`` repeats the same order. The order
    differs from GNU's for the same source (D12). ``sort`` goes from 63 to 65 of
    68 cases (unpatched subset to patched).

P12. credere ``xargs/strnsubst.c`` has a notice that is not on the list
    Fixed by ``0cea2ee`` (new 0BSD file; ADR 0028). 41 ``xargs`` edge cases gave
    the same result with the old and the new file except for the intended
    changes, and 20 of 20 GNU-comparable cases agree with GNU; the new file has a
    unit test.

P13. credere ``stdbuf`` fails when the command has options
    ``getopt`` permuted the command's arguments (``stdbuf -oL sh -c x``
    failed). Fixed by ``42dcc30``, which also adds ``--input``, ``--output``
    and ``--error``, mode checks and the exit statuses 125, 126 and 127.
    ``stdbuf`` goes from 5 to 12 of 12 cases.

P14. credere ``find``, ``grep`` and ``xargs`` differ from GNU in options and exit statuses
    Fixed by ``e25b114``, ``8477cbc`` and ``f27b73b``. ``find``: ``-xtype``,
    ``-daystart``, ``-regextype``, ``-fprintf``, ``-type f,l``, no starting
    point means ``.``, ``-execdir`` gives ``./NAME``, ``-readable``,
    ``-writable`` and ``-executable`` matched nothing below the top level,
    ``-mtime``, ``-atime`` and ``-ctime`` rounded days up instead of counting
    whole days, ``-size`` with a unit compared bytes, ``-printf`` field widths,
    flags and the ``%P %H %F %T@ %T+`` directives, ``-ls`` columns. ``grep``:
    ``--group-separator``, ``--no-group-separator``, ``-T``, ``-Z``, ``-A0``
    and ``-C0`` separators, the binary-file message on standard error, the
    ``-L`` status, ``-r`` without an operand, ``-R`` following links.
    ``xargs``: the exit statuses 123 to 127, one run on empty input unless
    ``-r``, ``-d``, ``-e``, ``-i``, ``-l``, ``--open-tty`` and long options.
    The counts are in `Compatibility with the GNU tools`_. ``find -mtime``,
    ``-size`` and the ``xargs`` empty-input behaviour now follow GNU and differ
    from FreeBSD's documented behaviour (``-r`` restores the old ``xargs``
    behaviour), and ``-daystart`` applies to every time test of the command,
    not only the ones after it.

P15. curio lacked the ``hostid`` applet, and ``dir`` and ``vdir``
    ``hostid`` was an example, not an applet, so the strict build stopped at
    ``c8f006f5``. Fixed by ``70637219`` (applet, on by default, prints 32
    bits). ``dir`` and ``vdir`` were added by ``48746e54``. The build
    uses ``CURVE_ALLOW_MISSING_APPLETS=1`` only for dry runs.

P16. ``compare-passes.sh`` reported Perl as different in every run
    Fixed in this phase. The script compared the whole ``Files=…, Tests=…``
    summary line, and ``Tests=`` varies between runs (`Perl`_). The script now
    compares ``Files=`` and the list of failing files, and shows ``Tests=``
    only for information. Run again on the existing pass outputs (no package
    was rebuilt), the script reports ``same`` for Perl in the shadow and the
    removal pass and the summary stays ``OK``; with one failing file removed
    from the output of one pass it still reports ``DIFFERS``.

The differences that the first version of this audit listed as not fixed
(D1 to D23) and the ones found later (D24 to D29) follow, first the fixed
ones.

D1. curio ``top`` kept curio's row format
    Fixed by ``18cc9192``. The rows have the procps columns (``PID USER PR NI
    VIRT RES %CPU %MEM TIME+ S COMMAND``; the GNU ``top`` of the images shows
    these columns and no ``SHR``), a process tree by default, the command line
    in COMMAND (``-c`` shows the name), a width from ``-w``, ``$COLUMNS`` or
    80, and memory as ``226.9m`` or ``3.0g``. ``-o [+-]FIELD`` is a sort field
    (highest first, no tree), ``-O`` lists the field names, ``-h`` prints the
    usage, and ``-S``, ``-i`` and the long option names work. ``-o``, ``-O``
    and ``-w`` changed meaning compared with earlier curio. The comparison
    suite: 16 of 28 cases before, 27 of 28 now. The case that is left,
    ``b-o-sort-pid``, compares the highest PID of two separate runs and cannot
    pass by construction. Under ``LC_ALL=C.UTF-8`` the suite gives 26 of 28;
    the second case was not analysed.

D2. curio ``ls -l`` kept an ISO date as the default style
    Fixed by ``c42c5d26``. The default time style of ``-l`` is GNU's (``Nov 24
    23:58``, and ``Jan  1  2020`` for a date more than six months away).
    ``-C`` and ``-x`` with ``-w`` fit the columns as GNU does: every column but
    the last takes its width plus 2 and the last takes its width plus 1 (at
    least 4 when another column is wider than one character, and 1 when it is
    at most 3 wide and the other columns are one character). The widths were
    found by comparing the points at which GNU changes the number of columns.
    Against GNU there were 0 differences in
    6,100 ``-w`` comparisons (1,300 comparisons of five sets of names that fix
    the widths, and 4,800 random ones). The suite gives 46 of 47 cases (45
    before); the ``ls -t`` cases compare files that the fixture makes within
    one kernel tick, so their result varies between runs, and the case that
    fails was not identified.

D8 and D9. curio ``pgrep -t`` and ``pkill`` options
    Fixed by ``18cc9192``. ``pgrep -t`` with an unknown terminal is silent, as
    GNU's. ``pkill`` takes ``-SIGNAL`` (a number, or a name in capitals)
    anywhere in the arguments, ``--signal``, ``-e``, ``-c``, ``-q``, ``-H``,
    ``-O``, ``-A``, ``--env`` and ``-V``; ``pgrep`` accepts ``-A``, ``-O``,
    ``-H``, ``-w``, ``-V`` and ``--env``. ``pkill -V`` as the verbose option and
    ``-R`` are gone (``-l SIG`` stays). The suite: ``pgrep`` 33 to 35 of 39,
    ``pkill`` 13 to 17 of 22; these cases count processes, and a single run is
    noisy. ``pidwait`` and ``pstree.x11`` do not exist (dropped programs).

D11. credere ``xargs -I`` kept the FreeBSD limit of 255 bytes
    Fixed by ``3c9428f``. Without ``-S`` the limit of a replaced argument is
    the size of the command line, as in GNU ``xargs``: 128 KiB unless ``-s``
    asks for more. An input argument that does not fit gives ``argument line
    too long``, and a replaced argument that does not fit gives ``command too
    long``. ``-S`` still sets an explicit limit.

D13. credere ``grep`` with an empty pattern, and the error for a directory
    Fixed by ``89dce82``. With ``-w`` the empty pattern matches where no word
    character is on either side. With ``-v`` and only empty patterns, ``grep``
    ends with status 1 before it reads a file (so ``-c`` prints no count), as
    GNU's does. A directory operand gives ``grep: d: Is a directory`` with
    status 2 (silent with ``-s``). The messages for a bad ``-d``, ``-D``,
    ``-A``, ``-C`` or ``-m`` argument and the usage message are GNU's, and
    ``--help`` prints to standard output.

D14. credere ``find`` lacked operators and messages
    Fixed by ``86b9ba5``: the ``,`` operator, ``-fls``, ``-files0-from``,
    ``--help``, ``-help`` and ``--version`` as options, GNU's messages (with
    curly quotes in a UTF-8 locale), and a dot of ``-regex`` that does not
    match a newline in the default syntax.

D15. credere ``xargs`` lacked options
    Fixed by ``df6ca7f``: ``--show-limits``, ``--process-slot-var``, ``-p``
    and ``-o`` without a terminal, ``-L`` with a trailing blank, ``-I`` with
    blanks inside the line, GNU's messages and ``--help``.

D16. credere ``join`` lacked options
    Fixed by ``280f68d``: ``-i``, ``-j N``, ``-o auto``, ``-z``,
    ``--check-order``, ``--nocheck-order`` and ``--header``, with GNU's
    messages and its way of reporting an unsorted file.

    For D11 and D13 to D16 the repository holds comparison cases
    (``f9bf5dc``); the counts of the pinned build were not measured (see
    `Compatibility with the GNU tools`_).

D17. The ``--version`` output named the BSD program, and curio printed ``curio 0.8.15``
    Fixed by ``89eab8ee``, ``18cc9192`` and ``6120d1c0`` (curio) and
    ``e390d11`` (credere). Every curio applet prints ``NAME (curio) 0.8.15`` for
    ``--version`` (and ``-V`` where it has it), to standard output, through
    one function; ``curio --version`` prints ``curio 0.8.15``. ``sed`` and the
    other programs that ``configure`` scripts ask keep the suffix ``(is not
    GNU NAME 9.0)``. The exceptions are ``[`` and ``test`` (``test --version``
    is a string test in POSIX) and ``nologin`` (no options). ``fuser -V`` and
    ``killall -V`` write to standard output now (they wrote to standard
    error). Every credere program that the subset builds prints ``NAME
    (credere) 15.1.2-curve``.

    The autoconf effect: the ``configure`` scripts of autoconf (``AC_PROG_GREP``
    and the others) take a ``grep`` whose ``--version`` names GNU, and test any
    other. The earlier line of ``grep`` (``BSD grep, GNU compatible``) was
    taken, and the new line is tested and passes. In the shadow image, which
    still has ``/usr/bin/grep``, a minimal ``configure`` takes the GNU
    ``grep`` over credere's, which is first in ``PATH``, and so the scripts
    that ``configure`` generates call the GNU ``grep`` by absolute path
    (`Why the shadow pass calls GNU grep`_). The removal pass is not affected.
    The other readers of the line that Phase 3 meets are the ``--version``
    probes of the ``configure`` scripts (``grep --version`` 1,551 times,
    ``sed --version`` 1,218, ``mkdir --version`` 1,167 and ``tar --version`` 480
    in the 19 packages and three passes of the earlier verification, all of
    which passed with the old text) and ``scripts/lfs/version-check.sh``: it
    takes the first number of the line, so ``grep``, ``find`` and ``sort`` now
    give ``15.1.2``, which satisfies the minimum, where ``sort`` gave ``2.3``
    before and did not. With curio's ``sed`` the number is ``0.8.15``, below
    the minimum of ``4.1.5``, and the script reports it as too old, before and
    after this change; its test that ``awk`` is GNU Awk fails, as it did. The
    script is a check of the host and is not changed.

D18. curio used a UTF-8 character type in every locale
    Fixed by ``e7ee5d61`` and ``9d039f9f`` (ADR 0028, amended). ``main.c`` no
    longer forces ``C.UTF-8``: ``locale_init()`` in ``lib/utf8.c`` calls
    ``setlocale(LC_CTYPE, "")`` and caches the kind of the character type from
    ``nl_langinfo(CODESET)`` and ``MB_CUR_MAX``: bytes (no locale, ``C``,
    ``POSIX``, or a locale that libc cannot load), UTF-8, or another multibyte
    locale. No applet reads ``LC_ALL``, ``LC_CTYPE`` or ``LANG`` itself. ``wc
    -m`` and ``-L``, ``cut -c`` and ``-n``, ``sed`` (``y``, ``\U \L \u \l``,
    ``.``, ``l``), ``expr`` (``length``, ``substr``, ``index``, ``match``,
    ``:``), ``fold``, ``expand``, ``paste``, ``grep``, ``file``, ``echo``,
    ``find -printf``, ``ls``, ``fmt``, ``watch`` and the width computation of
    ``ps`` and ``top`` use the helpers. Found on the way and fixed: ``expand``
    stopped at any multibyte character (a wrong ``fwrite`` return value),
    ``echo -e`` ``\x`` was encoded twice, ``echo`` printed uninitialised data
    when ``wcrtomb`` failed, and ``ls`` left out the final newline when no
    name had a width. ``printf`` and ``tr`` use bytes in every locale, as GNU's
    do. ``printf 'caf\303\251\n' | wc -m`` gives 6 in the C locale and 5 in
    ``C.UTF-8``. The results of the suite and of the probes against GNU are
    under `Compatibility with the GNU tools`_; what still differs is D29.

D20. The Perl harness ran a different number of tests in every run
    Fixed by ``0e6e4f0`` (the seed). The cause is ``lib/charnames.t`` (a
    random sample of Unicode names, unseeded) and, by one test,
    ``porting/checkcase.t`` (`Perl`_). ``PERL_TEST_CHARNAMES_SEED=12345`` in
    the ``check`` phase of ``p3-perl.sh`` makes ``Tests=`` stable: 1,338,856 in
    all three passes of this verification.

D21. The Phase 3 programs had no GNU manual pages
    Fixed by ``d95c03eb`` and ``1984847b`` (108 pages in ``man/`` of curio: 106
    in section 1, ``chroot.8`` and ``sysctl.8``), installed by
    ``scripts/install-man.sh`` into ``/opt/curve/share/man`` beside the credere
    pages (162 pages in ``man1``), and by ``/etc/man.conf``, which makes
    ``man`` search ``/opt/curve/share/man`` before ``/usr/share/man``. ``man
    ls``, ``man grep``, ``man printf`` and ``man sysctl`` render the pages of
    curio and credere. What is left is D27.

D24. No license notice was installed
    Fixed by ``5877bc7``: ``/usr/share/licenses/curio`` and ``/credere``
    (`Notices in the image`_). ``check-image.sh`` checks them.

D25. The ``z*grep`` checks of Phase 2 were not repeated with the Phase 3 ``grep``
    Fixed by ``5877bc7``: ``check-image.sh`` runs ``zgrep``, ``bzgrep`` and
    ``xzgrep`` on a three-line file (one match counted, ``-n``, ``-F -i``,
    ``-q`` with no match exits 1). They pass in both images.

D26. The comparison suite always ran its cases in the C locale
    Found while checking D18: ``compat.py`` built the environment of every
    case with ``LC_ALL=C``, whatever the environment of ``run-compat.sh``
    said (the run with the line changed to ``C`` gave identical results).
    Every count of the suite in the first version of this audit is therefore
    a count for the C locale. Fixed by ``0d614ef``: ``CASE_LC_ALL`` sets the
    locale of the cases (``C``, the default, ``C.UTF-8`` or ``UNSET``). The
    figures for the other two locales are in `Compatibility with the GNU
    tools`_.

Not fixed (differences that remain)
-----------------------------------

Differences that are fixed in part state what is left.

D3. curio ``watch``: the clear on a dumb terminal
    Fixed by ``4dd3f5c7``: the header is ``Every Ns: CMD`` on the left and
    ``host: HH:MM:SS`` on the right, cut with an ellipsis in a UTF-8 locale,
    and ``-r`` is a flag (it took an argument). ``-c``, ``-C``, ``-d``, ``-p``,
    ``-r``, ``-s`` and ``-w`` are accepted and ignored, and the help text
    says so. What remains: the case ``no-title`` needs the 1,920 blanks that
    ncurses writes to a dumb terminal when it clears the screen, which
    curio does not write (11 of 12 cases, as before).

D4. curio ``fmt`` chooses line breaks by a cost model, not GNU's
    ``fmt`` (``4dd3f5c7``) now uses a goal of 93.5 percent of the width, half
    the squared difference to the goal for the next line, a fixed cost for a
    last line of one word and rules for sentence ends (a break after a
    sentence end is favoured, one after its first word or before its last
    word is not). On 1,500 generated paragraphs the number that equal GNU's
    went from 1,311 to 1,482 for plain text and from 1,049 to 1,270 for text
    with sentences. The rest needs GNU's own cost function. The suite's
    ``fmt`` cases pass 11 of 11, as before.

D5. curio ``date -d``: ``--debug`` is partial
    Fixed by ``ffc0461e``: the weekday words (``next``,
    ``last``, ``this`` and the names) are ignored when a day of the month is
    given, as GNU does (``2020-01-01 next friday`` gives the same day); a
    weekday is found before the relative items are added, and two weekday
    words are an error. ``--debug`` prints the whole trace for ``@SECONDS``,
    and for other strings only the time zone, result and format lines. The
    suite: 81 of 84 cases (80 before); the other three were not analysed.

D6. curio ``sed``: ``--debug`` is partial, and ``--version`` is not GNU's text
    Fixed by ``ffc0461e`` and ``e7ee5d61``: ``-l N`` and ``--line-length``, the
    byte semantics of ``.`` in the C locale (D18). ``--debug`` prints the
    program listing and a trace without the lines of the regular-expression
    registers (``STDIN`` for standard input). ``sed --version`` prints ``sed
    (curio) 0.8.15 (is not GNU sed 9.0)``. The suite: 177 of 178 cases (175
    before); the case left is ``version``.

D7. curio ``ps``: ``-F``, ``-y`` and ``ps -ef ww``
    Fixed by ``18cc9192``: ``--forest`` and the BSD letter ``f`` (`` \_ ``
    lines, children of PID 1 start the trees), ``-H`` with two spaces per
    level, the ``-l`` header and fields (``ADDR``, ``PRI`` as priority plus
    60, ``WCHAN`` cut to six characters, ``-`` for none), ``-lf`` and the
    ``-f`` layout (``UID`` 8 wide, ``C`` 2, ``STIME`` as ``HH:MM`` or
    ``MonDD``). Open: ``-F``, ``-y`` and ``ps -ef ww`` are not implemented.
    The suite: 65 of 72 cases (63 before).

D10. curio resets ``SIGPIPE`` to the default when it starts, so the Python test
    ``test_subprocess`` (``test_restore_signals``) fails in the shadow and the
    removal pass. Accepted as a known difference in ADR 0028; the same
    behaviour is upstream Toybox's.

D12. credere ``sort -R --random-source=FILE`` gives another order than GNU
    for the same file: ``seq 1 20 | sort -R --random-source=/dev/zero | head
    -3`` gives ``11 5 2`` with GNU and ``5 14 12`` with credere. No build
    depends on the order (ADR 0028).

D19. curio ``md5sum -b`` and the other checksum programs use ``-b`` as GNU's
    binary marker. The brief ``-b`` of earlier curio is gone, so a script that
    used it changes meaning. ``md5sum -c`` still accepts a single space between
    the hash and the name.

D22. ``libstdbuf.so`` is in ``/opt/curve/lib``; GNU installs it in
    ``/usr/libexec/coreutils``. ``stdbuf`` is built with the absolute path of
    the library.

D23. ``mkdir`` probes in ``configure`` scripts no longer find a GNU ``mkdir``
    and fall back to ``install-sh -d``; ``gawk`` is not found by name.

D27. ``man -w NAME`` lists the paths in another order than ``man NAME``
    ``man -w sysctl`` prints ``/usr/share/man/man2/sysctl.2`` and then the
    curio page, and ``man -w printf`` prints the curio page, then ``printf(3)``
    (and in the shadow image the GNU ``printf.1``), while ``man sysctl`` and
    ``man printf`` render the curio pages. A script that uses ``man -w`` to
    find the page of ``man NAME`` gets the first line, which can be the wrong
    one. The cause was not analysed (not measured).

D28. ``uname -o`` and the last word of ``uname -a`` print ``Linux``
    GNU prints ``GNU/Linux``. This is a decision, not an omission
    (``edd87c7b``).

D29. curio and the GNU programs still differ in some byte and locale cases
    Of the 152 probe command lines, 21 differ from GNU in the C locale, with
    no locale and in ``C.UTF-8``, and 30 in ``en_US.ISO-8859-1`` (D18). The
    individual lines were not all analysed. Known cases:

    * ``sed 's/.*/\U&/'`` on bytes above 127: GNU writes 0xff for each byte
      (``toupper`` of a negative ``char``); curio leaves the bytes.
    * ``printf 'é'`` (the ``\u`` form): GNU prints it in the C locale; curio
      has no ``\u`` in ``printf`` and prints the text as written.
    * ``rev`` on such bytes: util-linux fails with ``fgetwc() failed`` in the
      C locale; curio reverses the bytes.
    * Error messages that contain non-ASCII names: GNU quotes them in the C
      locale (``'caf\303\251'``, and ``'caf'$'\303\251'`` for ``ls``, ``rm``,
      ``cat`` and ``cp``); curio prints the bytes.
    * ``fmt`` and ``paste -d``: GNU counts bytes also in a UTF-8 locale;
      curio counts columns (``fmt``) and characters (``paste``), as before.
    * ``cut -n -b``, ``wc`` with a no-break space (not a space for libc, a word
      separator for GNU ``wc``), ``wc`` with a directory (the order of the
      error and the line) and ``sed --version`` still differ in the suite.
    * ``expand`` for the C1 control bytes in ``en_US.ISO-8859-1``, and ``ls``
      sorting and ``od -c`` in that locale.

The baseline test suites fail ``test_posix`` (Python) and five Perl test files
in any case; these are not Phase 3 differences.

Decisions needed
================

* **Retest under musl (Phase 6).** ``LD_PRELOAD`` of ``libstdbuf.so`` and
  the ``sort`` order under a locale (musl has no locale collation) must be
  tested again. The six ``crypt()`` applets of curio (``su``, ``passwd``,
  ``login``, ``sulogin``, ``mkpasswd`` and ``chsh``) can be enabled when the C
  library provides ``crypt``. Phase 2 already carries the ``bsdtar`` locale
  check to Phase 6 (``LC_ALL=C.UTF-8`` is set in the build environments while
  the C library is glibc).
* **``gawk`` in ``extra``.** The recipe belongs to the Phase 4 repository work
  (ADR 0019, ADR 0020). No ``gawk`` name is provided in ``core``.
* **License notices in packages (ADR 0026, ADR 0014).** The notices are in
  the image (`Notices in the image`_). ``repoc`` must ship the upstream
  notices of ``diff``, ``diff3`` and ``patch`` (Caldera, Larry Wall) and the
  Lucent notice of ``awk`` with the packages (Phase 4).
* **Differences that remain.** D3 (the clear of ``watch`` on a dumb terminal),
  D4 (``fmt``), D5 and D6 (``--debug``), D7 (``ps -F``, ``-y``, ``-ef ww``)
  and D27 (the order of ``man -w``) are implemented when a package build,
  a test suite or a user needs them, as for Phase 2. D12 (``sort -R`` order)
  is accepted by ADR 0028 and D28 (``uname -o``) is a decision. Programs that
  were dropped (``numfmt``, ``b2sum``, ``pr`` and the rest of the list) can
  be added to curio when wanted; ``numfmt`` and ``b2sum`` are the two the research thought
  most likely to be missed, at about 200 lines each. FreeBSD ``pr`` is not
  usable (BSD-4-Clause); a clean-room ``pr`` would be about 400 lines.
* **Comparison counts for credere.** The suite holds cases for the changes of
  D11 and D13 to D16. A run against ``87bf3ca`` gives the counts that this
  audit does not have (`Compatibility with the GNU tools`_).
* **Upstream merges.** ``import-src.sh`` in credere would overwrite Curve's
  changes. A release of chimerautils or Toybox is merged by hand (ADR 0028).

Rebuild with the open-item fixes
================================

The images were rebuilt after the fixes of the remaining items (curio
``26437f89``) and the local mandoc patch, on the rebuilt Phase 1 and Phase 2
images. The earlier images are kept as ``phase3-prev`` (``17a91d30e982``) and
``phase3-shadow-prev`` (``d4890e59e81a``).

* The new images are ``phase3`` ``76dadf4636b0`` and ``phase3-shadow``
  ``c5fee7175b89``. ``check-image.sh`` passes in both (97 ok, 0 FAIL, with
  two new checks of ``man -w``) and ``check-removal.sh`` passes in the
  removal image.
* Against the earlier images only curio, 14 curio manual pages and
  ``mandoc.db``, mandoc, ``/var/lib/curve-build/phase3-revs``, the
  ``ldconfig`` cache and the runtime ``/etc/hosts`` and ``/etc/hostname``
  differ; credere is identical.
* ``run-all.sh`` was repeated in full: a fresh baseline on the new
  ``phase2``, the shadow and the removal pass, 19 packages each, every phase
  except the test phases exiting 0. The digests equal the baseline's except
  the nine known unstable files, and ``bzImage`` and ``vmlinux`` equal the
  baseline's. The test suites give the baseline result except Python
  ``test_subprocess`` (D10); Perl reports ``Files=2915``, ``Tests=1338856``
  with the same five failing files. The shadow pass called GNU programs
  26,066 times, the removal pass none.
* In the removal pass the ``m4`` test suite stopped at the time limit (exit
  status 124): a loop in ``test-option-parser.sh`` wrote a file onto itself
  until it reached 22 GB, and the log shows ``mv: cannot stat
  'conftest.tmp'``. Five further runs of the ``m4`` package in the removal
  image passed (366 tests, 319 PASS, 47 SKIP, 0 FAIL), and the baseline and
  shadow pass passed it at the first run. The cause was not established;
  ``compare-passes.sh`` did not report the time-out, and now reports a check
  phase that ends with another status than in the baseline.
* Spot checks: ``man -w sysctl`` prints only curio's ``sysctl.8``; ``ps -F``,
  ``sed --debug`` (with ``MATCHED REGEX REGISTERS``), ``date --debug``,
  ``watch`` (header and elapsed-time line) and the quoting of a non-ASCII
  name by ``rm`` behave as specified.

The images were built once more after two further curio fixes (curio
``b3eb575f``): ``cat`` refuses an input that is the output file, which ended
a runaway file growth in the parallel ``m4`` tests, and ``id`` reports the
effective ids. The new images are ``phase3`` ``d12a81bd8565`` and
``phase3-shadow`` ``6c3d7f6225c8`` (the previous ones are kept as
``phase3-prev2`` and ``phase3-shadow-prev2``). ``check-image.sh`` passes in
both (97 ok, 0 FAIL) and ``check-removal.sh`` passes. The 19 package passes
were run again on these images as the baseline of Phase 4 (see
``docs/roadmap.rst``): every package builds, the
digests and the kernel equal the earlier results, and ``m4`` passes its
parallel tests without a workaround.

Reproducing the result
======================

From the repository root, with ``localhost/curve/base:phase2``, the volume
``curve-sources``, and the sibling repositories ``curio`` and ``credere`` at the
commits of ``scripts/phase3/curio.rev`` (``8d47c6a6``) and
``credere.rev`` (``87bf3ca0``) present:

.. code-block:: sh

   scripts/phase3/run-all.sh WORKDIR DLDIR STRESS_SRC

runs all of the following in order and writes ``WORKDIR/compare.txt``
(``CURVE_TAG_SUFFIX`` adds a suffix to the image tags, for dry runs). The
steps by hand are:

.. code-block:: sh

   scripts/phase3/make-context.sh CTX DLDIR
   scripts/phase3/build-images.sh CTX DLDIR shadow
   scripts/phase3/build-images.sh CTX DLDIR removal
   scripts/phase3/run-pass.sh baseline localhost/curve/base:phase2 OUT STRESS_SRC
   scripts/phase3/run-pass.sh removal localhost/curve/base:phase3 OUT STRESS_SRC
   scripts/phase3/run-pass.sh shadow localhost/curve/base:phase3-shadow OUT STRESS_SRC
   scripts/phase3/compare-passes.sh OUT

``DLDIR`` holds ``byacc-20260126.tgz``, and ``STRESS_SRC`` the verified
``libarchive-3.8.11.tar.xz``, ``curl-8.23.0.tar.xz`` and ``musl-1.2.6.tar.gz``.
``BASELINE=DIR`` names the directory of an earlier baseline pass for
``run-all.sh`` and ``compare-passes.sh``. ``scripts/phase3/gen-manifests.sh``
regenerates the removal manifests. ``scripts/phase3/run-credere.sh`` and
``check-credere.sh`` build and check the credere programs alone;
``check-image.sh`` and ``check-removal.sh`` run inside the images
(``run-pass.sh`` starts them). A full run takes about two hours.

Run at ``037611c`` or later, ``run-all.sh`` builds the images with
``/etc/man.conf`` and runs the passes on them; the passes of this audit ran
on the images before that file (`Changes since the earlier images`_). The
image IDs are not reproducible: two builds from the same commits give images
with different last layers. The Perl check phase sets
``PERL_TEST_CHARNAMES_SEED`` itself (``p3-perl.sh``), so ``Tests=`` needs no
allowance in ``compare-passes.sh``, which still compares ``Files=`` and the
failing files.

The comparison suite runs apart from the passes, against a curio binary:

.. code-block:: sh

   CASE_LC_ALL=C.UTF-8 scripts/phase3/compat/run-compat.sh CURIO_BINARY OUTDIR

``CASE_LC_ALL`` is ``C`` (the default), ``C.UTF-8`` or ``UNSET``. The
repository's ``run-compat.sh`` puts curio alone on the candidate path and has
no fallback for the tools that are not under test (see `Comparison tests`_);
the counts of this audit that say "with the GNU programs as helpers" were
taken with those tools available from the GNU image, which the script does not
do by itself.
