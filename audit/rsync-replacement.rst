.. SPDX-License-Identifier: 0BSD

==============================================
rsync replacement candidates: openrsync, copia
==============================================

:Status: Research result. No decision has been taken; see `Options that need
         a decision`_.
:Question: Can GNU rsync (GPL-3.0-or-later) be replaced, completely or for
           Curve's needs, by openrsync or by copia?
:Not evaluated: Any other project.

Summary
=======

.. list-table::
   :header-rows: 1
   :widths: 20 40 40

   * -
     - openrsync
     - copia
   * - License verdict
     - PASS-with-conditions. First-party code is ISC. One bundled
       compatibility file contains a BSD 4-clause (advertising clause)
       Blowfish implementation that is not on the permitted list. It is
       unused by the program and must be removed.
     - PASS-with-conditions. MIT. All 87 crates in the shipped dependency
       graph are permissive, but one (``unicode-ident``) carries
       ``Unicode-3.0``, which is not on the permitted list.
   * - Maintenance
     - Active. One principal maintainer, with OpenBSD developers and a
       FreeBSD vendor (Klara, Inc.) as occasional contributors. Packaged
       by Alpine, Gentoo, Nix, Guix, pkgsrc, FreeBSD ports, Slackware and
       the AUR. The last tagged release is ``VERSION_0_5_0``; distributions
       package untagged snapshots. The tip of the default branch has open
       defects (see `openrsync defects found`_).
     - Active, young project. One principal author (99 of 101 commits).
       Releases ``v0.1.0`` to ``v0.3.0``. Not packaged by any
       distribution tracked by Repology.
   * - Language and bootstrap
     - C99 (built here with ``-std=gnu99``). Needs only a C compiler and
       zlib. Linux on musl also needs ``musl-fts``. Can be built before
       Phase 5.
     - Rust 2021 edition, 87 crates, pinned toolchain 1.93.0. Only
       buildable after the Phase 5 toolchain and with crate sources
       available.
   * - Kernel ``headers_install`` command, as logged
     - Fails: ``-m`` is not recognised (exit 1, nothing copied). Without
       ``-m`` the result is byte- and mode-identical to GNU rsync on the
       Linux 7.3.6 x86_64 header tree.
     - Fails: the command line is not rsync-compatible (exit 2). A
       hand-translated ``copia sync`` command produces the same tree
       under the default umask.
   * - General rsync compatibility
     - An rsync-like CLI that implements rsync protocol 27. Local copy,
       ssh push, ssh pull and daemon pull work against GNU rsync 3.5.2,
       with exceptions. No daemon server, no daemon push, no ``-A``,
       ``-X``, ``-m`` or ``--inplace``.
     - Not rsync-compatible. Own CLI, own wire format (CBOR), no daemon
       mode, no interoperability with stock rsync in either direction.
   * - Drop-in for ``rsync``?
     - Partly. Usable as a local and client-side tool after patches;
       not a complete replacement.
     - No.

Method and scope
================

Revisions examined:

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Item
     - Revision
   * - openrsync (portable)
     - ``https://github.com/kristapsdz/openrsync`` at
       ``8235c68f11b4fad5e24849a01d04ea153c29ee28``. Last tag:
       ``VERSION_0_5_0`` (``22b37c9ae3cf63e5788bfe28dc4baa0ea33abb6f``).
   * - openrsync (OpenBSD in-tree)
     - ``usr.bin/rsync`` in ``https://github.com/openbsd/src`` at
       ``a4f88b0ed0de8246d89bc14c6937bd15def548a1``.
   * - copia
     - ``https://github.com/paiml/copia`` at
       ``f48cb271fc1271e639889b3e0b9d977a56f7c2ad`` (``v0.3.0`` is
       ``b3a8dc0cceab8d534ed782f80173f2e00e12f577``).
   * - Reference implementation (black box only)
     - GNU rsync 3.5.2, protocol 33, installed with pacman inside a
       container from ``docker.io/library/archlinux:latest``.
   * - Kernel
     - Linux 7.3.6, ``x86_64``. The input tree was produced by running
       the kernel's ``make headers`` target in a container: 1025 ``*.h``
       files in 54 directories under ``usr/include``.

Environment and rules followed:

* All builds and tests ran in rootless Podman with ``--cpus=8
  --memory=12g --memory-swap=12g`` and ``nice -n 19``. Nothing was
  installed on the host.
* openrsync was built in ``curve/base:phase0`` (glibc, GCC) and, for a
  musl check, in ``alpine:3.20``. copia was built in
  ``rust:1-alpine`` (musl).
* GNU rsync's source code and the Linux kernel's Makefiles and scripts
  were not read. GNU rsync was used only through its command-line
  behaviour. The kernel command line comes from the trace logs only.
  openrsync and copia sources were read, after their licenses were
  verified as permissive.
* Comparison method: each scenario ran GNU rsync and the candidate on
  the same fixture into separate destinations. A manifest per
  destination listed path, type, mode, owner, size, mtime (when ``-t``
  or ``-a`` was given), symlink target, content hash, hard-link group
  and extended attributes. The manifests were diffed.
* The openrsync official build needs BSD make (``bmake``) and the
  ``oconfigure`` ``configure`` script. ``bmake`` is not in the base
  image, so openrsync was built with ``./configure`` followed by a
  plain compile and link loop. The project's own functional tests were
  not run; its CI installs GNU rsync, so local-mode tests there exercise
  openrsync against GNU rsync.
* Important behaviour of openrsync: even for a local copy it starts a
  child process named ``rsync --server`` (``--rsync-path`` changes the
  name). On a system without an executable called ``rsync`` a local copy
  fails with ``exec on 'rsync': No such file or directory`` (exit 14).
  All local tests below therefore put openrsync on ``PATH`` under the
  name ``rsync`` and called GNU rsync by absolute path.

The kernel invocation
=====================

The three trace runs (bash, oksh and discovery) each record one
``rsync`` call during ``make headers_install``, executed through
``sh -c``. The trace writer escapes a backslash as two characters; the
real command is:

.. code-block:: sh

   set -e; echo '  INSTALL /work/dest/usr/include'; mkdir -p /work/dest/usr; \
   rsync -mrl --include='*/' --include='*\.h' --exclude='*' \
       usr/include /work/dest/usr

.. list-table::
   :header-rows: 1
   :widths: 25 75

   * - Argument
     - Meaning and effect on this tree
   * - ``-m`` (``--prune-empty-dirs``)
     - Do not create directories that contain no transferred file. The
       7.3.6 x86_64 tree has no such directories, so it changes nothing
       here.
   * - ``-r`` (``--recursive``)
     - Descend into directories.
   * - ``-l`` (``--links``)
     - Copy symlinks as symlinks. The tree has no symlinks.
   * - ``--include='*/'``
     - Include every directory so the walk continues.
   * - ``--include='*\.h'``
     - Include files ending in ``.h``. The backslash escapes the dot.
   * - ``--exclude='*'``
     - Exclude everything else (``Makefile``, ``headers_check.pl``,
       ``.gitignore`` and the ``.*.h.cmd`` files).
   * - ``usr/include``
     - Source, relative, no trailing slash. The result is
       ``DEST/include/...``.
   * - ``/work/dest/usr``
     - Destination directory, created beforehand.

Not used: ``-p``, ``-t``, ``-o``, ``-g``, ``-v``, ``-z``, ``--delete``.
Consequently modes follow the umask, mtimes are the copy time, and stale
files in the destination are neither removed nor touched.

Stale files were checked with a pre-populated destination (an old
``linux/errno.h``, an extra mode-600 ``linux/stale.h`` and an extra
``staledir/x.h``). GNU rsync keeps the extra files and overwrites the
content of ``errno.h``.

openrsync
=========

Sources
-------

The portable repository (131 tracked files, about 21,700 lines of C
outside ``compats.c``, plus a 5,900-line ``compats.c`` of portability
fallbacks) is a superset of OpenBSD's in-tree ``usr.bin/rsync`` (about
9,900 lines, version string ``0.1``). The portable repository has
absorbed a large amount of code from Apple's openrsync fork since the
last tagged release. The OpenBSD copy is smaller and has not absorbed
that code.

openrsync license
-----------------

``LICENSE.md`` is ISC (copyright Kristaps Dzonsons). GitHub reports ISC.
Every tracked file was classified by its header.

.. list-table::
   :header-rows: 1
   :widths: 32 20 48

   * - Files
     - License
     - Notes
   * - First-party ``*.c``, ``*.h``, ``openrsync.1``, ``rsync.5``,
       ``rsyncd.5``, ``configure`` (33 files with an ISC permission
       notice)
     - ISC
     - Authors include Kristaps Dzonsons, Klara, Inc. and OpenBSD
       developers. ``configure`` is ``oconfigure``, a hand-written
       portable shell script under ISC. It is not an Autoconf script, so
       the Autoconf-exception entries in the license policy do not apply.
   * - ``misc.c``, ``mkpath.c``, ``strmode.c``
     - BSD-3-Clause
     - University of California notice.
   * - ``compat_humanize_number.c``, ``compat_humanize_number.h``
     - BSD-2-Clause, BSD-3-Clause
     - SPDX lines present.
   * - ``md4.c``, ``md4.h``
     - Public domain, with a fallback permissive grant
     - Solar Designer's implementation. Needed for the protocol-27
       checksum.
   * - ``compat_sbuf.c``, ``charclass.h``, ``regress/cunit/*.c``
     - Public domain
     -
   * - ``regress/functional/mksparse.c``
     - BSD-2-Clause
     - SPDX line present. Test helper, not shipped.
   * - 86 other files (test scripts, ``Makefile``, ``README.md``)
     - No header
     - Covered by ``LICENSE.md``. Not shipped, except ``Makefile`` for
       building.
   * - ``compats.c`` (``#if !HAVE_xxx`` fallbacks)
     - ISC, BSD-2/3-Clause, public domain, and **BSD 4-clause**
     - See the condition below.

Findings:

* No GPL, LGPL or AGPL code. The words "GPL" and "GNU" occur only in
  comments (for example "Use the same that GPL rsync uses" next to the
  block-size constant, and in the manual pages) and in portability
  checks.
* **Condition.** ``compats.c`` contains a Blowfish implementation
  (copyright Niels Provos) with a BSD 4-clause license that requires
  advertising acknowledgements. Its guard is ``#if !HAVE_BLOWFISH``.
  ``./configure`` sets ``HAVE_BLOWFISH=0`` on both glibc and musl, so the
  code is compiled into ``compats.o`` on Linux. Neither the Blowfish
  functions nor ``crypt_newhash`` (which depends on them) are referenced
  by any product source file; the only references are in ``tests.c``,
  the ``configure`` probe sources. Conditions for ``PASS``: delete the
  ``HAVE_BLOWFISH`` and ``HAVE_CRYPT_NEWHASH`` blocks from ``compats.c``
  before building, and record that in the package recipe.
* The other compatibility blocks are used only when the platform lacks a
  function. On glibc the build used none that matter (``HAVE_FTS=1``,
  ``HAVE_ARC4RANDOM=1``). On musl, ``HAVE_FTS`` is 0 and the program
  includes ``<fts.h>``, so the external library ``musl-fts``
  (BSD-3-Clause, as reported by its Alpine package) is required, along
  with ``./configure LDFLAGS=-lfts``.
* Runtime dependencies: libc, zlib (Zlib license), libm. On glibc Linux
  with kernel headers present, ``configure`` enables a seccomp filter
  (``HAVE_SECCOMP_FILTER=1``). The musl build here reported it disabled.
* OpenBSD in-tree copy: 25 ISC files, 2 BSD-licensed files and
  ``charclass.h`` (public domain); ``Makefile`` and ``version.h`` carry
  no header. It links LibreSSL's ``libcrypto`` for MD4, which does not
  exist on Curve; it would need the portable repository's ``md4.c`` and
  the compatibility code. It was not built.

Verdict: **PASS-with-conditions**. Remove the Blowfish and
``crypt_newhash`` blocks. Add ``Zlib`` (a permitted license) and, on
musl, ``BSD-3-Clause`` (``musl-fts``) to the package's recorded
dependency licenses.

Maintenance
-----------

* The portable repository's default branch is at
  ``8235c68f11b4fad5e24849a01d04ea153c29ee28``. There have been 231
  commits since the last tag (``VERSION_0_5_0``), 80 since the snapshot
  that Gentoo, FreeBSD ports and Nix package (``a257c0f``) and 70 since
  the snapshot that Alpine and Nix package (``48070e6``, identified from
  the snapshot date in the package version). Most recent commits are
  merges of features from Apple's fork, made by the principal maintainer.
  A long period with very few commits preceded them.
* There are no GitHub releases and no tag after ``VERSION_0_5_0``.
  Distributions package arbitrary snapshots.
* Eight issues were open at audit time. Issue 51 (and issue 38)
  report the abort described under `openrsync defects found`_. Issue 34
  reports an out-of-bounds read in ``downloader.c``.
* OpenBSD's in-tree copy receives small maintenance commits from OpenBSD
  developers (about 212 commits touch the path in total). It is
  functionally frozen at a small option set.
* Packaged in: Alpine edge, AUR (``openrsync-git``), FreeBSD ports,
  Gentoo, Guix, Nix, pkgsrc and Slackware (via Repology).

Language and bootstrap cost
---------------------------

C99-era C with POSIX ``*at`` calls, ``fts``, zlib and, on Linux, seccomp.
It compiled with 4 warnings under ``-Wall`` (two format-string
mismatches and one ``void *`` dereference in ``fmap.c``, one
possibly-uninitialised variable in ``uploader.c``). Under ADR 0002 it can
be built early; it does not need Rust. The official build requires BSD
make; Curve would need its own build script, which was demonstrated here
as a 30-file compile and link loop. The binary is about 850 kB
(dynamic, glibc) or 1.1 MB (static, musl).

Kernel ``headers_install`` result
---------------------------------

.. list-table::
   :header-rows: 1
   :widths: 40 60

   * - Test
     - Result
   * - Exact logged command, ``-mrl ...``
     - Exit 1, ``invalid option -- 'm'``, usage text, nothing copied.
   * - Same command without ``-m`` (``-rl ...``), default umask 022
     - Identical to GNU rsync: 1025 files and 55 directories, same
       paths, contents, modes, owners. Both leave mtimes at the copy time
       (the touched ``errno.h`` is not given its old mtime by either).
       The 55 directories include the ``usr`` destination directory.
   * - Same, destination pre-populated with stale files (an old
       ``linux/errno.h``, a mode-600 ``linux/stale.h`` and
       ``staledir/x.h``)
     - Identical to GNU rsync: stale files kept untouched, ``errno.h``
       content replaced. No deletion in either tool (the call has no
       ``--delete``).
   * - Same, umask 077
     - **Differs.** GNU rsync creates files with mode 600. openrsync
       creates them with the source mode (644). See `openrsync defects
       found`_.
   * - Synthetic extra directory containing only non-``.h`` files
     - Differs without ``-m``: openrsync creates the empty directory, GNU
       rsync with ``-m`` does not. The 7.3.6 x86_64 tree has none.
   * - Run in ``curve/base:phase0`` (no GNU rsync present), openrsync
       installed as ``rsync``
     - Same identical result as above, compared with a manifest saved
       from the GNU rsync run.
   * - Run in ``curve/base:phase0`` with openrsync called by absolute path
       and no ``rsync`` on ``PATH``
     - Exit 14, ``exec on 'rsync': No such file or directory``.
   * - musl build (Alpine, static), openrsync installed as ``rsync``
     - Same call without ``-m`` copies 1025 files into 56 directories
       (including the destination root), exit 0.

Result: the kernel command does not work unmodified. ``-m`` is missing in
both the portable repository and the OpenBSD copy (checked from the
option tables; neither contains ``prune`` anywhere). Dropping ``-m`` is
sufficient for this tree.

General rsync compatibility
---------------------------

The test matrix ran 42 local scenarios (flags from the task list plus
others). Results at the repository tip, built as described above: 29
identical to GNU rsync, 7 different, 6 rejected or failed. The 7
differences are one behaviour (the mode handling above) in 5 cases, the
hard-link defect in 1 case and ``--compare-dest`` handling in 1 case.

.. list-table::
   :header-rows: 1
   :widths: 22 14 14 50

   * - Option
     - Repository tip
     - OpenBSD in-tree
     - Observation
   * - ``-a``, ``-v``, ``-r``, ``-l``, ``-p``, ``-t``, ``-g``, ``-o``,
       ``-D``
     - Yes
     - Yes (``-D``, ``-g``, ``-o``, ``-p``, ``-r``, ``-t``, ``-l``)
     - Local results identical to GNU rsync for ``-a``, ``-rlpt``,
       ``-rltgo``, ``-rltD``. The setuid and umask differences apply to
       ``-r``, ``-rl``, ``-rlt`` without ``-p``.
   * - ``-z``
     - Yes
     - Yes
     - Pushing with ``-avz`` to a GNU rsync server over ssh produced an
       identical tree.
   * - ``-H``
     - Accepted
     - No
     - **Receiver defect**: with openrsync as the receiver only one member
       of each hard-link set is created; the others are silently missing.
       Pushing to a GNU rsync receiver with ``-H`` is correct.
   * - ``-A``, ``-X``
     - No
     - No
     - ``invalid option``. These need protocol 30 or later.
   * - ``--delete``
     - Yes, plus ``--delete-before``, ``--delete-during``,
       ``--delete-after``, ``--delete-delay``, ``--delete-excluded``
     - ``--delete`` only
     - Identical to GNU rsync, including with ``--exclude``.
   * - ``--exclude``, ``--include``
     - Yes, with ``--exclude-from`` and ``--include-from``
     - Yes
     - Identical, including the kernel pattern ``'*\.h'``.
   * - ``--filter`` (``-f``)
     - Yes
     - No
     - Identical for the rules tested.
   * - ``--partial``, ``--progress``
     - Yes
     - No
     - Identical result trees.
   * - ``--inplace``
     - No
     - No
     - ``unrecognized option``.
   * - ``--checksum`` (``-c``)
     - Accepted, broken
     - No
     - Every file fails with ``hash_file_by_path: Success`` and the
       transfer exits 23. The condition that tests the result of
       ``hash_file_by_path`` in ``flist.c`` is inverted. Changing ``if
       (rc)`` to ``if (!rc)`` made ``-ac`` match GNU rsync. The project's
       own Makefile lists its checksum test as not working.
   * - ``--dry-run`` (``-n``)
     - Yes
     - Yes
     - Identical (destination untouched, including with ``--delete``).
   * - ``-e`` / ``--rsh``, ``--rsync-path``
     - Yes
     - Yes
     - Used by all ssh tests below.
   * - ``-m`` (``--prune-empty-dirs``)
     - No
     - No
     - The option the kernel needs.
   * - ``-u``, ``--size-only``, ``--ignore-existing``, ``-S``,
       ``--numeric-ids``, ``-R``, ``--backup``/``--suffix``,
       ``--max-size``, ``-L``, ``-B`` with ``--no-whole-file``
     - Yes
     - Partly (``--size-only`` and ``--max-size`` only)
     - Identical result trees.
   * - ``--compare-dest``
     - Yes
     - Yes
     - Differs: openrsync also creates special files and symlinks that GNU
       rsync omits when a compare directory is given.

Remote and protocol behaviour. "Pull" means openrsync is the receiving
client; "push" means it is the sending client. The fixture had symlinks,
hard links, a FIFO, a sparse file and a 3 MB file. GNU rsync 3.5.2 was the
other end unless noted; "fix" means the tip plus the two experimental
patches described under `openrsync defects found`_.

.. list-table::
   :header-rows: 1
   :widths: 46 22 32

   * - Scenario (ssh to localhost)
     - Tip
     - Tip plus fix
   * - GNU client to GNU server (baseline)
     - Match
     - Match
   * - openrsync client pushes to GNU server (``-a``, ``-avz``,
       ``-aH --delete``)
     - Match
     - Match
   * - openrsync client pulls from GNU server
     - **Aborts**
     - Match
   * - GNU client pushes to openrsync server (``--rsync-path``)
     - Match
     - Match
   * - GNU client pulls from openrsync server
     - Match
     - Match
   * - openrsync client pushes to openrsync server
     - Match
     - Match
   * - openrsync client pulls from openrsync server
     - **Aborts**
     - Match

.. list-table::
   :header-rows: 1
   :widths: 46 22 32

   * - Scenario (rsync daemon on port 8730)
     - Tip
     - Tip plus fix
   * - openrsync pulls ``rsync://host:port/module/``
     - **Aborts** (same assertion)
     - Match
   * - openrsync pushes to ``rsync://``
     - **Aborts** (assertion in ``main.c``)
     - Aborts
   * - openrsync as the daemon (``--daemon``)
     - Not supported
     - Not supported
   * - ``host::module`` form
     - Default port only (no ``--port`` was given in the test, so the
       connection was refused; not retested)
     - Same

Protocol interoperability: openrsync implements rsync protocol 27 only
(``openrsync --version`` prints ``protocol version 27``). GNU rsync 3.5.2
downgrades to it. Interoperation works in both directions for the
receiving and sending roles on the server side, and for the sending role
on the client side. Features of later protocol versions (incremental
recursion, extended attributes, ACLs, newer checksum and compression
negotiation, ``--info`` and ``--stats`` details) are not available. The
client-side daemon mode is receive-only. There is no daemon server.

Conclusion on compatibility: openrsync is an rsync-protocol client and
ssh-server implementation with a subset CLI. It is not a drop-in
replacement for GNU rsync in general, and not for the kernel command as
logged, but it covers the common ``-a``, ``--delete``, filters and ssh
cases once the defects below are fixed.

openrsync defects found
-----------------------

.. list-table::
   :header-rows: 1
   :widths: 28 42 30

   * - Defect
     - Evidence
     - Estimated fix effort
   * - Receiver aborts at the end of every protocol-27 session where
       openrsync is the receiving client: ``io_write_buf_tagged_impl:
       Assertion `iotag == IT_DATA' failed``. Files and directories are
       created first; the process then dies with signal 6.
     - Reproduced against GNU rsync 3.5.2 and against openrsync as the
       server, over ssh and for daemon pull. Backtrace showed
       ``rsync_uploader_ack_complete`` writing a tagged ``IT_SUCCESS``
       message on a connection that is not multiplexed. Matches
       upstream issues 51 and 38. The older snapshot
       ``a257c0f`` did not abort. Intermediate snapshots either abort
       in ``downloader.c`` (``48070e6``) or send a ``--suffix`` argument
       that GNU rsync rejects (commits ``4d4f74e`` to ``b22b0b0``).
     - Small. Returning early from ``rsync_uploader_ack_complete`` when
       ``sess->mplex_writes`` is false (a two-line change, tested) made
       every pull scenario match.
   * - ``-c`` / ``--checksum`` fails for every file.
     - Inverted ``if (rc)`` after ``hash_file_by_path`` in ``flist.c``.
     - Trivial. One character, tested.
   * - ``-H`` as receiver creates only one name per hard-link set.
     - 3 names: one created, two absent. Reproduced against GNU rsync as
       the sender and openrsync as the sender; correct when GNU rsync is
       the receiver. Root cause not located.
     - Small to medium. Needs debugging in the receiver and uploader hard
       link handling.
   * - Files created without ``-p`` get the source's mode bits unmasked,
       including setuid and setgid. GNU rsync applies the umask and
       clears them.
     - Source mode 666 gives 666 (GNU: 644); 4755 gives 4755 (GNU: 755);
       umask 077 gives 644 for 644 files (GNU: 600). Directories are
       created 755.
     - Small. Mask the mode when ``-p`` is not given.
   * - Pushing to an ``rsync://`` daemon aborts on an assertion instead of
       reporting an error.
     - ``main.c`` asserts that a daemon transfer is a receive.
     - Medium to implement push over the daemon socket; trivial to
       replace the assertion by an error message.
   * - ``-m`` not implemented.
     - Option table.
     - Small to medium. A sender-side pass over the file list that drops
       directories without selected descendants.
   * - ``--inplace`` not implemented.
     - Option table.
     - Medium. Receiver write path and basis-file handling.
   * - No ``-A`` and ``-X``.
     - Option table. These features do not exist at protocol 27.
     - Large. Requires moving to protocol 30 or later: the new file-list
       encoding, variable-length integers, capability negotiation and
       multiplexing changes.
   * - No daemon server (``rsyncd`` role).
     - ``--daemon`` unrecognised.
     - Large. Configuration parser, module and authentication handling,
       privilege and chroot handling.
   * - Local mode requires an executable called ``rsync``.
     - Exit 14 without it.
     - Small. Install under that name, or make the default child path the
       program's own path.
   * - Blowfish BSD 4-clause code in ``compats.c``.
     - See `openrsync license`_.
     - Trivial. Delete two blocks.
   * - Sandbox on Linux is a seccomp filter only; the maintainer's own
       notes call a proper Linux sandbox "hard".
     - ``README.md`` and ``TODO.md``.
     - Medium to large (path restriction analogous to OpenBSD
       ``unveil``, for example with Landlock).

Gaps and the effort to close them
---------------------------------

Extending a fork is practical. The code base is small (about 22,000
lines excluding compatibility fallbacks), permissively licensed and
structured around the documented protocol. A fork that targets only what
Curve needs would carry:

* the Blowfish removal, the ``ack_complete`` guard, the ``-c`` fix, the
  mode masking and an error instead of the daemon-push assertion
  (hours each at most);
* ``-m`` (small) and the ``-H`` receiver fix (small to medium);
* optionally ``--inplace`` (medium).

``-A``, ``-X`` and a daemon server are large and are not needed for the
kernel or for common ssh use. Carrying a fork also means owning ongoing
merges from a repository that is still absorbing Apple's fork, and
re-running a differential test suite against a reference rsync (which
only a build or test container can contain, see the options below).

Which base to fork is a decision: the tip has the most features and the
open defects above; the older snapshot ``a257c0f`` did not abort on pull
in the one scenario checked, but lacks later options and its other
behaviours (including ``-H``) were not tested.

copia
=====

Sources
-------

``copia`` is a Rust crate and binary described as "a sovereign, pure-Rust
rsync replacement and distributed file-sync tool". Its commands are
``sync``, ``bisync``, ``verify``, ``serve``, ``hub-sync``, ``signature``,
``delta`` and ``patch``. The repository contains 101 tracked files,
about 11,000 lines of Rust in ``src/`` and ``src/bin/copia`` (including
inline tests), a 14,662-line generated ``src/generated_contracts.rs``,
proof files (``lean/``), contracts and a large ``docs/`` tree. ``CLAUDE.md`` and
``pmat`` configuration show it is developed with AI coding tools.

copia license
-------------

* ``LICENSE``: MIT, copyright Pragmatic AI Labs. ``Cargo.toml``:
  ``license = "MIT"``. There are no per-file SPDX lines and no
  third-party code in the repository, apart from crates.
* Vendored or bundled code: none in the repository. In the dependency
  graph, ``blake3`` ships C and assembly implementations (licensed
  ``CC0-1.0 OR Apache-2.0 OR Apache-2.0 WITH LLVM-exception``); the other
  crates are Rust only.
* Dependency analysis used ``cargo metadata --locked`` with the ``cli``
  feature (which builds the ``copia`` binary) from ``Cargo.lock``, then
  walked the resolved graph for normal and build dependencies only. The
  downloaded sources of 86 of the 87 packages (all but ``copia``) were
  scanned: license files mention GPL only inside the LLVM exception text,
  and source files mention it only in identifier names.

.. list-table::
   :header-rows: 1
   :widths: 8 42 50

   * - Crates
     - License expression (as in each crate's ``license`` field)
     - Permitted?
   * - 48
     - ``MIT OR Apache-2.0``
     - Yes.
   * - 20
     - ``MIT``
     - Yes. Includes ``copia`` itself, ``tokio``, ``tracing*``,
       ``bincode``, ``bytes``, ``mio``, ``provable-contracts-macros``.
   * - 7
     - ``MIT/Apache-2.0`` or ``Apache-2.0 OR MIT``
     - Yes.
   * - 3
     - ``Apache-2.0`` (``ciborium``, ``ciborium-io``, ``ciborium-ll``)
     - Yes.
   * - 2
     - ``Unlicense OR MIT`` (``aho-corasick``, ``memchr``)
     - Yes, under MIT.
   * - 2
     - ``BSD-2-Clause OR Apache-2.0 OR MIT`` (``zerocopy``,
       ``zerocopy-derive``)
     - Yes.
   * - 1
     - ``BSD-2-Clause`` (``arrayref``)
     - Yes.
   * - 1
     - ``Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT`` (``wasi``)
     - Yes.
   * - 1
     - ``CC0-1.0 OR Apache-2.0 OR Apache-2.0 WITH LLVM-exception``
       (``blake3``)
     - Yes, under Apache-2.0.
   * - 1
     - ``CC0-1.0 OR MIT-0 OR Apache-2.0`` (``constant_time_eq``)
     - Yes, under Apache-2.0.
   * - 1
     - ``(MIT OR Apache-2.0) AND Unicode-3.0`` (``unicode-ident``)
     - ``Unicode-3.0`` is not on the permitted list. It is a
       permissive license for the Unicode data tables. Needs a decision.

The 87 packages in the shipped graph include Windows-only crates
(``winapi*``, ``windows-*``) that are not compiled on Linux. The full
graph including dev dependencies has 145 packages. It adds
``r-efi`` (``MIT OR Apache-2.0 OR LGPL-2.1-or-later``, a Windows/UEFI
target crate, dual licensed with a permissive alternative) and
``criterion``, ``proptest``, ``rand`` and similar test tools. None of
those reach the binary.

Other notes:

* ``provable-contracts-macros`` and ``valuable`` ship without a license
  file in their packaged sources. Their ``license`` fields say MIT. A
  distribution should record the license from the registry metadata or
  upstream repository, because the crate archive carries no notice text.
* ``deny.toml`` in the repository allows ``MPL-2.0``, ``BSL-1.0``,
  ``OpenSSL`` and others that Curve's policy does not. It is
  configuration for the project's own CI and does not change the
  dependencies actually resolved.

Verdict: **PASS-with-conditions**. The condition is ``Unicode-3.0`` on
``unicode-ident``. That crate is a dependency of ``proc-macro2`` and
``syn``, which most Rust crates with derive macros pull in, so one ADR
that accepts ``Unicode-3.0`` for Rust crates would cover it. ADR 0002
states that Rust components use ``MIT OR Apache-2.0`` licenses, which
does not describe all 87 crates (``Apache-2.0`` only, ``BSD-2-Clause``,
``CC0-1.0`` and ``Unicode-3.0`` also appear).

Maintenance
-----------

* 101 commits, 99 by one author and 2 by a dependency bot. First
  release ``v0.1.0`` and eight versions published on crates.io up to
  ``0.3.0`` (about 21,800 total downloads at audit time). Nine commits
  since ``v0.3.0``, all dependency or CI bumps.
* Sixteen open issues and pull requests, including "EPIC sync correctness: defects in walk,
  checksum, delete safety and transports" and a rolling-checksum
  overflow that makes deltas degrade to literal data for block sizes of
  16 KiB or more.
* The project's own ``CHANGELOG.md`` for 0.3.0 states that "the SSH and
  hub transports are NOT covered by this release and are measurably
  wrong today" (symlinks and empty directories dropped on pull, symlinks
  to directories written as 0-byte files on push) and that
  ``copia verify`` should not be used to authorise deleting a source
  that was moved over ssh.
* Packaged by no distribution tracked by Repology.

Language and bootstrap cost
---------------------------

Rust (edition 2021, minimum ``rust-version = "1.75"``, pinned in
``rust-toolchain.toml`` to 1.93.0). ``cargo build --release --locked
--features cli`` took about 46 seconds on 8 CPUs in ``rust:1-alpine`` with
the toolchain already installed, and produces a 2.9 MB static PIE binary
on musl. It needs ``rustc``, ``cargo`` and the 87 crates (downloaded from
crates.io, or vendored). Under ADR 0002 it can only be built after the
Phase 5 toolchain, and a ``core`` package would need vendored crate
sources. The remote transport runs ``ssh``, then ``find -printf``, ``cat``,
``mv`` and ``touch`` on the remote host, so a remote host needs GNU-style
``find`` (``-printf``).

Kernel ``headers_install`` result
---------------------------------

.. list-table::
   :header-rows: 1
   :widths: 40 60

   * - Test
     - Result
   * - Exact logged command, ``copia -mrl --include ...``
     - Exit 2, ``unexpected argument '-m' found``. ``copia`` has no
       ``-m``, ``-l``, ``--include`` or rsync-style operands; the verbs
       are subcommands.
   * - Hand-translated command ``copia sync usr/include DEST/usr/include
       -r --exclude Makefile --exclude headers_check.pl --exclude
       .gitignore --exclude '.*.cmd'``
     - Same 1025 files and 55 directories as GNU rsync, same modes and
       contents, under umask 022. This replaces the include/exclude
       logic with an explicit list of non-header names; ``copia`` has no
       ``--include`` and no way to say "only ``*.h``".
   * - Same translated command, umask 077
     - Differs: copia keeps the source mode (644); GNU rsync gives 600.
   * - Same, destination pre-populated with a mode-600 ``errno.h``
     - Differs in mode: the file is replaced through a temporary file and
       ``rename``, so the new file has mode 644 rather than keeping 600.
   * - mtimes
     - Always preserved, unlike the logged rsync call.

Result: ``copia`` cannot run the kernel's command. A wrapper script would
have to parse rsync syntax and translate it, and the translation needs
knowledge of the tree's non-header names.

General rsync compatibility
---------------------------

.. list-table::
   :header-rows: 1
   :widths: 24 76

   * - Option or feature
     - ``copia`` status
   * - ``-a``, ``-z``, ``-g``, ``-o``, ``-D``, ``-H``, ``-A``, ``-X``,
       ``--include``, ``--filter``, ``--partial``, ``--progress``,
       ``--inplace``, ``--checksum``, ``-e``
     - Not present. ``-e`` is not available because ``ssh`` is hard-coded.
       Writes are always done through a ``.copia-tmp`` file and
       ``rename``.
   * - ``-r``, ``-v``, ``-n`` (``--dry-run``), ``--delete``,
       ``--exclude``
     - Present as ``copia sync -r -v -n --delete --exclude``. Excludes are
       gitignore-style globs, not rsync patterns.
   * - ``-l``, ``-p``, ``-t``
     - Local sync keeps symlinks, mode (except the setuid bit) and
       mtime.
   * - Differences found (local, ``sync -r``)
     - Setuid bit dropped; ownership not preserved; FIFOs fail with
       "1 file(s) failed to transfer" (exit 1); ``--delete`` removes files
       but leaves emptied directories behind; quick check is by size and
       mtime only, so a same-size, same-mtime content change is not
       transferred (GNU rsync without ``-c`` behaves the same, but
       ``copia`` has no ``-c``).
   * - Remote transfer over ssh
     - Works for plain files and directories. Known defects reproduced:
       symlinks become regular files; a dangling symlink makes the
       transfer fail (exit 1); empty directories are not created; hard
       links become separate files; a FIFO in the source tree makes the
       transfer hang (timeout reached with no progress). The project's own
       changelog documents the symlink and empty-directory defects.
   * - ``rsync://`` daemon
     - Not supported. ``copia sync rsync://...`` is not recognised as a
       daemon address; the command fails (exit 1).
   * - Wire protocol
     - None shared with rsync. ``copia`` uses BLAKE3 and its own framed
       CBOR protocol (``copia serve``). It cannot talk to stock rsync in
       either direction, and stock rsync given ``--rsync-path`` ``copia``
       fails (``unexpected argument '--server' found``).
   * - Delta algorithm
     - Rolling checksum with BLAKE3. For a local copy the whole file is
       transferred (as GNU rsync does by default). A remote block size
       option prints "not yet implemented for remote transfers".

Conclusion: ``copia`` is a separate sync tool with an rsync-inspired
engine, not an rsync replacement. The local-copy mode resembles
``rsync -rlpt`` only in simple cases.

Gaps and the effort to close them
---------------------------------

Making ``copia`` a drop-in rsync would mean adding the rsync wire
protocol (file-list encoding, multiplexed I/O, MD4 or MD5 strong sums,
rsync's rolling checksum, daemon handshake), the full CLI (about 40
options), metadata handling for ownership, devices, hard links, ACLs and
extended attributes, and fixing the transport defects above. The
repository's design (BLAKE3 as the sole content oracle, atomic temp-file
delivery, mtime preserved always, ``bisync`` and ``hub``) is built around
different semantics. This is effectively a rewrite, larger than
extending openrsync, and it would add the Rust toolchain dependency and
the license condition above. Extending ``copia`` for the kernel use case
alone is not worthwhile, because the translation cannot express "include
only ``*.h``".

Comparison
==========

.. list-table::
   :header-rows: 1
   :widths: 30 35 35

   * - Criterion
     - openrsync
     - copia
   * - License
     - PASS-with-conditions (remove BSD 4-clause Blowfish)
     - PASS-with-conditions (``Unicode-3.0``)
   * - Language, earliest build point
     - C, before Phase 5
     - Rust, after Phase 5
   * - Runs the logged kernel command
     - No (``-m``); yes without ``-m``
     - No; yes with a translated command
   * - Same tree as rsync on this input
     - Yes (umask 022)
     - Yes (umask 022)
   * - Local copy
     - Mostly rsync-compatible
     - Own semantics
   * - ssh remote
     - Interoperates with stock rsync, protocol 27, pull aborts at tip
     - Own protocol, known defects
   * - Daemon
     - Client pull only
     - None
   * - Interoperates with stock rsync
     - Yes, protocol 27
     - No
   * - Maintenance
     - Active, single maintainer, no releases
     - Active, single author, young, unpackaged
   * - Effort to reach a usable ``rsync``
     - Small to medium patch set
     - Rewrite

Options that need a decision
============================

The kernel need and the "users expect an ``rsync`` command in ``core``"
need can be decided separately.

Kernel ``headers_install``
--------------------------

.. list-table::
   :header-rows: 1
   :widths: 6 34 30 30

   * - Option
     - What it involves
     - Advantage
     - Cost or risk
   * - K1
     - Add GNU rsync to ``curve/kernel-build`` through a new ADR that
       supersedes or amends ADR 0005. It stays out of the rootfs. This
       is the route already noted in the GNU flags audit.
     - No new code; exact behaviour.
     - A further GPL-3.0-or-later exception in
       ``docs/license-policy.rst`` for a build-time tool.
   * - K2
     - A small ``rsync`` wrapper script in ``curve/kernel-build`` that
       accepts exactly the logged argument pattern and refuses anything
       else. The 7.3.6 x86_64 tree was copied with a POSIX shell loop
       (``find -name '*.h'``, ``mkdir -p``, ``cp``) and matched the GNU
       rsync manifest on every file, path and mode (directory sizes
       aside, which the file system decides).
     - 0BSD code written from the logged invocation only; no new license
       exception; no external dependency.
     - Must track kernel changes to the command. Unknown arguments must
       fail loudly rather than be ignored.
   * - K3
     - Install a patched openrsync (without ``-m`` support or with it) as
       ``rsync`` in ``curve/kernel-build``.
     - Exercises the future ``core`` ``rsync``.
     - Needs the patches above; local mode works only if the binary is
       named ``rsync``.
   * - K4
     - Produce the headers once, in a container that has rsync, and
       ship the result as a tarball.
     - No change to the build container.
     - Requires a container that has rsync anyway; adds a binary
       artefact to maintain.

``copia`` is not an option here: it cannot run the logged command.

An ``rsync`` command in ``core``
--------------------------------

.. list-table::
   :header-rows: 1
   :widths: 6 34 30 30

   * - Option
     - What it involves
     - Advantage
     - Cost or risk
   * - R1
     - Adopt openrsync as a ``core`` package named ``rsync`` (or
       ``openrsync`` with an ``rsync`` link), as a Curve-maintained fork
       carrying the patches listed in `openrsync defects found`_.
       Needs a component name (a human decision), a base revision, a
       differential test suite in the repository, and a statement that
       only protocol 27 is supported.
     - Permissive, C, small, early-buildable; interoperates with stock
       rsync for push, ssh serve and daemon pull.
     - Not a full replacement. Several defects at the tip; upstream
       has no release process.
   * - R2
     - Offer GNU rsync in the opt-in ``extra`` repository (ADR 0019) as
       recipes only, and ship no ``rsync`` in ``core``.
     - Complete rsync for users who accept copyleft.
     - No ``rsync`` in ``core``.
   * - R3
     - Do nothing now. Revisit when the base is stable.
     - No fork maintenance.
     - No ``rsync`` for users or for any tool that calls it.
   * - R4
     - Adopt copia.
     - None found.
     - Not rsync-compatible (see above); not recommended.
   * - R5
     - Write a new clean-room rsync. openrsync's ``rsync.5`` and
       ``rsyncd.5`` document the protocol under ISC, which would serve as
       the specification.
     - Full control.
     - Largest effort; protocol 27 first, then 30 or later.

Observations to inform the decision
-----------------------------------

* The kernel only needs a one-way, local recursive copy of ``*.h`` files.
  Options K1 and K2 solve that without choosing an ``rsync`` for users.
* openrsync is the only candidate that can plausibly serve as ``rsync`` for
  users. It needs fixes before it can be shipped; copia does not qualify.
* Whichever option is chosen, new components need a human-chosen name,
  and an ADR is required for K1 and for any new license exception, as
  well as for ``Unicode-3.0`` if any Rust component is to be shipped.
* Any adopted openrsync package must record the removal of the BSD
  4-clause Blowfish block, as ``docs/license-policy.rst`` requires for
  optional parts with different licenses.

Reproduction notes
==================

Procedure, without scratch paths:

#. Build openrsync (tip) in ``curve/base:phase0``: run ``./configure``,
   compile every ``*.c`` except ``tests.c`` with ``-include config.h``,
   link with ``-lm -lz``.
#. Build copia in ``rust:1-alpine`` with ``cargo build --release
   --locked --features cli``.
#. In a derived Arch Linux image with ``rsync``, ``openssh`` and
   ``make`` installed, run ``make headers ARCH=x86_64`` on the Linux
   7.3.6 source to get ``usr/include``.
#. For each scenario, run GNU rsync (absolute path) and the candidate
   (installed as ``rsync`` first on ``PATH``), then compare manifests.
#. For remote tests start ``sshd`` and ``rsync --daemon`` on loopback
   inside the same container.
