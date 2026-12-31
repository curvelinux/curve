.. SPDX-License-Identifier: 0BSD

=========================================
ADR 0027: tar, gzip, diff and patch tools
=========================================

:Status: Accepted
:Date: 2025-09-14

Context
=======

Phase 2 of the roadmap replaces GNU ``tar``, ``gzip``, ``diffutils`` and
``patch`` and decides what happens to ``bzip2`` and ``xz``.
``audit/phase2-verification.rst`` records the evaluation: the licenses of the
candidates, the compatibility tests against the GNU programs, and the builds
that were run with the replacements.

Decision
========

**tar**
    ``bsdtar`` from libarchive 3.8.11, built with ``--disable-acl``
    (``libacl`` and ``libattr`` are LGPL and are linked otherwise).
    ``tar`` is a link to it. ``bsdcpio``, ``bsdcat`` and ``bsdunzip`` are
    shipped; no ``cpio`` or ``unzip`` links are made. ``rmt`` is dropped. No
    shim for GNU-only options is written.

    The kernel's ``tar-pkg`` family of targets and ``CONFIG_IKHEADERS`` call
    ``tar`` with ``--sort=name`` and ``-I PROGRAM``, which ``bsdtar`` does not
    have. Curve builds the kernel with ``bzImage``, ``modules``,
    ``modules_install`` and ``headers_install`` only (ADR 0021, ADR 0023),
    which do not need them. If a configuration needs them, GNU ``tar`` is
    added to ``curve/kernel-build`` and nowhere else, by an amendment of
    ADR 0023.

**gzip**
    FreeBSD ``gzip`` (NetBSD lineage), with ``gunzip``, ``zcat``,
    ``uncompress``, ``zdiff``, ``zcmp``, ``zmore``, ``zless``, ``znew``,
    ``zforce`` and ``gzexe``, and the ``zgrep`` script of the FreeBSD
    ``grep`` with the names of its family. ``pigz`` is not part of this phase.

**diff, diff3, sdiff, cmp, patch**
    The FreeBSD programs (OpenBSD lineage), built from the pinned
    chimerautils archive ``v15.1.2`` (SHA-256
    ``b03e279e0e291968852094ec2946329ac450c863eda909bed0b8a2e1baf884fe``) with
    a series of patches kept in this repository
    (``scripts/phase2/patches/``). There is no fork. A fork is created if
    the series passes about 500 lines of changed code; at the time of this
    decision it is under 500, including the two replaced files (ADR 0026).

    The patches fix differences that matter to builds:

    * ``patch`` makes backups only with ``-b`` (as GNU ``patch``), removes
      files that a patch deletes (and the directories that become empty),
      ignores file names from a patch that are absolute or contain ``..``,
      and accepts ``--binary``;
    * ``cmp -n`` no longer reports a difference in length beyond the limit;
    * ``diff3``, ``sdiff``, ``zgrep`` and ``gzexe`` find the programs they
      call in ``/opt/curve/bin`` instead of ``/usr/bin``;
    * replacements of ``xmalloc`` and ``backupfile`` (ADR 0026).

    Git extended headers (rename, copy, mode change) in ``patch`` are not
    implemented yet. They are added when a package build needs them.

**bzip2 and xz**
    ``bzip2`` 1.0.8 (ADR 0013) and ``xz`` 5.8.1 from the LFS baseline are
    kept. Their shell scripts are removed: ``bzdiff``, ``bzgrep``, ``bzmore``
    and four links with their manual pages; ``xzdiff``, ``xzgrep``,
    ``xzless``, ``xzmore`` and ten links with their manual pages (GPL-2.0 or
    later, and for the bzip2 scripts an origin that cannot be verified). The
    names (``bzcmp``, ``xzcmp``, ``lzdiff``, ``xzmore`` and so on) are links
    to the FreeBSD ``zdiff``, ``zmore`` and ``zgrep``. A later ``xz`` is built
    with ``--disable-scripts``.

**Other**
    * The ``lz4`` command of liblz4 is GPL-2.0-or-later. Only the library
      (BSD-2-Clause) is used.
    * ``/usr/bin/diff``, ``cmp``, ``patch``, ``tar``, ``gzip``, ``gunzip`` and
      ``zcat`` are relative links to ``/opt/curve/bin``, for software that
      names these tools by absolute path (the Perl ``Pod::Html`` tests look
      for ``/usr/bin/diff``).
    * Build environments set ``LC_ALL=C.UTF-8`` while the C library is glibc.
      ``bsdtar`` exits with status 1 in the C locale for archives that hold
      UTF-8 names. ``scripts/phase2/pkg-inner.sh`` and ``run-pass.sh`` set it
      for the stress builds; ``repoc`` build containers set it as well.
    * Phase 3 builds ``curio`` without the applets that overlap with these
      tools: ``tar``, ``cmp``, ``patch``, ``gunzip``, ``zcat``, ``bzcat``,
      ``bunzip2`` and ``cpio``. They are weaker than the Phase 2 tools in
      every comparison test.

Consequences
============

* The images ``curve/base:phase2-shadow`` and ``curve/base:phase2`` are built
  by ``containers/Containerfile.phase2``.
* GNU-only options are missing: for ``tar`` ``--sort``, ``-I``,
  ``--transform``, ``--wildcards``, ``--format=gnu`` and a few dozen more;
  for ``gzip`` ``--rsyncable``; for ``diff`` ``--from-file``,
  ``--line-format`` and ``--left-column``; for ``cmp`` ``-`` given twice.
  None is used by the builds that were traced. Version output no longer
  says "GNU".
* POSIX ACLs are not stored in archives. Extended attributes are.
* The compressed bytes of ``gzip`` differ from GNU ``gzip``'s for the same
  input; reproducible-build checksums of ``.gz`` files change once.
* ``libarchive`` is the base of the package format (ADR 0004), so its
  vulnerabilities concern Curve directly. It is kept current.
* ``chimerautils`` follows FreeBSD releases, about once a year. The patch
  series is rebased at each update.
