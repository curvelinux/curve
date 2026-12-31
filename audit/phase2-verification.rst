.. SPDX-License-Identifier: 0BSD

==============================
Phase 2 verification
==============================

:Result: ``localhost/curve/base:phase2`` (image ID ``01115189e997``)
:Rollback image: ``localhost/curve/base:phase2-shadow`` (image ID
   ``8f5fd7501e47``)
:Parent: ``localhost/curve/base:phase1`` (image ID ``bb1675d767d4``)
:Build files: ``containers/Containerfile.phase2``, ``scripts/phase2/``
:Decisions: ADR 0026, ADR 0027

Summary
=======

* The replacements for GNU ``tar``, ``gzip``, ``diffutils`` and ``patch``
  build from source, install into ``/opt/curve/bin`` and sit first in
  ``$PATH``: ``bsdtar`` (libarchive 3.8.11) with ``bsdcpio``, ``bsdcat`` and
  ``bsdunzip``; FreeBSD ``gzip`` with its ``z*`` scripts; FreeBSD ``diff``,
  ``diff3``, ``sdiff``, ``cmp`` and ``patch``. The FreeBSD tools come from
  the chimerautils tag ``v15.1.2`` plus a series of eight Curve patches.
* The six Phase 1 stress packages and eight Phase 2 recipes build in the
  baseline image (``phase1``, GNU tools), the shadow image and the removal
  image. Every test suite that was run gives the same result in all three,
  with the exceptions listed under `Results per package and pass`_ (all
  have a cause that is the same in the baseline, or is a documented
  difference of the tools).
* The 88 source tarballs of the LFS set extract to trees with identical
  entries, metadata and content as with GNU ``tar``. The seven LFS patches
  give patched trees with the same digests as GNU ``patch``.
* The tool call logs show that the Phase 2 tools ran in every package and
  that no GNU program that Phase 2 replaces was called: the GNU programs
  were wrapped by tripwires in the shadow pass, and the tripwires recorded
  no call in any package. A control run shows that a tripwire records a call
  by absolute path.
* The removal image has no GNU ``tar``, ``gzip``, ``diffutils`` or ``patch``
  and none of the GPL scripts of ``xz`` and ``bzip2``. Every executable in
  it resolves its libraries. Nothing links ``libacl`` or ``libattr``.
* The comparison tests pass in 152 of 197 (``tar``), 95 of 98 (``gzip``),
  118 of 125 (``diff``), 22 of 26 (``cmp``), 14 of 14 (``diff3``), 13 of 14
  (``sdiff``) and 100 of 112 (``patch``) cases; GNU passes 180, 97, 124, 26,
  14, 14 and 111. The failures are listed under `Compatibility with the GNU
  tools`_.
* The problems found on the way (`Problems found`_) are fixed in the patch
  series or recorded as differences.

Sources and versions
====================

.. list-table::
   :header-rows: 1
   :widths: 14 14 32 40

   * - Component
     - Version
     - Source
     - Checksum
   * - libarchive
     - 3.8.11
     - release tarball ``libarchive-3.8.11.tar.xz``
     - SHA-256
       ``a3dc0872b1b39da34dc18ef1b944f0f11ffd37425d70ae04be679279f1cf43d2``.
       It equals the value in ``audit/phase1-verification.rst``. The detached
       signature of the release was checked when the archive was downloaded
       for the research (key ``659C 84C0 E23E A1FA 97E0 B58C C040 B508 D63D
       2B36``); ``make-context.sh`` and ``build-tools.sh`` check the SHA-256.
   * - chimerautils
     - 15.1.2
     - GitHub archive of the tag ``v15.1.2`` (FreeBSD 15.1 userland),
       ``chimerautils-v15.1.2.tar.gz``
     - SHA-256
       ``b03e279e0e291968852094ec2946329ac450c863eda909bed0b8a2e1baf884fe``.
       GitHub generates the archive; the project publishes no release
       tarball and no signature, so the checksum pins what was downloaded
       and cannot prove its origin.
   * - Curve patch series
     - 8 patches
     - ``scripts/phase2/patches/`` (0BSD)
     - applied in order by ``build-tools.sh``; see `Patch series`_
   * - xz
     - 5.8.1 (LFS)
     - ``xz-5.8.1.tar.xz`` in volume ``curve-sources``
     - md5 against the LFS 12.4 ``md5sums``
   * - bzip2
     - 1.0.8 (LFS)
     - ``bzip2-1.0.8.tar.gz`` in volume ``curve-sources``
     - md5 against the LFS 12.4 ``md5sums``

The sources of the stress packages are the ones of Phase 1 (flex, xz, libffi
by LFS md5; libarchive 3.8.11, curl 8.23.0 and musl 1.2.6 by SHA-256, with the
values of ``audit/phase1-verification.rst``; every run prints them). The
Phase 2 recipes use these LFS 12.4 tarballs and patches, checked by md5 in
every run: ``flex-2.6.4``, ``bzip2-1.0.8`` with
``bzip2-1.0.8-install_docs-1.patch``, ``coreutils-9.7`` with
``coreutils-9.7-i18n-1.patch`` and ``coreutils-9.7-upstream_fix-1.patch``,
``perl-5.42.0``, ``automake-1.18.1``, and for the patch comparison
``expect5.45.4`` with ``expect-5.45.4-gcc15-1.patch``, ``glibc-2.42`` with
``glibc-2.42-fhs-1.patch``, ``kbd-2.8.0`` with
``kbd-2.8.0-backspace-1.patch`` and ``sysvinit-3.14`` with
``sysvinit-3.14-consolidated-1.patch``.

Patch series
------------

.. list-table::
   :header-rows: 1
   :widths: 40 60

   * - Patch
     - Effect
   * - ``0001-patch-no-backup-by-default``
     - ``patch`` makes backups only with ``-b``; ``-V`` and the
       ``VERSION_CONTROL`` variables choose the kind
   * - ``0002-curve-paths``
     - ``diff3``, ``sdiff``, ``zgrep`` and ``gzexe`` find their helpers in
       ``/opt/curve/bin`` or through ``PATH``
   * - ``0003-patch-remove-deleted-files``
     - ``patch`` removes files that a patch deletes, with the directories
       that become empty; ``-R`` of a deletion creates the file
   * - ``0004-patch-ignore-unsafe-names``
     - ``patch`` ignores absolute names and names with ``..`` from a patch
   * - ``0005-patch-accept-binary-option``
     - ``patch --binary`` is accepted
   * - ``0006-cmp-fix-byte-limit``
     - ``cmp -n`` stops at the limit without an "EOF" error
   * - ``0007-diff-replace-xmalloc``
     - new 0BSD ``xmalloc.[ch]`` for ``diff`` (ADR 0026)
   * - ``0008-patch-replace-backupfile``
     - new 0BSD ``backupfile.[ch]`` for ``patch`` (ADR 0026)

The patches change about 220 lines of the upstream files and add about 260
lines in the two replaced files. ``0007`` and ``0008`` were written without
reading the files they replace: the author used the callers, the
declarations in the headers, the ``patch(1)`` manual page and the observed
behaviour of GNU ``patch``: backup names with ``-b``, ``-B``, ``-V``, ``-z``,
``VERSION_CONTROL`` and ``SIMPLE_BACKUP_SUFFIX`` were compared in about 50
black-box cases (run by hand in containers; the scripts are not kept). The
results agree with GNU ``patch`` except where this document lists a
difference: ``-b -V none`` makes no backup, an empty ``-z`` suffix is
accepted, and an invalid ``-V`` value ends the program with another message.
The build deletes the original files before it applies the patches.

Licenses of the shipped sources
===============================

``scripts/phase2/license-scan.sh`` classifies each file by the license text in
its first 80 lines. It ran on the patched chimerautils tree (the programs of
Phase 2) and on libarchive 3.8.11.

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Files
     - Result
   * - ``diffutils/diff``, ``diff3``, ``cmp``, ``sdiff``
     - ``diffreg.c`` and ``diff3.c``: Caldera (``diffreg.c`` also has a
       BSD-3-Clause part). ``diff.c``, ``diffdir.c``, ``pr.c``, ``pr.h``: ISC
       and BSD-2-Clause. ``cmp``: BSD-3-Clause (``link.c`` BSD-2-Clause).
       ``sdiff``: public domain. ``xmalloc.[ch]``: 0BSD (new). ``meson.build``
       files have no notice.
   * - ``patch``
     - ``patch.c``, ``pch.c``, ``inp.c``, ``util.c``, ``common.h``,
       ``inp.h``, ``pch.h``, ``util.h``, ``patch.1``: Larry Wall (nine
       files). ``pathnames.h``: public domain. ``mkpath.c``: BSD-3-Clause.
       ``backupfile.[ch]``: 0BSD (new).
   * - ``gzip``, ``zgrep.sh``
     - BSD-2-Clause and BSD-3-Clause (``zuncompress.c``), ISC-style notices
       in the scripts.
   * - libarchive ``libarchive``, ``tar``, ``cpio``, ``cat``, ``unzip``,
       ``libarchive_fe``
     - 820 files BSD-2-Clause (233 of them SPDX-tagged), 10 BSD-3-Clause, 10
       public domain, 15 without a notice (build files, ``list.h`` of the
       tests, ``archive_write_set_format_cpio.c`` and test sources). No file
       names GPL or LGPL. The BLAKE2 files are used under Apache-2.0.
   * - Notices that are not allowed in
     - After the patches, no file in the built subset names Ylonen or the
       FSF. Before the patches, two files carry each notice. The built
       binaries contain neither text (``check-image.sh``).

Libraries that ``bsdtar`` links: zlib (Zlib), ``libbz2`` (bzip2-1.0.6),
``liblzma`` (0BSD), ``libzstd`` (BSD license of its dual license),
``liblz4`` (BSD-2-Clause library; its ``lz4`` command is GPL-2.0-or-later and
is not used), expat (MIT) and OpenSSL ``libcrypto`` (Apache-2.0). With
``--disable-acl``, ``libacl`` and ``libattr`` (LGPL) are not linked.
``audit/license-verification.rst`` is not changed by this phase.

Method
======

Images
------

``containers/Containerfile.phase2`` has three stages, as in Phase 1.

``build``
    Compiles libarchive and chimerautils in a throwaway stage from ``phase1``
    (``scripts/phase2/build-tools.sh``), checks the SHA-256 of both archives,
    applies the patch series and runs the libarchive test suites (5 of 5 test
    programs: ``libarchive_test``, ``bsdtar_test``, ``bsdcpio_test``,
    ``bsdcat_test`` and ``bsdunzip_test``; the status is recorded in
    ``/var/lib/curve-build/phase2-check-libarchive``). Only ``/stage`` leaves
    the stage.
``shadow``
    Copies ``/stage`` into ``phase1``, puts ``/opt/curve/bin`` first in
    ``PATH``, runs ``ldconfig`` and indexes the man pages. The result is
    ``phase2-shadow``. The GNU tools are still installed.
``removal``
    Removes the GNU components (``scripts/phase2/remove-gnu.sh``). The result
    is ``phase2``.

The image builds run without network access under the limits of
``scripts/config.sh``. The manifests used by the removal stage were
regenerated with ``scripts/phase2/gen-manifests.sh`` (the six packages built
from the LFS tarballs in ``phase0``) and are byte-identical to the files in
``scripts/phase2/manifests/``. The files that went into the images are
identical to the files in the repository (``build-tools.sh``,
``remove-gnu.sh``, ``chimerautils-meson.build``, the patches and the
manifests).

Test passes
-----------

``scripts/phase2/run-pass.sh`` runs each package in its own container
(``curve-phase2-<pass>-<package>``) from the image under test, with the
limits of ``scripts/config.sh``, ``LC_ALL=C.UTF-8`` and the sources mounted
read-only. Passes: ``baseline`` (``phase1``: GNU tools only), ``shadow``
(``phase2-shadow``) and ``removal`` (``phase2``).

* Each package is built in phases (``prepare``, ``configure``, ``build``,
  ``check``, ``install`` into a ``DESTDIR``, or the phases of the recipe).
  The ``check`` phase never stops a run.
* ``scripts/trace/mkwrappers.sh`` writes PATH wrappers for the names in
  ``scripts/phase1/tools.list`` and ``scripts/phase2/tools.list``. A wrapper
  logs the call and runs the first match on the image's ``PATH``. The
  resolved target of every wrapper is recorded.
* In the shadow pass, ``pkg-inner.sh`` moves the GNU ``tar``, ``rmt``,
  ``gzip``, ``gunzip``, ``zcat``, ``uncompress``, the ``z*`` scripts,
  ``gzexe``, ``diff``, ``diff3``, ``sdiff``, ``cmp`` and ``patch`` to
  ``/opt/gnu-orig`` and leaves a tripwire at each old path. A tripwire writes
  one line to a log and runs the real program, so calls by absolute path
  (``/usr/bin/diff``) are recorded too.
* After each pass ``check-image.sh`` runs in a container of the image; in the
  removal pass ``check-removal.sh`` runs as well.
* ``scripts/phase2/compare-passes.sh`` summarises the passes.

Recipes of the six Phase 1 packages are the ones of ``scripts/phase1/recipes``.
The Phase 2 recipes are in ``scripts/phase2/recipes``:

``p2-flex-dist``
    ``make dist-gzip`` of flex; the file list of the new tarball is compared
    with the original tarball's.
``p2-bzip2-patched``
    The LFS patch is applied with ``patch -Np1 -i``; build and ``make test``.
``p2-coreutils-patched``
    Both LFS patches, ``autoreconf -fv``, ``automake -af``, configure and
    build of coreutils 9.7.
``p2-libarchive-distcheck``
    ``make distcheck`` of libarchive (dist with ``tar`` and ``gzip``, unpack,
    compare, full test suites).
``p2-automake-dist``
    A small automake project with ``tar-v7``, ``tar-ustar`` and ``tar-pax``
    and ``dist-xz``, ``dist-bzip2`` and ``dist-zstd``: ``autoreconf``,
    configure, ``make distcheck``. A data file has a name of more than 100
    characters.
``p2-lfs-patches``
    The seven LFS patches applied to their tarballs; digest of every patched
    tree; dry run, patch from standard input and the reverse of a patch.
``p2-extract-all``
    All 88 source tarballs extracted with the ``tar`` on ``PATH``; digests
    of entries, metadata (names, types, modes, link targets, sizes, link
    counts; no times) and content.
``p2-perl``
    perl 5.42.0, build and the whole test harness (2915 test files).

Comparison tests
----------------

``scripts/phase2/run-compat.sh`` runs ``scripts/phase2/tests`` (``tar``,
``gzip`` with the ``z*`` scripts, ``diff`` with ``cmp``, ``diff3`` and
``sdiff``, ``patch``) once in the baseline image and once in the shadow
image. A test passes when its commands exit with status 0 within 8 seconds;
the GNU programs, run by absolute path, are the oracle that checks what the
Phase 2 tools write. ``compare-compat.sh`` compares the two runs. The ``tar``
tests also run with ``C.UTF-8`` and a UTF-8 file name in the fixture.

Results per package and pass
============================

The baseline column is the ``phase1`` image with GNU tools only. All
phases that are listed ran with exit status 0 unless stated.

.. list-table::
   :header-rows: 1
   :widths: 20 10 20 50

   * - Package
     - Pass
     - Test result
     - Tool calls (logged by the PATH wrappers)
   * - flex 2.6.4
     - baseline, shadow, removal
     - 114 of 114 in each
     - ``msgfmt`` 27, ``xgettext`` 3, ``diff`` 3, ``cmp`` 3, ``makeinfo`` 2,
       ``install-info`` 2, ``msgmerge`` 1 (the same in the three passes)
   * - xz 5.8.1
     - baseline, shadow, removal
     - 18 of 18 in each
     - ``cmp`` 92, ``msgfmt`` 28, ``msgmerge`` 27, ``xgettext`` 3, ``diff`` 3,
       ``file`` 1 (the same in the three passes)
   * - libffi 3.5.2
     - baseline, shadow, removal
     - 2460 expected passes in each, no failures
     - ``diff`` 3, ``makeinfo`` 2, ``install-info`` 2, ``cmp`` 2, ``file`` 1
   * - libarchive 3.8.11
     - baseline, shadow, removal
     - 5 of 5 test programs in each
     - ``pkg-config`` 19, ``gzip`` 5, ``diff`` 3, ``cmp`` 2, ``bunzip2`` 2,
       ``xz`` 1, ``lzma`` 1, ``file`` 1, ``bzip2`` 1
   * - curl 8.23.0
     - baseline, shadow, removal
     - build only (the suite is not run)
     - ``pkg-config`` 8, ``diff`` 3, ``cmp`` 2, ``file`` 1
   * - musl 1.2.6
     - baseline, shadow, removal
     - build only (no suite)
     - none
   * - flex ``make dist-gzip``
     - baseline, shadow, removal
     - new tarball has 334 entries, the same list as the original, in each
     - ``msgmerge`` 185, ``cmp`` 26, ``xgettext`` 5, ``msgfmt`` 4, ``diff`` 4,
       ``tar`` 3, ``msginit`` 2; ``gzip`` 3 in the baseline and 1 in the
       others (GNU ``tar`` starts ``gzip`` to read a ``.gz`` file, ``bsdtar``
       reads it itself)
   * - bzip2 1.0.8 with its LFS patch
     - baseline, shadow, removal
     - ``make test`` passes in each
     - ``cmp`` 12, ``patch`` 1
   * - coreutils 9.7 with both LFS patches
     - baseline, shadow, removal
     - configure and build pass in each (``autoreconf`` and ``automake``
       included)
     - ``gzip`` 5, ``msgfmt`` 4, ``xgettext`` 3, ``tar`` 3, ``patch`` 2,
       ``diff`` 2, ``cmp`` 2, ``msgmerge`` 1
   * - libarchive ``make distcheck``
     - baseline, shadow, removal
     - fails in each at the same step: the manual-page step calls ``nroff``,
       which Phase 1 removed
     - ``pkg-config`` 17, ``diff`` 3, ``cmp`` 2, ``file`` 1
   * - automake demonstration, ``make distcheck``
     - baseline
     - ``tar-ustar`` and ``tar-pax`` pass; ``tar-v7`` fails: GNU ``tar`` stops
       with "file name is too long (max 99)" for the 106-character name
     - ``tar`` 35, ``gzip`` 8, ``diff`` 6, ``zstd`` 5, ``xz`` 5, ``bzip2`` 5
   * - automake demonstration, ``make distcheck``
     - shadow, removal
     - all three formats pass in each (``bsdtar`` handles the 106-character
       name in the ``v7`` format too)
     - ``tar`` 39, ``gzip`` 9, ``zstd`` 6, ``xz`` 6, ``diff`` 6, ``bzip2`` 6
   * - LFS patches
     - baseline, shadow, removal
     - patched-tree digests equal in all passes (see below)
     - ``patch`` 10, ``tar`` 7; ``xz`` 5 and ``gzip`` 2 in the baseline only
   * - extraction of the 88 tarballs
     - baseline, shadow, removal
     - digests equal in all passes (see below)
     - ``tar`` 88; ``xz`` 47, ``gzip`` 39 and ``bzip2`` 2 in the baseline only
       (GNU ``tar`` starts them)
   * - perl 5.42.0, ``make test_harness``
     - baseline
     - 2915 files, 1,338,746 tests; 5 files fail
     - ``gzip`` 8, ``tar`` 6, ``cmp`` 2, ``which`` 2, ``bzip2`` 1
   * - perl 5.42.0, ``make test_harness``
     - shadow, removal
     - 2915 files, 1,338,714 and 1,338,661 tests; the same 5 files fail
     - ``gzip`` 7, ``cmp`` 2, ``which`` 2, ``tar`` 1, ``bsdtar`` 1

The five perl files that fail in every pass, GNU baseline included, are
``run/todo.t`` and four ``Net-Ping`` tests that need raw ICMP sockets. The
number of tests differs slightly from run to run in all passes.

The installed file lists (``find DESTDIR -type f -o -type l``) are identical
in the baseline, shadow and removal passes for the six Phase 1 packages: flex
38 files, xz 153, libffi 13, libarchive 56, curl 550, musl 235. The call
counts of the three passes are equal for the six Phase 1 packages and for
the bzip2, coreutils and libarchive ``distcheck`` recipes. The recipes where
they differ are explained in the table.

Proof that the Phase 2 tools ran
================================

* In the shadow and removal passes, every one of the 45 wrapped Phase 2 names
  (``tar``, ``bsdtar``, ``bsdcpio``, ``bsdcat``, ``bsdunzip``, ``gzip``,
  ``gunzip``, ``zcat``, ``uncompress``, the ``z*`` scripts, ``gzexe``, the
  ``bz*``, ``xz*`` and ``lz*`` script names, ``diff``, ``diff3``, ``sdiff``,
  ``cmp`` and ``patch``) resolves to ``/opt/curve/bin/<name>``. In the
  baseline they resolve to ``/usr/bin``. ``bzip2``, ``bunzip2``, ``bzcat``,
  ``xz``, ``unxz``, ``xzcat``, ``lzma``, ``unlzma`` and ``lzcat`` resolve
  to ``/usr/bin`` in all passes (they are kept).
* While the GNU copies were still installed (shadow pass), the tripwires
  recorded **no call** in any of the 14 packages. Control: a container of the
  shadow image with the same tripwires, in which ``/usr/bin/diff``,
  ``/usr/bin/tar``, ``/usr/bin/gzip``, ``/usr/bin/cmp`` and
  ``/usr/bin/patch`` were called by absolute path, wrote five lines.
* In the removal pass the GNU programs do not exist, so a call could only
  reach the replacements; the tool counts equal those of the shadow pass for
  every package.
* The logs show the tools of Phase 2 in the places where the GNU tools ran:
  ``diff`` and ``cmp`` in every ``configure`` and in the xz tests, ``tar`` and
  ``gzip`` in ``make dist``, ``patch`` in the LFS recipes, ``tar``, ``gzip``,
  ``bzip2``, ``xz`` and ``zstd`` in the automake demonstration.
* ``bsdtar --version`` prints ``bsdtar 3.8.11 - libarchive 3.8.11 zlib/1.3.1
  liblzma/5.8.1 bz2lib/1.0.8 liblz4/1.10.0 libzstd/1.5.7 expat/expat_2.7.1
  openssl/3.5.2 libb2/bundled``. ``gzip --version`` prints ``FreeBSD gzip
  20190107``, ``diff --version`` ``FreeBSD diff 20260206`` and ``patch
  --version`` ``patch 2.0-12u11 FreeBSD``. These are the chimerautils 15.1.2
  builds of this phase; the same programs built from credere (ADR 0028)
  print ``NAME (credere) 15.1.2-curve``.

Compatibility with the GNU tools
================================

The numbers are tests passed, from ``compare-compat.sh``.

.. list-table::
   :header-rows: 1
   :widths: 40 20 20 20

   * - Group (tests)
     - GNU
     - Phase 2
     - Test file
   * - ``tar``, C locale (197)
     - 180
     - 152
     - ``compat-tar.sh``
   * - ``tar``, C.UTF-8 and UTF-8 name (197)
     - 181
     - 153
     - same
   * - ``gzip`` and ``z*`` scripts (98)
     - 97
     - 95
     - ``compat-gzip.sh``
   * - ``diff`` (125)
     - 124
     - 118
     - ``compat-diff.sh``
   * - ``cmp`` (26)
     - 26
     - 22
     - same
   * - ``diff3`` (14)
     - 14
     - 14
     - same
   * - ``sdiff`` (14)
     - 14
     - 13
     - same
   * - ``patch`` (112)
     - 111
     - 100
     - ``compat-patch.sh``

Where GNU fails and Phase 2 passes: 15 ``tar`` tests (compressed input from a
pipe for gzip, xz, bzip2, zstd and lz4, ``.tar.lz4`` and ``--lzip`` output,
``-s`` substitution). Both fail: ``utf8-names`` and ``write-lzop`` (``tar``),
``t-test-corrupt`` (``gzip``), ``heading-c-timestamp-shape`` (``diff``) and
``follow-symlinks`` (``patch``).

Where GNU passes and Phase 2 fails:

.. list-table::
   :header-rows: 1
   :widths: 14 56 30

   * - Program
     - Tests
     - Cause
   * - ``tar`` (43)
     - ``sort-name-order``, ``use-compress-program-I``, ``-long``, ``-script``
       and ``-zstd``, ``transform-*``, ``wildcards``, ``no-wildcards``,
       ``format-gnu``, ``format-oldgnu``, ``compare``, ``diff-long``,
       ``delete``, ``concatenate``, ``verify-W``, ``overwrite``,
       ``skip-old-files``, ``remove-files``, ``to-command``,
       ``exclude-caches``, ``exclude-tag``, ``exclude-backups``,
       ``hard-dereference``, ``label``, ``checkpoint``, ``record-size``,
       ``blocking-pad``, ``atime-preserve``, ``selinux-opt``,
       ``xattrs-include``, ``warning-opts``, ``write-sparse-long``,
       ``list-occurrence``, ``list-utc``, ``no-overwrite-dir``,
       ``delay-directory-restore``, ``strip-components-create``,
       ``reproducible-*``, ``version-gnu-tar-string``
     - GNU options that ``bsdtar`` does not have, and the version text.
       None of them occurs in the traced builds, except ``--sort=name`` and
       ``-I`` of the kernel's ``tar-pkg`` targets (ADR 0027).
   * - ``gzip`` (2)
     - ``rsyncable``, ``synchronous``
     - not implemented in FreeBSD ``gzip``
   * - ``diff`` and ``cmp`` (10)
     - ``from-file``, ``to-file``, ``left-column``, ``line-format``,
       ``line-format-all``, ``version-gnu-string``, ``cmp-eof-message``,
       ``cmp-help``, ``cmp-version``, ``cmp-stdin-both``
     - long options and version texts of GNU; ``cmp`` with ``-`` for both
       files is refused
   * - ``sdiff`` (1)
     - ``sdiff-version``
     - version option
   * - ``patch`` (11)
     - ``git-copy``, ``git-mode-change``, ``git-mode-change-with-content``,
       ``git-new-file-mode``, ``git-rename``, ``git-rename-with-change``,
       ``help-opt``, ``verbose-long``, ``version-gnu``,
       ``patching-file-message``, ``patching-file-message-tree``
     - git extended headers are not implemented (decision still open, see
       below); option and message texts differ

The captured outputs of the two sets of tools were compared too (tests that
print and are not judged by an exit status): 20 of 27 ``diff``, ``cmp``,
``sdiff`` and ``diff3`` outputs are identical, including ``diff -u``, ``-c``,
the normal and ``-e`` forms, ``-ur`` and ``-urN``, and ``diff3``. The seven
that differ are ``diff -D`` (the closing comment of the ``#endif``), ``diff
-p`` (the function name on the hunk line), ``cmp -b``, ``cmp -l`` and the
EOF message of ``cmp``, and ``sdiff`` (spaces where GNU uses tabs); none
changes what ``patch`` reads. The captured outputs of ``tar -tv``, ``gzip
-l``, the help texts and the messages of ``patch`` differ in wording and
layout.

Tarball extraction and LFS patches
==================================

All 88 source tarballs of ``curve-sources`` were extracted by ``tar`` in
every pass (``p2-extract-all``, ``LC_ALL=C.UTF-8``). The digest of each tree
(entries, metadata, content) is the same for GNU ``tar`` (baseline) and for
``bsdtar`` (shadow and removal) for all 88 tarballs. 87 extract with exit
status 0 in every pass. ``less-679.tar.gz`` ends with status 2 under GNU
``tar`` and 1 under ``bsdtar``, in both because the container cannot set the
owner 197609 of the archived files (133 messages in each); the files are
complete and equal. Directory times are not part of the digests.

``p2-lfs-patches`` applied each LFS patch with ``patch -Np1 -i``. The digests
of the patched trees, GNU ``patch`` against the Phase 2 ``patch`` (in the
shadow and removal passes), are equal for all six tarballs:

.. list-table::
   :header-rows: 1
   :widths: 40 30 30

   * - Tarball (patches)
     - Digest
     - ``.orig`` files left (GNU, Phase 2)
   * - ``bzip2-1.0.8`` (1)
     - ``212a8221e073d4ae``
     - 0, 0
   * - ``coreutils-9.7`` (2)
     - ``588de9737304a0ec``
     - 3, 0
   * - ``expect5.45.4`` (1)
     - ``82a464b5c6ac18e7``
     - 0, 0
   * - ``glibc-2.42`` (1)
     - ``43467bbc6de100cb``
     - 3, 0
   * - ``kbd-2.8.0`` (1)
     - ``2c23a8146185e86f``
     - 0, 0
   * - ``sysvinit-3.14`` (1)
     - ``e104ddc09ce8979d``
     - 24, 23

The sysvinit tarball itself holds 23 ``.orig`` files; GNU ``patch`` leaves one
more. The dry run (``--dry-run``) leaves the tree unchanged, a patch read from
standard input applies, and ``patch -R`` restores the original coreutils tree
(equal digest), in the baseline and in both other passes.

Timings
=======

``scripts/phase2/bench.sh`` ran once in a container of the shadow image, on a
shared host, with the binutils 2.45 source tree as corpus (a 324,782,080-byte
tar file). One run each; indicative only.

.. list-table::
   :header-rows: 1
   :widths: 40 20 20 20

   * - Operation
     - GNU
     - Phase 2
     - Compressed bytes (GNU, Phase 2)
   * - ``gzip -6 -c``
     - 4.71 s
     - 5.15 s
     - 55,069,684; 54,914,416
   * - ``gzip -9 -c``
     - 12.41 s
     - 12.88 s
     - 54,422,939; 54,274,523
   * - ``gzip -dc``
     - 0.58 s
     - 0.61 s
     - n/a
   * - ``tar -cf -`` of the tree
     - 0.53 s
     - 0.82 s
     - n/a
   * - ``tar -tf``
     - 0.10 s
     - 0.07 s
     - n/a
   * - ``tar -xf``
     - 1.19 s
     - 1.63 s
     - n/a
   * - ``diff -rq`` of two equal trees
     - 0.55 s
     - 0.60 s
     - n/a
   * - ``cmp`` of two equal files
     - 0.20 s
     - 0.32 s
     - n/a

The compressed bytes of ``gzip -n`` differ between the two programs (the
SHA-256 prefixes of the output differ at both levels); the Phase 2 output is
0.3 % smaller.

GNU components removed
======================

``scripts/phase2/gen-manifests.sh`` builds each package from its LFS tarball
into a ``DESTDIR`` with the book's options and records the installed paths in
``scripts/phase2/manifests/``. ``remove-gnu.sh`` deletes those paths, then
the directories they leave empty, creates the compatibility links, rebuilds
``/usr/share/info/dir`` and re-indexes the man pages.

.. list-table::
   :header-rows: 1
   :widths: 18 12 70

   * - Package
     - Files removed
     - Programs removed
   * - tar 1.35
     - 455
     - ``tar``, ``rmt`` (no replacement), the manual pages, Info files, the
       message catalogs and the HTML manual
   * - gzip 1.14
     - 26
     - ``gzip`` and the scripts ``gunzip``, ``zcat``, ``uncompress``,
       ``zcmp``, ``zdiff``, ``zegrep``, ``zfgrep``, ``zforce``, ``zgrep``,
       ``zless``, ``zmore``, ``znew``, ``gzexe``, with their manual pages
   * - diffutils 3.12
     - 45
     - ``cmp``, ``diff``, ``diff3``, ``sdiff``, manual pages, Info file and
       message catalogs
   * - patch 2.8
     - 2
     - ``patch`` and its manual page
   * - xz scripts
     - 116
     - ``xzdiff``, ``xzgrep``, ``xzless``, ``xzmore``, ten links and the manual
       pages of all of them in every language
   * - bzip2 scripts
     - 14
     - ``bzdiff``, ``bzgrep``, ``bzmore``, four links and the manual pages

``xz``, ``liblzma``, ``bzip2``, ``libbz2`` and their headers stay. The names
of the removed scripts are provided by links in ``/opt/curve/bin`` to the
FreeBSD ``zdiff``, ``zmore`` and ``zgrep``. ``/usr/bin/diff``, ``cmp``,
``patch``, ``tar``, ``gzip``, ``gunzip`` and ``zcat`` are relative links to
``/opt/curve/bin``. The root filesystem changes from 1,467,992 KiB
(``phase1``) to 1,470,228 KiB (shadow) and 1,461,176 KiB (removal).

Verification of the removal
---------------------------

``scripts/phase2/check-removal.sh`` runs in the removal image.

* ``command -v`` finds each of the 41 removed names that has a replacement
  under ``/opt/curve/bin``; ``rmt``, which has none, resolves to nothing. ``xz``, ``bzip2`` and the other
  kept names resolve to ``/usr/bin``.
* The only files named after a removed program outside ``/opt/curve`` are the
  seven compatibility links.
* No leftover package directory, Info file or GNU message catalog.
* The only dangling symbolic link is ``/var/lock``, which already dangles in
  ``phase0``.
* Every executable in ``/usr/bin``, ``/usr/sbin`` and ``/opt/curve/bin``
  resolves its libraries (0 with a missing library). ``libacl`` and
  ``libattr`` are linked by nothing in ``/opt/curve/bin`` or by
  ``libarchive``.
* Three text files name a removed program by absolute path:
  ``Archive/Tar.pm``, ``IPC/Cmd.pm`` and ``pod/perltoc.pod`` of Perl. The
  modules look the programs up in ``PATH`` when they run.
* Smoke tests pass: ``tar`` create, list and extract with ``-z``, ``-J`` and
  ``-j``; ``gzip`` with ``zcat``; ``diff``, ``patch`` and ``cmp``; ``diff3``;
  ``sdiff``; ``zgrep``; ``zdiff``.

``check-image.sh`` ran in the shadow and the removal image: 66 checks each,
none failed. They cover name resolution, linked libraries, the absence of
the removed notices in the binaries, the manual pages (all 45 pages in
``/opt/curve/share/man/man1`` render; ``man`` finds the Phase 2 page for each
program once the GNU pages are gone), ``tar`` in the three formats and with
all compressions, compressed input from a pipe, the forms that automake and
the kernel's ``gzip`` and ``xz`` calls use, ``bsdcpio``, ``bsdcat``,
``gzip`` reading ``.bz2``, ``.xz``, ``.zst`` and ``.Z``, ``uncompress``,
``znew``, ``zforce``, ``gzexe``, the ``z*``, ``bz*`` and ``xz*`` names,
``diff``, ``cmp -n``, ``diff3``, ``sdiff``, and the behaviour of ``patch``
fixed by the series.

Images
======

.. list-table::
   :header-rows: 1
   :widths: 38 20 20 22

   * - Tag
     - Image ID
     - Image size
     - Root filesystem (``du -sx /``)
   * - ``localhost/curve/base:phase1``
     - ``a31457c9043f``
     - 7,723,654,194 bytes
     - 1,467,992 KiB
   * - ``localhost/curve/base:phase2-shadow``
     - ``a18cb9ed3e5f``
     - 7,726,867,218 bytes
     - 1,470,228 KiB
   * - ``localhost/curve/base:phase2``
     - ``1eae6aff36aa``
     - 7,728,266,648 bytes
     - 1,461,176 KiB

The image sizes are cumulative layer sizes; the removal stage deletes files in
a new layer, so the removed files still count (as in Phase 1).

Problems found
==============

Each problem lists the tool, the reproducer, the expected result and the
actual result. ``scripts/phase2/run-bug-repros.sh`` builds the FreeBSD tools
without the patch series and runs the reproducers R1 to R10 with both sets.
P1, P2, P5 to P8 and P10 to P11 were found by the research that preceded this
phase, P3, P4, P9 and the details of P1 to P3 while writing and testing the
patches.

Fixed
-----

P1. ``patch`` makes a backup of every file
    Fixed by ``0001``; severity medium. Reproducer (R1): ``diff -u f g > p; patch -s f < p; ls``. Expected (GNU):
    no extra file. Actual: ``f.orig`` next to ``f``. Effect: trees that are
    patched and then compared or packed contain extra files. With ``-V t``
    alone the FreeBSD tool also made ``f2.~1~``, which GNU does not (R9).
    After the patch: no backup without ``-b``.

P2. ``patch`` leaves a file that the patch deletes
    Fixed by ``0003``; severity medium. Reproducer (R2): ``diff -ruN pa pb`` where ``pb`` lacks ``x/f``;
    ``patch -p1`` in a copy of ``pa``. Expected: ``x/f`` and ``x`` are gone.
    Actual: ``x/f`` left empty, with ``x/f.orig``. R3 (``-R`` of a creation)
    left ``f`` and ``f.orig``; R5 (the same for a context diff, where the
    time stamp is in ``ctime`` form) left them too. After the patch all
    three remove the file and the empty directories.

P3. ``patch -R`` of a deletion does not recreate the file
    Fixed by ``0003``; severity low. Reproducer (R4): reverse the deletion patch of R2. Expected: ``f`` is
    created, status 0. Actual: "File to patch:", the patch is skipped, status
    1, ``Oops.rej``.

P4. ``patch`` writes outside the directory
    Fixed by ``0004``; severity high for a patch from an untrusted source.
    Reproducer (R6): a patch with ``--- ../other/x`` and ``+++ ../other/x``,
    ``patch -p0 -t`` in a sibling directory. Expected (GNU): the name is
    ignored, ``other/x`` is unchanged. Actual: ``other/x`` was patched. After
    the patch the name is ignored; without ``-p``, the last component is
    used, as GNU ``patch`` does.

P5. ``patch --binary`` is refused
    Fixed by ``0005``; severity low. Reproducer (R7): ``patch --binary -s f < p``. Expected: status 0. Actual:
    "unrecognized option", status 2.

P6. ``cmp -n`` reports EOF
    Fixed by ``0006``; severity low. Reproducer (R8): ``printf abcdef > a; printf abcdefgh > b; cmp -n 6 a b``.
    Expected: no output, status 0. Actual: ``cmp: EOF on a``, status 1.

P7. ``diff3``, ``sdiff``, ``zgrep`` and ``gzexe`` name tools by absolute path
    Fixed by ``0002``; severity medium. Reproducer (R10): look at the programs' strings. ``diff3`` and ``sdiff``
    ran ``/usr/bin/diff``, ``zgrep`` ran ``/usr/bin/zcat`` and ``gzexe``
    wrote scripts that call ``/usr/bin/gzip``, ``/usr/bin/basename``,
    ``/usr/bin/mktemp``, ``/usr/bin/tail``, ``/bin/chmod``, ``/bin/rm`` and
    ``/bin/echo``. In the first draft removal image ``diff3`` and ``sdiff``
    failed because GNU ``diff`` was gone. After the patch they use
    ``/opt/curve/bin/diff`` and ``zcat``, and ``gzexe`` uses ``PATH`` and
    ``/opt/curve/bin/gzip``.

P8. ``bsdtar`` exits with status 1 in the C locale
    Worked around: build environments set ``LC_ALL=C.UTF-8``; severity
    medium. Reproducer: ``tar --format=pax -cf u.tar u`` with a UTF-8 file name, then
    ``LC_ALL=C tar -xf u.tar``. Expected: status 0. Actual: status 1
    ("Pathname can't be converted from UTF-8 to current locale"); the
    files are extracted. ``check-image.sh`` shows exit 1 in ``C`` and 0 in
    ``C.UTF-8``. The research found the same for ``gcc-15.2.0.tar.xz``.
    Mitigation: ADR 0027.

P9. Perl's ``Pod::Html`` tests look for ``/bin/diff`` or ``/usr/bin/diff``
    Fixed by the links in ``/usr/bin``; severity medium. Reproducer: perl 5.42 ``make test_harness`` in an image without GNU
    ``diff``. Expected: the five failures of the baseline. Actual (research
    draft): also ``ext/Pod-Html/t/htmldir3.t``, because the module looks
    for the absolute path. The scan of installed files did not find this, as
    it is in the test sources. The seven links fix it; the perl harness in
    the removal pass fails only the five baseline files.

P10. libarchive links ``libacl`` and ``libattr`` by default
    Fixed by ``--disable-acl``; severity high for the license policy.
    Reproducer: ``./configure && make``; ``ldd bsdtar``. Expected: no LGPL
    library. Actual: both are linked. After ``--disable-acl``: neither.

P11. The compat ``strftime`` of chimerautils was linked into ``diff``
    The function (BSD-4.3-Tahoe, with an acknowledgement clause) is the one
    in ``src.compat``; severity low; found by the research.
    The meson file passes ``-Dstrftime_bsd=strftime``; ``check-image.sh``
    looks for the symbol in the binaries and finds none.

Not fixed (differences that remain)
-----------------------------------

D1. ``tar`` has no ``--sort=name`` and ``-I``. The kernel's ``tar-pkg``
    targets and ``CONFIG_IKHEADERS`` use them (traced in the research on Linux
    6.16.1). Not needed by Curve's kernel build; see ADR 0027.

D2. ``patch`` does not read git extended headers (rename, copy, mode change,
    new file mode): the six ``git-*`` tests fail. A hunk-less rename is "no
    patch found". Patches from ``git diff`` with hunks apply, without the
    mode.

D3. ``patch`` prints "Hmm... Looks like a unified diff to me" and "Patching
    file X using Plan A" where GNU prints "patching file X".

D4. ``gzip`` has no ``--rsyncable`` and ``--synchronous``; its ``-l`` output
    has another layout and a negative ratio for tiny files; the bytes of the
    output differ from GNU's.

D5. ``diff`` lacks ``--from-file``, ``--to-file``, ``--left-column`` and
    ``--line-format``; ``cmp`` lacks ``--help``, ``--version`` and ``-``
    for both files.

D6. POSIX ACLs are not stored in archives (extended attributes are).

Decisions needed
================

* **Git extended headers in patch (D2).** About 200 lines of change.
  Implement when a package build needs them; none of the builds here does.
* **Kernel packaging targets (D1).** If a kernel configuration needs
  ``tar --sort=name`` or ``-I``, GNU ``tar`` must be added to
  ``curve/kernel-build`` by an amendment of ADR 0023.
* **License notices in packages (ADR 0026).** ``repoc`` must ship the
  upstream notices of ``diff``, ``diff3`` and ``patch`` with the packages.
  Nothing installs them in the image yet.
* **``audit/license-verification.rst``.** It is not updated; the per-file
  results are in this document.
* **Phase 3.** ``curio`` is built without ``tar``, ``cmp``, ``patch``,
  ``gunzip``, ``zcat``, ``bzcat``, ``bunzip2`` and ``cpio``; ``zgrep`` must
  be tested again once ``grep`` is replaced.
* **``pigz``.** Not part of this phase. In the research run, with 8 threads,
  it compressed the same corpus at level 6 about six times faster than the
  FreeBSD ``gzip``.

Rebuild on the new Phase 1 images
=================================

The images were rebuilt on the Phase 1 images with the mandoc patch. The
earlier images are kept as ``phase2-prev`` (``1eae6aff36aa``) and
``phase2-shadow-prev`` (``a18cb9ed3e5f``).

* The new images are ``phase2`` ``01115189e997`` and ``phase2-shadow``
  ``8f5fd7501e47``.
* Against the earlier images only curio, mandoc, the ``ldconfig`` cache and
  the ``/etc/hosts`` and ``/etc/hostname`` files of the container runtime
  differ, so the package passes were not repeated.
* With the patched ``man -w``, the manual page check of the removal image
  found ``cmp.1ssl`` (OpenSSL) for ``man cmp``, because the Phase 2 image has
  no ``/etc/man.conf``. The check now looks for the Curve page among all
  matches (``man -a -w``) and passes; ``check-removal.sh`` passes.

Reproducing the result
======================

From the repository root, with ``localhost/curve/base:phase0`` and
``localhost/curve/base:phase1`` and the volume ``curve-sources`` present:

.. code-block:: sh

   scripts/phase2/make-context.sh CTX DLDIR
   scripts/phase2/build-images.sh CTX DLDIR shadow
   scripts/phase2/build-images.sh CTX DLDIR removal
   scripts/phase2/run-pass.sh baseline localhost/curve/base:phase1 OUT STRESS_SRC
   scripts/phase2/run-pass.sh shadow localhost/curve/base:phase2-shadow OUT STRESS_SRC
   scripts/phase2/run-pass.sh removal localhost/curve/base:phase2 OUT STRESS_SRC
   scripts/phase2/compare-passes.sh OUT
   scripts/phase2/run-compat.sh p2 localhost/curve/base:phase2-shadow COMPAT
   scripts/phase2/run-compat.sh gnu localhost/curve/base:phase1 COMPAT
   scripts/phase2/compare-compat.sh COMPAT
   scripts/phase2/run-bug-repros.sh CTX localhost/curve/base:phase2-shadow OUT/bug-repros.txt
   scripts/phase2/bench.sh localhost/curve/base:phase2-shadow OUT/bench.txt

``DLDIR`` holds ``libarchive-3.8.11.tar.xz`` and
``chimerautils-v15.1.2.tar.gz``, and ``STRESS_SRC`` the verified libarchive,
curl and musl tarballs. ``scripts/phase2/gen-manifests.sh`` regenerates the
removal manifests, ``scripts/phase2/license-scan.sh`` the license
classification, and ``scripts/phase2/check-image.sh`` and
``check-removal.sh`` run inside the images (``run-pass.sh`` starts them).
