.. SPDX-License-Identifier: 0BSD

=========================
repoc: detailed design
=========================

:Status: Phase 4 design record (W4).
:Applies to: ``repoc`` and ``repoc-key`` (C99, 0BSD).
:Decisions in force: ADR 0002, 0004, 0009, 0019, 0020, 0027, 0029, 0030, 0031,
   0032, 0033, 0034, 0039.
:Implemented by: work items W5 (core), W6 (build driver), W7 (repository index
   and checks), W8 (client).

.. contents::
   :local:
   :depth: 2

Purpose and reading guide
=========================

This document describes the original design of Curve's package manager.
It covers the command line, package formats, license checks, build sandbox,
signatures and transactions. The `Phase 4 report
<../audit/phase4-verification.rst>`_ records what was implemented and
tested. The `Open questions`_ reflect the design stage.

Source tags
   Every format detail names where it comes from, so that the clean-room record
   (ADR 0029, ``docs/license-policy.rst``) can be checked.

   ``[P:n]``
      Permissively licensed code: the Arch Linux ALPM Rust crates (code
      Apache-2.0 OR MIT), at git commit ``64e2b20f33375b27a19ba7dc371a57c39c813f2c``.
      ``n`` is a reference in `Permissive code consulted`_. Only the ``.rs``
      files were read, never the ``.md`` specification texts.
   ``[B:n]``
      Black-box inspection of real Arch Linux packages, databases and tool
      behavior. ``n`` is a probe in `Black-box probes`_.
   ``[F]``
      A fresh decision of this design. It is not taken from any reference, and
      the reason is given next to it.

   A detail with two tags was found twice independently. A detail with ``[B]``
   only was observed but is not documented by any permissive source.

Naming
   Labels such as P1 refer to `Naming decisions`_. Names derived from
   existing conventions, such as ``repoc.conf`` from ``pacman.conf``,
   appear under `Names taken by analogy`_.

Notation
   ``MUST`` and ``MUST NOT`` mark rules that tests check. Paths are relative to
   the root that ``repoc`` operates on unless they start with ``/``. ``NUL`` is
   the byte 0.

Requirements and where they are met
-----------------------------------

The requirements R1 to R16 are those collected in the Phase 4 research.

.. list-table::
   :header-rows: 1
   :widths: 8 52 40

   * - Req.
     - Requirement
     - Section
   * - R1
     - ``.pkg.tar.zst`` packages in the pacman layout, written with libarchive
     - `Package format`_
   * - R2
     - Root ownership (or the stated owner) from metadata, no fakeroot
     - `Ownership without fakeroot`_
   * - R3
     - Recipes resemble PKGBUILDs, POSIX ``sh`` only, tested against oksh
     - `Recipe format`_
   * - R4
     - One SPDX license expression per package
     - `License engine`_, `Package format`_
   * - R5
     - ``core`` closure is permissive and contains no ``extra`` package
     - `Closure walk`_
   * - R6
     - License allow-list enforced at install
     - `Allow-list and acceptance`_
   * - R7, R8
     - ``core`` default; ``extra`` (and ``rev``) recipes only
     - `Repositories and databases`_, `Client operations`_
   * - R9
     - Base packages built without optional copyleft libraries
     - `Soname scan`_, `Closure walk`_
   * - R10
     - Notices ship with the programs they cover (ADR 0014, 0026, 0039)
     - `Package checks`_
   * - R11
     - ``LC_ALL=C.UTF-8`` in build environments (ADR 0027)
     - `Build environment`_
   * - R12
     - No ``autoreconf`` (ADR 0006, 0011)
     - `Build phases`_
   * - R13
     - 0BSD, clean-room
     - `Evidence and clean-room record`_
   * - R14
     - Builds run in a rootless container during bootstrap
     - `Build sandbox`_
   * - R15
     - Signatures (ADR 0032)
     - `Signatures and keys`_
   * - R16
     - Installed-system database, ownership, conflicts, upgrades, removal,
       backup files, scriptlets
     - `Local database`_, `Client operations`_

Evidence and clean-room record
==============================

What was read
-------------

* **No GPL, LGPL or GFDL source or documentation text was read.** That covers
  pacman, libalpm, makepkg, fakeroot, dpkg and rpm, their manual pages, and the
  ``--help`` text beyond option names. pacman, ``makepkg``, ``repo-add``,
  ``pacman-key`` and ``vercmp`` were run as black boxes in a container, which
  ADR 0029 item 5 allows for test oracles. They are not shipped.
* The CC-BY-SA-4.0 ALPM specification texts were not needed and were not
  copied. The note is written in its own words.
* Permissive code was read as listed below. The Rust sources carry, in one
  comment, the address of a GPL source file that they mirror. That address was
  not followed.
* Nothing is borrowed at this stage. When W5 to W8 borrow code, each borrowed
  file keeps its notice and is added to the table below (ADR 0029 item 2).

Permissive code consulted
-------------------------

.. list-table::
   :header-rows: 1
   :widths: 8 40 52

   * - Ref.
     - File (under the ALPM workspace)
     - Used for
   * - P:1
     - ``alpm-types/src/version/comparison.rs`` (segment iterator and
       ``Ord for PackageVersion``)
     - The package version comparison algorithm and its edge cases.
   * - P:2
     - ``alpm-types/src/version/pkg_generic.rs``, ``base.rs``,
       ``pkg_full.rs``
     - Shape of ``[epoch:]pkgver[-pkgrel]``, character rules, ``pkgrel``
       with an optional minor part, ordering of epoch, ``pkgver``,
       ``pkgrel``.
   * - P:3
     - ``alpm-types/src/relation/soname.rs``
     - Soname relation forms (``name.so=version-bits`` and the unversioned
       form).
   * - P:4
     - ``alpm-soname/src/lookup.rs``
     - How dependencies and provisions are derived from ``DT_NEEDED`` and
       the package's own metadata.
   * - P:5
     - ``alpm-repo-db/src/desc/parser.rs`` and ``v1.rs``
       (``SectionKeyword``)
     - The set of ``%SECTION%`` names of a repository ``desc``, the rule that a
       section occurs once and is not empty.
   * - P:6
     - ``alpm-db/src/files/`` (``%FILES%`` schema)
     - The ``files`` entry of the local and the file databases.
   * - P:7
     - ``alpm-mtree/src/parser.rs`` and ``path_decoder.rs``
     - The mtree keywords that a package ``.MTREE`` may use and the path
       decoding rules.
   * - P:8
     - ``alpm-pkginfo/src/package_info/v2.rs`` and
       ``alpm-types/src/pkg.rs``
     - The ``xdata`` mechanism and its required ``pkgtype`` entry; the fact
       that the crate rejects unknown top-level ``.PKGINFO`` keys.
   * - P:9
     - ``alpm-buildinfo/src/build_info/v2.rs``
     - The field set of ``.BUILDINFO`` format 2.
   * - P:10
     - ``alpm-types/src/name.rs``
     - The character rules for package names and for shared object names.

Black-box probes
----------------

The probes ran in rootless Podman, one container per job, with
``--cpus=8 --memory=12g --memory-swap=12g``, ``nice -n 19`` and containers
named ``curve-p4-w4-*``, removed with ``--rm``. Packages and databases were
taken from a container image that holds an Arch Linux userland
(``curve-rsync/arch-ref:1``). Their SHA-256 sums were recorded (see
`Probe inputs`_). No program of the Curve images was run on the host.

.. list-table::
   :header-rows: 1
   :widths: 8 92

   * - Probe
     - What was observed
   * - B:1
     - The ``.PKGINFO``, ``.BUILDINFO`` and ``.MTREE`` of 24 real packages
       (``bc``, ``bison``, ``diffutils``, ``flex``, ``gcc``, ``openssh``,
       ``openssl``, ``perl``, ``python``, ``rsync``, ``zlib`` and others): key
       names, key order, repeated keys, ``xdata``, ``size`` semantics, soname
       relations, ``custom:`` and ``LicenseRef-`` license values.
   * - B:2
     - The real ``core`` and ``extra`` sync databases: gzip-compressed tar,
       one directory per package holding only ``desc``, 15,598 entries and
       the exact set and order of ``%SECTION%`` names; license expressions
       with ``AND``, ``OR``, ``WITH`` in the field (730 distinct values, 248 of
       them with an operator);
       relation operators in use; soname relations in ``depends`` and
       ``provides``; absence of ``files`` in the sync databases.
   * - B:3
     - The local database of the image: ``ALPM_DB_VERSION`` (``9``), the
       directory name ``name-version``, the files ``desc``, ``files``,
       ``mtree`` (gzip) and ``install``, the sections of the local ``desc``,
       the ``%BACKUP%`` entries (path, TAB, hash), ``%REASON%``,
       ``%VALIDATION%``, ``%XDATA%``, and a real ``install`` scriptlet.
   * - B:4
     - ``makepkg`` on a probe recipe with every metadata variable and a split
       package: the ``.PKGINFO`` field order and key names (``group``,
       ``conflict``, ``depend``, ``optdepend``), ``size`` as the sum of
       regular file sizes, the entry order of the archive (``.BUILDINFO``,
       ``.INSTALL``, ``.MTREE``, ``.PKGINFO``, then data, directories with a
       trailing ``/``), the ``.MTREE`` produced, the ``.INSTALL`` entry, and
       that two builds with the same ``SOURCE_DATE_EPOCH`` give byte-identical
       packages. With a non-ASCII file name under the ``C`` locale, ``bsdtar``
       reported that it could not translate the path to UTF-8.
   * - B:5
     - ``repo-add`` on the probe packages: the ``desc`` section order, the
       separate ``files`` database, the ``%FILES%`` section, the symbolic
       links ``name.db`` and ``name.files``.
   * - B:6
     - ``pacman -U`` and ``-R`` of the probe packages into an empty root:
       scriptlet function names and arguments, working directory ``/`` and a
       ``chroot`` into the root, a failing ``post_install`` (reported, the
       package stays installed), a modified backup file saved with the
       suffix ``.pacsave`` on removal, the local database written, the
       ``%VALIDATION%`` value ``none`` for an unsigned file.
   * - B:7
     - ``vercmp`` over about forty version pairs (listed in `Version
       comparison`_).
   * - B:8
     - A package assembled by hand with ``bsdtar`` from an mtree file: pacman
       accepts unknown ``.PKGINFO`` keys, an arbitrary string as a license, a
       missing ``.MTREE`` and ``.BUILDINFO``, and stores every ``xdata`` entry
       in the local database. It rejects entry names that start with ``./``
       ("missing package metadata").
   * - B:9
     - Which bytes the mtree writer of libarchive escapes in a path (octal
       ``\ooo``): bytes below 0x20, space, ``#``, ``*``, ``=``, ``?``, ``[``,
       ``\``, 0x7F and every byte of 0x80 or above.
   * - B:10
     - ``bsdtar`` 3.8.11 in the Phase 3 image: ``--options
       zstd:compression-level=N`` and ``zstd:threads=N`` are accepted, an
       unknown option is refused, and two archives built from the same mtree
       file are byte-identical, also between one and four threads.
   * - B:11
     - A recipe evaluation harness (a small ``sh`` file that sources a recipe
       and prints variables as NUL-separated records) run with oksh as
       ``/bin/sh`` in the ``phase4-shadow`` image: multi-line string variables,
       quoting, and function detection with ``command -v`` work.
   * - B:12
     - The option names (not the texts) printed by ``pacman`` for each
       operation, by ``makepkg``, ``repo-add`` and ``pacman-key``.
   * - B:13
     - SPDX License List data, version string ``4103e93``, 745 identifiers
       and 86 exceptions: ``Caldera`` and ``Caldera-no-preamble``,
       ``BSD-1-Clause``, ``HPND`` and ``curl`` exist; there is no identifier
       for the Lucent awk notice.
   * - B:14
     - The configuration files of the Arch container: the section and key
       names of ``pacman.conf`` and the variable names of ``makepkg.conf``
       (names only).
   * - B:15
     - ``pacman -T`` with relations against an installed package that
       provides ``sh`` without a version: ``sh`` is satisfied, ``sh>=1`` and
       ``sh=5`` are not; the status is 127 when a relation is not satisfied
       and 0 when all are.
   * - B:16
     - The file list of the ``archlinux-keyring`` package (``pacman -Ql``):
       the directory ``usr/share/pacman/keyrings`` holding ``archlinux.gpg``,
       ``archlinux-trusted`` and ``archlinux-revoked``.
   * - B:17
     - ``podman run --help`` for podman 6.2.0: the flags ``--cidfile``, ``--cpus``,
       ``--memory-swap``, ``--pids-limit``, ``--timeout``, ``--tz``, ``--umask``,
       ``--hostname``, ``--no-hosts``, ``--pull``, ``--security-opt``, ``--tmpfs``,
       ``--userns``, ``--workdir``, ``--network`` and ``--rm`` exist.

Probe inputs
~~~~~~~~~~~~

.. list-table::
   :header-rows: 1
   :widths: 40 60

   * - File
     - SHA-256
   * - ``core.db``
     - ``fa5055f6b4ae28e93769758155148be13478e8c5f18c6260019e6aa62b8cec3b``
   * - ``extra.db``
     - ``39f6c8ecf4f154b91244d532986ed35f5bf8345ef6b0f8590613cd8816ecc84f``
   * - ``licenses.json`` (SPDX, B:13)
     - recorded with the probe files

The Arch packages, the databases and the probe scripts are kept with the
Phase 4 research files, with a ``SHA256SUMS`` file for each set. Tool versions:
pacman 7.1.0 with libalpm 16.0.1, ``makepkg`` 7.1.0, ``fakeroot`` 1.37.2 and
2.1.4, ``zstd`` 1.5.7, ``bsdtar`` 3.8.11 with OpenSSL 3.5.2.

Overview
========

Programs
--------

``repoc``
   One program with operations. Client operations use pacman's letter
   operations (``-S``, ``-U``, ``-R``, ``-Q``, ``-F``, ``-D``, ``-T``) because
   those are the existing convention for this work [B:12]. Verification uses the
   check options that these operations already have, ``-Qk`` and ``-Dk``. The
   build operation is the separate command ``repoc-build``, which takes the role
   of ``makepkg``. The database updates are the separate commands ``repoc-add``
   and ``repoc-remove``, which take the roles of ``repo-add`` and ``repo-remove``
   [B:12]. Two additional commands handle license checks
   (``repoc-lint``) and build comparisons (``repoc-compare``). See P3 and P4.

``repoc-key``
   The key and signature tool of ADR 0032. Its options follow ``pacman-key``
   where the meaning is the same [B:12].

Both are C99, 0BSD, and share one library of modules that is also linked into
the test programs (`Module layout and sizes`_).

Data flow
---------

.. code-block:: text

   recipe directory                                 sources (https, file)
   (PKGBUILD, patches, .INSTALL)                        │ fetch, verify sha256
          │                                             ▼
          └──▶ [build driver, host] ──▶ [worker, in container: prepare, build,
                                          check, package, finalize] ──▶ package
                                                       │
   package (.pkg.tar.zst) ◀────────────────────────────┘
          │  license check, soname scan, notices
          ▼
   [database update] ──▶ <repo>.db.tar.zst, <repo>.files.tar.zst  (+ .sig files)
          │                         │ publish (core: packages; extra, rev: recipes)
          ▼                         ▼
   [client] sync ─▶ verify ─▶ resolve ─▶ policy ─▶ fetch ─▶ verify ─▶ extract ─▶ local database

Files and directories
---------------------

All paths are relative to the root that ``repoc`` operates on (``RootDir``,
default ``/``). The names follow the pacman layout by analogy
(`Names taken by analogy`_).

.. list-table::
   :header-rows: 1
   :widths: 38 62

   * - Path
     - Content
   * - ``etc/repoc.conf``
     - Main configuration (`Configuration file`_).
   * - ``etc/repoc.d/``
     - Mirror lists and local hooks directory (hooks are not in version 1).
   * - ``usr/share/repoc/license-policy.conf``
     - The license policy file (`Policy file`_), ``license-policy.conf`` (P8).
   * - ``usr/share/repoc/`` ``<keyring>``
     - Trusted public keys, installed by ``curve-keyring`` (ADR 0032). The
       directory layout of the keyring is pending (P6).
   * - ``var/lib/repoc/local/``
     - The local database (`Local database`_).
   * - ``var/lib/repoc/sync/``
     - Synchronized databases ``<repo>.db`` and ``<repo>.files`` and their
       signatures.
   * - ``var/lib/repoc/db.lck``
     - Lock file. Created with ``O_EXCL``, holds the process ID and the boot
       identifier, removed on exit [F].
   * - ``var/cache/repoc/pkg/``
     - Downloaded and built packages, recipe archives and their ``.sig`` files.
   * - ``var/cache/repoc/src/``
     - Downloaded recipe sources, named by their SHA-256 sum [F].
   * - ``var/log/repoc.log``
     - One line per transaction step, written append-only.

Command line
============

Synopsis
--------

.. code-block:: text

   repoc <operation> [options] [targets]
   repoc-build [options]
   repoc-lint [options] <target>...
   repoc-compare [options] <package-a> <package-b>
   repoc-add [options] <db-file> <file>...
   repoc-remove [options] <db-file> <name>...
   repoc-key <operation> [options] [arguments]

Operations shared with pacman retain its short and long names [B:12].
Options follow pacman or makepkg spelling where the meaning is
the same [B:12]. ``repoc`` never shows a prompt for a license (`Allow-list and
acceptance`_); ``--noconfirm`` skips only the "proceed" question.

Operations
----------

.. list-table::
   :header-rows: 1
   :widths: 20 14 66

   * - Operation
     - Mirrors
     - Purpose
   * - ``-S``, ``--sync``
     - ``pacman -S``
     - Install packages by name from the enabled repositories, building a
       recipes-only entry locally. With ``-y`` refresh the databases, with
       ``-u`` upgrade, ``-s`` search, ``-i`` info, ``-l`` list a repository,
       ``-c`` clean the cache, ``-w`` download only, ``-p`` print what would be
       done and the license table.
   * - ``-U``, ``--upgrade``
     - ``pacman -U``
     - Install package files (``.pkg.tar.zst`` and, with a build, a recipe
       archive). Package files count as coming from no repository.
   * - ``-R``, ``--remove``
     - ``pacman -R``
     - Remove packages. ``-c`` cascade, ``-n`` do not save backup files,
       ``-s`` also unneeded dependencies, ``-u`` only unneeded, ``-d`` ignore
       dependencies.
   * - ``-Q``, ``--query``
     - ``pacman -Q``
     - Read the local database: ``-i`` info, ``-l`` files, ``-o`` owner of a
       path, ``-k`` check the installed files against the stored ``mtree``
       (``-kk`` also contents), ``-e`` explicit, ``-d`` dependencies, ``-t``
       unrequired, ``-m`` foreign, ``-n`` native, ``-s`` search, ``-u`` with
       updates, ``-g`` groups, ``-p`` a package file, ``-q`` quiet.
   * - ``-F``, ``--files``
     - ``pacman -F``
     - Search the file databases: ``-y`` refresh, ``-l`` list, ``-x`` regular
       expression.
   * - ``-D``, ``--database``
     - ``pacman -D``
     - Local database: ``--asdeps``, ``--asexplicit``, ``-k`` check consistency.
   * - ``-T``, ``--deptest``
     - ``pacman -T``
     - Print the dependencies that are not satisfied.
   * - ``-V``, ``-h``
     - ``pacman``
     - Version and help.
   * - ``repoc-build``
     - ``makepkg``
     - Build packages from a recipe directory (`Build driver`_).
   * - ``repoc-add``
     - ``repo-add``
     - Update a repository database from package files, or from recipe
       archives (`Repositories and databases`_).
   * - ``repoc-remove``
     - ``repo-remove``
     - Remove entries from a repository database by name
       (`Repositories and databases`_).
   * - ``-Qk``, ``-Dk``
     - ``pacman -Qk`` on files; ``pacman -Dk`` on databases; ``pacman-key --verify``
     - Verify a package file, a recipe archive or a database: structure,
       ``.MTREE``, checksums, signature (`Verification of a package file`_).
   * - ``repoc-compare``
     - none
     - Compare two builds (`Reproducibility`_).
   * - ``repoc-lint``
     - none
     - License check: recipe, package or database against the policy file,
       closure and notices (`License engine`_).

Common options
--------------

The options of pacman that apply [B:12]: ``-r``/``--root``, ``-b``/``--dbpath``,
``--cachedir``, ``--config``, ``--logfile``, ``--arch``, ``--color``,
``--debug``, ``-v``/``--verbose``, ``--confirm``, ``--noconfirm``,
``--noprogressbar``, ``--noscriptlet``, ``-d``/``--nodeps`` (twice: also
versions), ``--needed``, ``--asdeps``, ``--asexplicit``, ``--ignore``,
``--ignoregroup``, ``--overwrite``, ``--dbonly``, ``--print-format``,
``--sysroot``, ``-p``/``--print``. Not carried over: the download-sandbox
options of pacman (``--disable-sandbox``, ``--disable-sandbox-filesystem``,
``--disable-sandbox-syscalls``); ``repoc`` downloads in its own process with
the checks of `Signatures and keys`_ and has no separate download user in
version 1.

The build operation (``repoc-build``)
-------------------------------------

Run in a directory that holds a ``PKGBUILD``, or with ``-D dir``. Options that
mirror ``makepkg`` [B:12]:

``-c``/``--clean``, ``-C``/``--cleanbuild``, ``-d``/``--nodeps``,
``-D``/``--dir``, ``-e``/``--noextract``, ``-f``/``--force``, ``-i``/``--install``,
``-L``/``--log``, ``-o``/``--nobuild``, ``-r``/``--rmdeps``, ``-R``/``--repackage``,
``-s``/``--syncdeps``, ``-A``/``--ignorearch``, ``-S``/``--source`` (write the
recipe archive, `Recipe archives`_), ``--allsource``, ``--check``, ``--nocheck``,
``--noprepare``, ``--noarchive``, ``--packagelist``, ``--skipchecksums``,
``--verifysource``, ``--sign``, ``--nosign``, ``--key``, ``--needed``,
``--asdeps``, ``--noconfirm``, ``--noprogressbar``, ``--nocolor``,
``--printsrcinfo``.

``--printsrcinfo`` prints the evaluated recipe in the shape that ``makepkg`` prints:
``pkgbase = name``, tab-indented keys in the plural (``depends``,
``makedepends``, ``groups``, ``conflicts``, ``optdepends``, ``source``,
``sha256sums``, ...), then one ``pkgname = name`` block per package with its
overrides [B:4]. It is for tools and tests, and it is also the output of the
recipe lint.

``-g``/``--geninteg`` is carried over and prints ``sha256sums`` only (``makepkg``
offers weaker sums too, which ``repoc`` does not accept in a recipe). Not carried
over: ``--holdver`` and the checking of signatures of sources, which belong to
features that version 1 does not have (`Recipe format`_, "considered and not
needed").

``-s`` installs ``depends``, ``makedepends`` and, unless ``--nocheck``,
``checkdepends`` into the build container (not onto the host), and ``-r``
removes them at the end of the build. ``-i`` installs the built packages on
the host after the build with the same transaction as ``-U``.

The database commands (``repoc-add``, ``repoc-remove``)
-------------------------------------------------------

``repoc-add [options] <db-file> <package-or-recipe-archive>...`` adds entries.
``repoc-remove [options] <db-file> <name>...`` removes them. Options from
``repo-add`` and ``repo-remove`` [B:12]: ``-n``/``--new`` (only add packages
that are not yet present), ``-p``/``--prevent-downgrade``, ``--include-sigs``
(accepted for compatibility: ``repoc`` stores no signature in the entry, so the
option only makes the tool check that the ``.sig`` file exists,
`Repositories and databases`_),
``-q``/``--quiet``, ``--nocolor``, ``-s``/``--sign``, ``-k``/``--key``,
``-v``/``--verify`` (verify the existing database signature first),
``-R``/``--remove`` (delete the files of the replaced packages),
``-w``/``--wait-for-lock``.

The verification operations (``-Qk``, ``-Dk``)
----------------------------------------------

``repoc -Qk [options] <file>...`` takes package files and recipe archives, and
``repoc -Dk [options] <db-file>...`` takes database files.
``repoc-compare <a> <b>`` compares two packages
(`Reproducibility`_).
Exit status 0 means every check passed (`Error handling`_).

The license check program (``repoc-lint``)
------------------------------------------

``repoc-lint [options] <target>...`` takes recipe directories, package files, or
database files. ``--repo <name>`` names the repository the target belongs to
(default: the directory the recipe is in, or the database name). ``--closure
<db-file>...`` runs the closure walk over whole databases. ``--table`` prints the
per-package table of `Allow-list and acceptance`_ and ``--machine`` prints it as
tab-separated fields. The checks are in `License engine`_.

The key tool
------------

``repoc-key`` has these operations. Those with a ``pacman-key`` equivalent keep
its option name [B:12]; the two that pacman-key leaves to GnuPG take the names
used by ``gpg``, ``signify`` and ``minisign`` (`Names taken by analogy`_).

.. list-table::
   :header-rows: 1
   :widths: 28 72

   * - Option
     - Purpose
   * - ``--init``
     - Create the trust store directory.
   * - ``--populate [dir]``
     - Add all keys of the keyring package (``curve-keyring``, ADR 0032).
   * - ``--import <file>``
     - Add a public key to the trust store, with the repositories it may sign
       for.
   * - ``-l``, ``--list-keys``
     - List keys: identifier, repositories, comment.
   * - ``-d``, ``--delete <id>``
     - Remove a key.
   * - ``-v``, ``--verify <file> [sig]``
     - Verify the detached signature of a file against the trust store.
   * - ``--sign <file>``, ``--key <id>``
     - Write ``<file>.sig`` with a secret key.
   * - ``--generate-key``
     - Create a key pair. The secret key is written encrypted.

The signature file magic and the layout of the trust store are pending (P6).
`Signatures and keys`_ gives their contents.

Configuration file
==================

Format
------

The format is the one of ``pacman.conf`` [B:14]: sections in square brackets,
``Key = Value`` lines, ``#`` comments, a key without a value is a flag,
``Include = path`` reads another file at that point. A repeated key adds to a
list for the keys that are lists. Leading and trailing blanks are ignored. A
line is at most 4,096 bytes. The ``[options]`` section sets global values, and
every other section names a repository and holds ``Server`` lines and an
optional ``SigLevel``.

The parser is a hand-written reader of about 450 lines in ``conf.c``. A syntax
error is a configuration error (exit status 3, `Error handling`_).

Keys
----

.. list-table::
   :header-rows: 1
   :widths: 24 14 62

   * - Key
     - Origin
     - Meaning
   * - ``RootDir``, ``DBPath``, ``CacheDir``, ``LogFile``, ``Architecture``,
       ``HoldPkg``, ``IgnorePkg``, ``IgnoreGroup``, ``NoExtract``,
       ``NoUpgrade``, ``CleanMethod``, ``ParallelDownloads``, ``Include``,
       ``Server``
     - [B:14]
     - Same meaning as in ``pacman.conf``. ``Server`` may contain ``$repo``
       and ``$arch``. ``Architecture`` is ``auto`` (the machine) or a name.
   * - ``SigLevel``
     - [B:14]
     - Signature policy: ``Required``, ``Optional`` or ``Never``, each
       optionally prefixed ``Package`` or ``Database``, as in ``pacman.conf``.
       The value ``TrustedOnly`` and ``TrustAll`` of pacman are not used,
       because there is one trust anchor, the keyring (`Signatures and
       keys`_). Until keys exist the shipped default is ``Never``, and the
       checksums in a database that is fetched over HTTPS are the integrity check
       (ADR 0032 item 4).
   * - License allow-list
     - ``AllowLicense`` (P7)
     - A list of SPDX identifiers or expressions that the user accepts for
       packages that need acceptance (`Allow-list and acceptance`_). Empty by
       default.
   * - ``PolicyFile``
     - P8
     - Overrides the default location of the policy file. Intended for tests.
   * - ``Sandbox``
     - P9
     - The sandbox backend. The value ``current`` runs the worker in the
       current process tree (`Build sandbox`_).
   * - ``BuildImage``
     - P9
     - The container image used for builds.
   * - ``BuildCpus``, ``BuildMemory``, ``BuildPids``, ``BuildTimeout``
     - P9
     - CPU, memory, process and time limits passed to the container.
   * - ``CARCH``, ``CFLAGS``, ``CXXFLAGS``, ``LDFLAGS``, ``MAKEFLAGS``,
       ``BUILDENV``, ``OPTIONS``, ``PKGDEST``, ``SRCDEST``, ``BUILDDIR``,
       ``PACKAGER``, ``STRIP_BINARIES``, ``STRIP_SHARED``, ``STRIP_STATIC``,
       ``MAN_DIRS``, ``DOC_DIRS``, ``PURGE_TARGETS``, ``LIB_DIRS``, ``PKGEXT``,
       ``SRCEXT``
     - [B:14]
     - Build settings, in a ``[build]`` section, with the meaning that the
       same-named ``makepkg.conf`` variables have. ``PKGEXT`` is ``.pkg.tar.zst``
       and ``SRCEXT`` is ``.src.tar.zst``; neither is configurable in version
       1 [F].

Repository sections
-------------------

A repository is enabled by having a section. The default file lists ``[core]``
and keeps the sections of ``extra`` and ``rev`` commented out with a note about
the license allow-list (ADR 0019 rule 3, ADR 0020). The repository name decides
its kind through the policy file (`Policy file`_); the section needs no ``type``
key. The order of the sections is the priority order for resolving a name that
several repositories provide: the first match wins.

Package format
==============

A package is a tar archive compressed as one zstd frame. The format is that of
pacman packages, so that the Arch tools can serve as test oracles (ADR 0029
item 5) [B:1][B:4].

File name
---------

.. code-block:: text

   <pkgname>-[<epoch>:]<pkgver>-<pkgrel>-<arch>.pkg.tar.zst

* The epoch and its colon appear in the file name when the epoch is not zero,
  for example ``zlib-1:1.4-1-x86_64.pkg.tar.zst`` [B:1]. A URL percent-encodes
  the colon as ``%3A``.
* ``arch`` is ``x86_64`` or ``any`` in version 1 [F]; ``Architecture`` in the
  configuration selects ``x86_64`` and accepts ``any``.
* ``pkgname`` follows the character rules below.

Character rules [P:2][F]:

.. list-table::
   :header-rows: 1
   :widths: 20 80

   * - Field
     - Rule
   * - ``pkgname``
     - The first character is one of ``a-z 0-9 _ @ +``; the others are those or
       ``- .``; at most 255 bytes. The permissive code has the same shape but
       allows upper case [P:10]; Curve allows lower case only, which avoids
       two names that differ by case on a case-folding file system [F].
   * - ``pkgver``
     - ASCII, at least one character, none of ``: / - < > =`` and no blank
       [P:2].
   * - ``pkgrel``
     - A decimal integer, optionally followed by ``.`` and a second decimal
       integer [P:2].
   * - ``epoch``
     - A decimal integer; absent means 0 [P:2][B:7].

Archive layout
--------------

.. list-table::
   :header-rows: 1
   :widths: 10 38 52

   * - Order
     - Entry
     - Notes
   * - 1
     - ``.BUILDINFO``
     - Regular file, mode 0644. Always present in packages built by ``repoc``.
       Optional for foreign packages [B:8].
   * - 2
     - ``.INSTALL``
     - Present only when the recipe has a scriptlet [B:4].
   * - 3
     - ``.MTREE``
     - Gzip-compressed text (`The .MTREE file`_). Always present in packages
       built by ``repoc``.
   * - 4
     - ``.PKGINFO``
     - Metadata (`The .PKGINFO file`_). Required.
   * - 5
     - data entries
     - Sorted by path (`Sorting rule`_), directories with a trailing ``/``
       [B:4].

The entry names carry no ``./`` prefix; an archive whose metadata entries are
named ``./.PKGINFO`` is rejected by pacman [B:8], and ``repoc`` rejects it too.
A reader accepts the four metadata entries in any position as long as
``.PKGINFO`` is found before any data entry is extracted. A writer MUST emit the
order above.

Tar encoding
------------

* Format: ``pax`` restricted, which libarchive writes as plain ustar headers
  and adds an extended header only when a path or link is longer than ustar
  allows [B:4]. The writer sets no atime, ctime, extended attribute, ACL, file
  flag or ``uname``/``gname`` other than the ones below [F].
* ``uid`` and ``gid`` are numeric and come from the ownership table. ``uname``
  and ``gname`` are ``root`` for ID 0 and empty otherwise, so that no host user
  or group name enters a package (ADR 0034 item 3) [F]. The packages observed
  carry ``root``/``root`` [B:4].
* ``mtime`` of every entry equals ``SOURCE_DATE_EPOCH`` (`Reproducibility`_).
* ``mode``: the permission and set-id bits of the tree after ``package()``;
  the type bits come from the file type. Set-uid and set-gid files are allowed
  and appear in the ``.MTREE`` [B:4].
* Entry types allowed: regular file, directory, symbolic link. A hard link is
  stored as a second regular file with the same content. A character device,
  block device, FIFO or socket in the tree is an error [F]. Reason: the
  ``.MTREE`` forms that the ALPM validators accept have only ``dir``, ``file``
  and ``link`` [P:7], so a package with a device node would fail the oracle,
  and device nodes are created at run time by the device manager (ADR 0017).
  The Phase 4 research showed that the mtree route can describe device nodes;
  the design chooses not to use it.
* Paths: UTF-8, no ``NUL``, no component ``.`` or ``..``, no leading ``/``, at
  most 4,096 bytes; a path that is not valid UTF-8 is an error (the builder runs
  with ``LC_ALL=C.UTF-8``, R11, because libarchive refuses to translate a
  non-ASCII path in the ``C`` locale [B:4]).
* A path that names a metadata entry (``.PKGINFO``, ``.MTREE``, ``.BUILDINFO``,
  ``.INSTALL``) in the data tree is an error. So is any other path whose first
  component starts with ``.`` [F].

Compression
-----------

* One zstd frame, with the checksum flag (libarchive default [B:10]).
* Level 19, one worker thread in version 1. ``zstd:threads`` does not change the
  output for the zstd version tested [B:10], but version 1 pins one thread
  so that a later zstd with a different multithreaded layout cannot change
  published packages [F].
* ``repoc`` records the libarchive and zstd versions in ``.BUILDINFO``
  (`The .BUILDINFO file`_); two packages are byte-identical only when those
  versions match (ADR 0034).
* Readers accept any filter that libarchive detects (gzip, xz, zstd, bzip2,
  lz4) for packages from other sources, and the file name of a package accepted
  by ``-U`` may end in any of the usual suffixes [B:2]. ``repoc`` writes zstd
  only.

Sorting rule
------------

Data entries are sorted by the byte string of their path without the trailing
slash of a directory, as unsigned bytes, ascending [F]. A directory therefore
precedes its content. The rule is a total order, independent of locale. The
same order is used in ``.MTREE`` and in the ``%FILES%`` list.

The .PKGINFO file
-----------------

Text, UTF-8, one ``key = value`` per line (blanks around ``=``), ``#`` starts a
comment line, no blank value. A key that is a list repeats [B:1][B:4]. A reader
MUST ignore a key that it does not know (pacman does [B:8]); the ALPM validator
does not [P:8], so extension data goes into ``xdata`` and a writer MUST NOT add
new top-level keys [F].

Writer order and keys [B:4]:

.. list-table::
   :header-rows: 1
   :widths: 18 10 72

   * - Key
     - Count
     - Value
   * - ``pkgname``
     - 1
     - Package name.
   * - ``pkgbase``
     - 1
     - Name of the recipe (equal to ``pkgname`` for a non-split recipe).
   * - ``xdata``
     - 1 or more
     - ``pkgtype=pkg`` or ``pkgtype=split`` first; then Curve extension entries
       (below). Required by the validator [P:8][B:1]. ``pkgtype`` takes
       ``pkg``, ``split``, ``debug`` or ``src`` [P:8]; ``repoc`` writes ``src``
       for recipe archives.
   * - ``pkgver``
     - 1
     - ``[epoch:]pkgver-pkgrel`` in full [B:4].
   * - ``pkgdesc``
     - 1
     - One line, at most 200 bytes [F].
   * - ``url``
     - 0 or 1
     - Upstream address.
   * - ``builddate``
     - 1
     - Decimal ``SOURCE_DATE_EPOCH`` [B:4].
   * - ``packager``
     - 1
     - From ``PACKAGER``; ``Unknown Packager`` when unset [B:4]. A reproducible
       build compares packages made with the same value (`Reproducibility`_).
   * - ``size``
     - 1
     - Sum of the sizes of the regular files, excluding the four metadata
       entries, directories and links [B:4] (a probe package with files of 6,
       21 and 4 bytes has ``size = 31``).
   * - ``arch``
     - 1
     - ``x86_64`` or ``any``.
   * - ``license``
     - 1 or more
     - One line per newline-separated item of the recipe's license variable;
       several lines mean that every line applies (``AND``) [F]. Values are SPDX
       license expressions. ``LicenseRef-`` identifiers are written as they are
       [B:1]. Observed Arch packages use this field with SPDX expressions and
       with legacy values (``custom:...``, ``GPL``) [B:2].
   * - ``replaces``, ``group``, ``conflict``, ``provides``, ``backup``,
       ``depend``, ``optdepend``, ``makedepend``, ``checkdepend``
     - 0 or more
     - One value per line, in this order [B:4]. ``group``, ``conflict`` and
       ``depend`` are the key names, in the singular [B:4]. ``optdepend`` is
       ``name: description`` or ``name``. ``provides`` and ``depend`` may hold
       soname relations (`Soname scan`_). ``backup`` is a path without a
       leading slash.

There is no comment line with a tool name or version; the build tool is in
``.BUILDINFO`` [F]. The observed files start with two comment lines naming
``makepkg`` and ``fakeroot`` [B:4]; they are not needed and would only change
the bytes between tool versions.

Curve extension entries use ``xdata`` and no other mechanism. The
design needs at most these entries (names approved, P10):

* ``origin``: the repository kind that the recipe was built for (``binary`` or
  ``recipes``), so that the database tool can refuse a package from a
  recipes-only repository;
* ``recipedigest``: the digest of the recipe archive the package was built
  from, which links a built package to a published recipe [F].

Both are optional for packages from other sources.

The .BUILDINFO file
-------------------

Same text format as ``.PKGINFO`` [B:1][P:9]. Format 2. Keys in the observed
order [B:1]:

``format = 2``, ``pkgname``, ``pkgbase``, ``pkgver``, ``pkgarch``,
``pkgbuild_sha256sum`` (SHA-256 of the recipe file), ``packager``,
``builddate``, ``builddir``, ``startdir``, ``buildtool``, ``buildtoolver``,
``buildenv`` (repeated), ``options`` (repeated), ``installed`` (repeated,
``name-[epoch:]ver-rel-arch``, sorted by name).

Values written by ``repoc`` [F]: ``buildtool = repoc``, ``buildtoolver`` the
version of ``repoc``, ``builddir = /build`` and ``startdir = /build/recipe`` (the
fixed mount points of the sandbox, so that no host path enters the file; Arch's
own builds likewise record ``/build`` and a fixed ``startdir`` [B:1]).

The file also records what ADR 0031 and ADR 0034 ask for: the link flags and the
tool versions. The keys below follow the lower-case spelling of the
``makepkg.conf`` variable names [B:14]; whether the ALPM validator accepts
unknown ``.BUILDINFO`` keys was not established and is a test item (`Test
plan`_):

* ``cflags``, ``cxxflags``, ``ldflags``, ``makeflags`` (one line each);
* ``buildimage``: the identity of the build image (digest of the container
  image), written when the caller gives it (P10);
* ``libarchive`` and ``zstd``: the versions of libarchive and zstd used to write
  the package (P10).

The .MTREE file
---------------

A gzip stream (header ``1f 8b 08 00 00 00 00 00 00 03``: no name, modification
time 0, operating system byte 3) [B:1], holding an mtree text file. ``repoc``
writes it with libarchive's raw writer and the gzip filter, level 9 [F].

Text rules:

* First line ``#mtree`` [B:4].
* Second line ``/set type=file uid=0 gid=0 mode=644``. ``repoc`` writes no other
  ``/set`` line [F]. (The files observed contain several ``/set`` lines written
  by libarchive's ``use-set`` option [B:1]; they are legal but make a file hard
  to read and to compare. A reader MUST handle ``/set`` and ``/unset`` [P:7].)
* One line per entry: the path with a leading ``./``, then keywords separated by
  one blank, in this order: ``time``, ``uid``, ``gid``, ``mode``, ``type``,
  ``link``, ``size``, ``sha256digest``. A keyword is omitted when it equals the
  current default (so ``uid`` and ``gid`` appear only for IDs other than 0, and
  ``mode`` only when the mode is not 644 for a file) [F].

  * ``time=<seconds>.0`` [B:4].
  * Directories: ``type=dir`` and an explicit ``mode``.
  * Symbolic links: ``type=link``, ``mode=777`` and ``link=<target>`` [B:1].
  * Regular files: ``size=<bytes>`` and ``sha256digest=<64 hex digits>``.
* The entries cover ``.BUILDINFO``, ``.INSTALL`` and ``.PKGINFO`` (not
  ``.MTREE`` itself) and every data entry, in the sorting rule of `Sorting
  rule`_ [B:1].
* Paths are escaped as octal ``\ooo`` for every byte that the libarchive mtree
  writer escapes [B:9]: bytes below 0x20, space, ``#``, ``*``, ``=``, ``?``, ``[``,
  ``\``, 0x7F and bytes of 0x80 and above. A reader also accepts the
  ``\s``, ``\t``, ``\r``, ``\n`` and ``\#`` forms [P:7].
* Keywords a reader accepts: ``type`` (``dir``, ``file``, ``link``), ``uid``,
  ``gid``, ``mode`` (3 to 5 octal digits), ``size``, ``link``, ``md5digest``,
  ``sha256digest``, ``time`` [P:7]. Any other keyword is an error.

The ``.MTREE`` is the file list of record of a package. The archive is checked
against it when a package is read (`Verification of a package file`_) and the
local database keeps it (`Local database`_).

The .INSTALL file
-----------------

A POSIX ``sh`` file that defines any of the functions ``pre_install``,
``post_install``, ``pre_upgrade``, ``post_upgrade``, ``pre_remove`` and
``post_remove`` [B:6]. The name ``.INSTALL`` and the function names are those of
pacman scriptlets and are kept so that existing scriptlets with no bash
features run unchanged. Scriptlet execution is in `Scriptlets`_.

Ownership without fakeroot
--------------------------

The owner and group of an entry come from the ownership table of the build, not
from the file system of the build host and not from names (R2, ADR 0004,
ADR 0033 item 3) [F]:

#. **Initial value.** In the sandbox that has a full ID map (`Build sandbox`_) the
   recipe may have run ``chown``, and the IDs seen inside the sandbox (which are
   sandbox IDs, not host IDs, and so are the same on every machine) are the
   initial owner of each entry. In every other case the initial owner is ``0:0``.
#. **Declaration.** If the recipe has an ownership declaration (the variable ``ownership``, P5a), its lines
   override the entries that match. Each line is ``<path-pattern> <uid>:<gid>
   [<mode>]`` and is applied in order; a later line wins.

The resulting table is the only source of ownership for the package: it is written
to the ``.MTREE`` and to the tar headers, and nothing is read from the file system
of the build host afterwards. The archive writer sets the numbers on the entries
through the libarchive entry API. That is the same data that ``bsdtar`` takes from
an mtree file when it archives ``@spec.mtree`` [B:8][B:10]; ``repoc`` does not
start ``bsdtar``. It writes the entries with the library from the same table that
it uses to write the ``.MTREE``, and the tests read the finished archive back with
libarchive's mtree reader against the ``.MTREE`` to prove that the two agree
(`Test plan`_). This keeps the meaning of ADR 0004 ("root-owned files come from
mtree metadata") and avoids a child process.

Group names that exist only on the target (for example ``utmp``, ``shadow``)
cannot be resolved at build time. Version 1 uses numeric IDs. The allocation of
those IDs is the job of the ``filesystem`` package of Curve, which this note
does not design (`Open questions`_).

Recipe format
=============

File name and location
----------------------

The recipe is a file named ``PKGBUILD``, the name that Arch uses (ADR 0004: "resemble
PKGBUILDs"; naming rule: reuse the existing name). It is a POSIX ``sh`` file; it
is not a bash file. A recipe lives in a directory with its patches and an
optional scriptlet. The repository of a recipe is decided by where its
directory is stored (``core/<pkgbase>/``, ``extra/<pkgbase>/``, ``rev/<pkgbase>/``)
and not by a variable [F], which also avoids a new variable name.

Variables
---------

Arrays do not exist in oksh's ``sh`` (a probe showed that ``a=(x y)`` is not
supported, as the Phase 4 research found), and ADR 0016 requires recipes to run
under oksh. A recipe therefore keeps the PKGBUILD variable names, with string
values [F].

.. list-table::
   :header-rows: 1
   :widths: 22 14 64

   * - Variable
     - Type
     - Meaning
   * - ``pkgname``
     - words
     - One or more package names. More than one makes a split recipe
       (`Split recipes`_). The first is the ``pkgbase`` unless ``pkgbase`` is set.
   * - ``pkgbase``
     - scalar
     - Optional.
   * - ``pkgver``, ``pkgrel``, ``epoch``, ``pkgdesc``, ``url``
     - scalar
     - As in PKGBUILD. ``epoch`` defaults to 0.
   * - ``arch``
     - words
     - ``x86_64``, ``any`` or both.
   * - ``license``
     - lines
     - One SPDX license expression per line; the lines combine with ``AND``
       (`Package format`_). A recipe MUST NOT use ``custom:`` or other
       legacy values.
   * - ``depends``, ``makedepends``, ``checkdepends``, ``provides``,
       ``conflicts``, ``replaces``, ``groups``, ``backup``, ``options``
     - words
     - Blank- or newline-separated items. An item has no blank.
   * - ``optdepends``
     - lines
     - One ``name: description`` or ``name`` per line.
   * - ``source``
     - words
     - ``URL``, ``name::URL`` or a file name in the recipe directory. Only
       ``https``, ``http`` and ``file`` URLs are fetched in version 1; ``http``
       is safe because every source has a SHA-256 sum [F].
   * - ``sha256sums``
     - words
     - One digest per ``source`` item in the same order. ``SKIP`` is not
       accepted. Other digest variables (``md5sums``, ``sha1sums``, ...) are
       not accepted [F].
   * - ``noextract``
     - words
     - File names that are not unpacked.
   * - ``install``
     - scalar
     - Name of the scriptlet file in the recipe directory.
   * - ``srcdir``, ``pkgdir``, ``startdir``
     - set by the builder
     - Fixed paths in the sandbox (`Build environment`_).
   * - ``ownership``
     - lines
     - The ownership declaration (P5a).
   * - ``override_<variable>_<package>``
     - as the base
     - Per-package override variables (P5b): see `Split recipes`_.
   * - ``varying``
     - words
     - List of files known to vary between builds (P5c): ADR 0034 item 5.

Items that were considered and are not needed in version 1: ``pkgver()`` as a
function for VCS versions, VCS sources, ``changelog``, ``validpgpkeys`` and
signature files of sources, ``noupload``, ``groups`` beyond the plain list,
architecture-specific variable names such as ``depends_x86_64``.

Evaluation
----------

The builder never parses ``sh`` itself. It runs a small ``sh`` program, the
harness, that sources the recipe and prints the declared variables and the
names of the defined phase functions as NUL-separated records [B:11]:

.. code-block:: text

   V NUL <name> NUL <value> NUL     one record per variable that is set
   F NUL <name> NUL                 one record per function that is defined

The harness sets ``PATH`` to a path with no program while it sources the recipe,
so that a top-level command that starts a program fails, then restores a normal
``PATH`` to print. This is a check for mistakes, not a barrier: an absolute path
or a builtin can still run code. The barrier is the sandbox: **evaluation
always runs inside the build sandbox**, never in the ``repoc`` process or in the
host shell [F]. ``repoc`` reads the records, applies the rules below, and
produces an internal description of the recipe.

The harness is part of the ``repoc`` sources as a string constant and is passed
to ``/bin/sh``, which is oksh (ADR 0016). It prints with ``printf``, which in
oksh is the ``printf`` program of ``curio`` (oksh has no ``printf`` builtin) and
which handles ``\000``, as the probe showed [B:11].

Validation rules (the recipe lint, run by the build and by the license check):

* ``oksh -n`` parses the file (checked by running the harness; a syntax error is
  reported with the line given by the shell).
* Every list variable matches its type; no variable has a value that is a
  shell array or contains an unquoted expansion left over from a bash habit
  (the check is: the record of a list variable has no ``(`` as its first
  character).
* ``pkgname``, ``pkgver``, ``pkgrel``, ``arch``, ``license`` and ``sha256sums``
  (when ``source`` is set) are present, and the character rules of `Package
  format`_ hold. ``pkgrel`` is at least 1.
* ``sha256sums`` has as many items as ``source``.
* Every function name is one of the phase functions or a ``package_`` function
  of a package named in ``pkgname`` (`Split recipes`_).
* A ``core`` recipe has no ``makedepends`` or ``checkdepends`` item that the
  closure walk cannot resolve inside ``core`` (`Closure walk`_), and every
  ``optdepends`` item names a ``core`` package.
* The recipe directory contains the file named by ``install`` and every local
  ``source``.

The evaluation also gives the ``pkgbuild_sha256sum`` of ``.BUILDINFO`` (the
SHA-256 of the recipe file) and the recipe archive digest (`Recipe archives`_).

Phase functions
---------------

``prepare()``, ``build()``, ``check()`` and ``package()`` [B:4]. A function that
is absent is skipped. ``check()`` runs unless the build was asked not to. The
functions run with ``set -e`` semantics: the builder calls each in a subshell
and treats a non-zero status as failure; a recipe that wants to continue after
an error handles it itself. In a split recipe there is one packaging function
per package.

Recipes MUST NOT call ``fakeroot`` and MUST NOT run ``autoreconf`` (R12, ADR
0006, ADR 0011): the lint reports an error for a line of a recipe that
contains the word ``autoreconf`` or ``fakeroot``. Recipes MUST be written so that they run with
oksh as ``/bin/sh`` and bash absent (ADR 0036).

Split recipes
-------------

``pkgname`` with several words makes a split recipe, as ADR 0039 requires for
``credere``. The packaging function for the package ``credere-diff`` is
``package_credere_diff``: the prefix ``package_`` and the package name with every
character outside ``A-Za-z0-9_`` replaced by ``_`` [F]. The reason is that a
hyphen is not allowed in a POSIX ``sh`` function name, which PKGBUILD's
``package_foo-bar()`` needs. The lint rejects two package names that map to the
same function name.

A split package may override ``pkgdesc``, ``url``, ``license``, ``depends``,
``optdepends``, ``provides``, ``conflicts``, ``replaces``, ``backup``,
``groups`` and ``install``. PKGBUILD does this with assignments inside the
packaging function; that needs the function to run, and the harness never runs
functions. An override variable is the prefix ``override_``, the base variable
name, ``_`` and the mapped package name, for example
``override_license_credere_diff`` [F]. See P5b for this convention.

Recipe archives
---------------

A recipes-only repository (``extra``, ``rev``) publishes, for each ``pkgbase``,
a recipe archive ``<pkgbase>-<fullver>.src.tar.zst`` [B:14: ``makepkg.conf`` has
``SRCEXT``, the ``.src.tar.*`` convention]. It is a tar archive with the
same entry rules as a package, holding the recipe directory (``PKGBUILD``, the
scriptlet, the patches) at the top level, and a ``.PKGINFO`` with ``xdata =
pkgtype=src`` [P:8] that describes the first package of the recipe (so that the
archive passes the same metadata readers). It has no ``.MTREE`` and no
``.BUILDINFO``. Its SHA-256 sum is in the database entry (`Repositories and
databases`_), and a ``.sig`` file covers it.

An example recipe
-----------------

The ``gawk`` recipe of ``extra`` (Phase 3 audit) in this form, with a
license that ``extra`` accepts only through the allow-list:

.. code-block:: sh

   # SPDX-License-Identifier: 0BSD
   pkgname=gawk
   pkgver=5.3.2
   pkgrel=1
   pkgdesc='GNU awk (an optional alternative to the awk of credere)'
   url='https://www.gnu.org/software/gawk/'
   arch='x86_64'
   license='GPL-3.0-or-later'
   depends='glibc'
   source='https://ftp.gnu.org/gnu/gawk/gawk-5.3.2.tar.xz'
   sha256sums='f8c3486509de705192138b00ef2c00bbbdd0e84c30d5c07d23fc73a9dc4cc9cc'

   build() {
   	cd "gawk-$pkgver" || return 1
   	./configure --prefix=/usr --sysconfdir=/etc --libexecdir=/usr/lib \
   		--disable-extensions --without-readline --without-mpfr
   	make
   }

   package() {
   	cd "gawk-$pkgver" || return 1
   	make DESTDIR="$pkgdir" install
   	rm -f "$pkgdir/usr/bin/awk" "$pkgdir/usr/bin/gawkbug"
   	rm -rf "$pkgdir/etc/profile.d" "$pkgdir/usr/share/info"
   	install -Dm644 COPYING "$pkgdir/usr/share/licenses/$pkgname/COPYING"
   }

The variables are the PKGBUILD names. The only difference from a PKGBUILD is
that the values are strings and not arrays.

Build driver
============

The build operation (``repoc-build``) has two halves that run in different places. The
**driver** runs on the machine of the user, outside any sandbox. The **worker**
is the same program, started by the driver inside the sandbox. The worker is
entered through the option ``repoc-build --worker`` (P11); users do not run it.

Driver steps
------------

#. Read the recipe directory. Copy it into the work directory
   (``BUILDDIR/<pkgbase>/recipe``) and make the copy read-only.
#. Start the sandbox once to evaluate the recipe (`Evaluation`_), with no
   network and with the recipe directory read-only. Apply the validation rules.
   Compute the SHA-256 sum of the recipe file.
#. Decide the target packages and their file names, and stop early when they
   already exist and ``-f`` was not given.
#. Fetch every ``source`` item that is not a local file into ``SRCDEST`` (the cache
   ``var/cache/repoc/src/``), with libcurl, and verify the SHA-256 sums. A
   mismatch removes the file, reports both sums and fails with the verification
   status (`Error handling`_). The sources are mounted read-only into the
   sandbox afterwards, which has no network.
#. With ``-s``, resolve ``depends``, ``makedepends`` and ``checkdepends`` against
   the enabled databases, download the packages into the package cache, verify
   them (`Signatures and keys`_), and write the ordered list of file names for the
   worker. The resolver is the one of `Client operations`_.
#. Run the worker in the sandbox (`Build sandbox`_) and relay its output.
#. When the worker succeeds, read the packages that it wrote to the output
   directory with the verification code of ``-Qk`` (`Verification of a package
   file`_). The driver does not trust the worker's report.
#. Move the packages to ``PKGDEST``, sign them when ``--sign`` was given
   (`Signatures and keys`_), and clean up the work directory according to ``-c``
   and ``-C``.

Failure at any step removes the container (`Build sandbox`_) and leaves the
work directory in place for inspection unless ``-c`` was given.

Worker steps
------------

#. Install the dependency list that the driver wrote, with the transaction code
   of `Client operations`_ into the container's root, from the read-only package
   directory. Scriptlets of build dependencies run (they run in the container).
#. Unpack the sources into ``srcdir`` with libarchive (no ownership restore,
   ``SECURE_NODOTDOT`` and ``SECURE_SYMLINKS``). Items listed in ``noextract``
   and items that are not archives are copied unchanged.
#. Run the phases (`Build phases`_).
#. For each package: finalize (`Finalize`_), write the package.
#. Write the result file and exit.

Build sandbox
=============

ADR 0033 sets the order: a rootless container first, and ``repoc``'s own
user-namespace sandbox before ``repoc`` is offered to users on an installed
system. Both are implementations of one interface so that the recipe format and
the worker do not change [F].

Interface
---------

Every backend gives the worker this environment:

.. list-table::
   :header-rows: 1
   :widths: 24 76

   * - Item
     - Contract
   * - Root
     - A writable root file system that is discarded when the build ends. It
       holds the build image or the build root, plus whatever the worker
       installs. Nothing the worker writes outside the mounts below reaches the
       host.
   * - ``/build/recipe``
     - The recipe directory, read-only.
   * - ``/build/sources``
     - The verified sources, read-only.
   * - ``/build/src`` (``srcdir``)
     - Writable. Backed by the work directory on the host so that a build can be
       resumed (``-e``) and inspected.
   * - ``/build/pkg`` (``pkgdir``)
     - Writable. Lives in the discarded root, not on the host: the worker needs
       files of any owner and mode and special bits, and a host directory may
       not allow them.
   * - ``/build/out``
     - Writable. Backed by a host directory. Packages, logs and the result file
       are written here.
   * - ``/build/pkgcache``
     - Read-only. The verified packages of the dependency list.
   * - ``/tmp``
     - A memory file system with a size limit.
   * - Network
     - None.
   * - Time and host name
     - Time zone UTC; fixed host name ``build`` [F].
   * - User
     - The worker runs as the user that is ``root`` inside the sandbox.
   * - Limits
     - CPU, memory (with swap equal to memory), number of processes and run
       time, from the configuration (P9).
   * - ``umask``
     - The mask ``022``.

The worker finds ``SOURCE_DATE_EPOCH`` and the build variables in its
environment (`Build environment`_).

Podman backend
--------------

``repoc`` runs ``podman run`` once per sandbox use. Flags [F], all present in the
installed podman (6.2.0, flag list checked [B:17]):

.. code-block:: text

   podman run --rm --cidfile <work>/cid --pull=never
       --network=none --userns=<default>
       --cpus=<N> --memory=<M> --memory-swap=<M> --pids-limit=<N>
       --timeout=<seconds>
       --security-opt=no-new-privileges
       --hostname=build --tz=UTC --umask=022 --no-hosts
       --workdir=/build
       --tmpfs /tmp:rw,nosuid,nodev,size=<S>
       -v <work>/recipe:/build/recipe:ro
       -v <work>/sources:/build/sources:ro
       -v <work>/src:/build/src:rw
       -v <work>/out:/build/out:rw
       -v <cache>:/build/pkgcache:ro
       <image> /bin/sh -c <worker command>

* The container is identified by the ``--cidfile``, never by a name. Cleanup uses
  the identifier in that file (``podman rm -f <id>``), so ``repoc`` removes only
  containers that it started. The image is never removed or pruned [F].
* The user namespace is the default of rootless podman: the root of the
  container maps to the user who runs ``repoc``, and the container has the
  sub-ID range of that user. ``--userns=keep-id`` is not used, because it
  would make the build user the host user and break root-owned installs.
  The Phase 4 research showed that ``chown`` to other IDs works inside this
  container.
* A host with SELinux enforcing needs the ``:z`` or ``:Z`` option on the mounts;
  ``repoc`` adds ``Z`` when it detects SELinux enforcing (a file under
  ``/sys/fs/selinux``) [F].
* The worker command is ``exec env -i`` followed by the build environment, then
  ``repoc`` and the internal operation, so that no variable of the image or of
  the host leaks in (`Build environment`_).
* ``--pull=never``: a missing image is an error that names the image. ``repoc``
  does not build or pull images.
* Exit status 137 from the container is reported as "killed, probably by the
  memory limit". A timeout is reported as such.
* The image is identified by its digest, which goes into ``.BUILDINFO`` (P10).

User-namespace backend
----------------------

Required before ``repoc`` is offered to users on an installed system (ADR 0033
item 2). Same interface, no container runtime. Outline [F]:

#. ``clone`` into new user, mount, PID, IPC, UTS and network namespaces
   (``CLONE_NEWUSER`` with the others), as an unprivileged user. The Curve kernel
   needs ``CONFIG_USER_NS`` and unprivileged user namespaces enabled.
#. Write the ID map. With entries for the user in ``/etc/subuid`` and
   ``/etc/subgid`` the parent calls ``newuidmap`` and ``newgidmap`` (shadow;
   license to be verified, `Open questions`_) to map the range ``0 -> user``, ``1.. -> sub-ID range``, so
   ``chown`` to other IDs works. Without entries the map is the single mapping
   ``0 -> user``; ``chown`` to another ID then fails, and the ownership
   declaration (P5) is the only way to set owners.
#. Build the root from the build root directory (a directory tree that holds the
   build tools, installed by ``repoc`` itself or taken from the host) bound
   read-only, with the mounts of the table above, then ``pivot_root``.
#. Mount ``/proc`` for the new PID namespace. In a user namespace nested inside
   another one (for example when the build host is itself a container) the mount
   is refused, as the Phase 4 research found, and ``/sys`` stays read-only;
   builds that need a mounted ``/proc`` then fail with a clear message [F].
#. ``mknod`` is refused in the namespace. Recipes whose ``check()`` needs
   device nodes cannot run in this sandbox.
#. The first process is a small reaper that forwards signals and returns the
   status of the worker.

The backend is selected with the configuration key ``Sandbox`` (P9). A third
value, ``current``, runs the worker directly in the current process tree, for
the case that ``repoc`` already runs inside a container (the worker of the podman
backend is that case).

Build environment
=================

The worker runs recipe functions with exactly these variables, set by
``env -i`` [F] (R11, ADR 0033):

.. list-table::
   :header-rows: 1
   :widths: 24 76

   * - Variable
     - Value
   * - ``PATH``
     - The ``PATH`` of the image or build root, passed through.
   * - ``HOME``
     - ``/build/home`` (empty directory in the discarded root).
   * - ``LC_ALL``
     - ``C.UTF-8`` while the C library is glibc (ADR 0027, R11).
   * - ``TZ``
     - ``UTC``
   * - ``TERM``
     - ``dumb``
   * - ``SOURCE_DATE_EPOCH``
     - The build time stamp (`Reproducibility`_).
   * - ``srcdir``, ``pkgdir``, ``startdir``
     - ``/build/src``, ``/build/pkg`` (``/build/pkg/<name>`` for a split
       package), ``/build/recipe``.
   * - ``CARCH``, ``CFLAGS``, ``CXXFLAGS``, ``LDFLAGS``, ``MAKEFLAGS``
     - From the ``[build]`` section [B:14].
   * - Recipe variables
     - The variables of the recipe (``pkgname``, ``pkgver``, ...), by sourcing it.

No other variable is passed. In particular ``LANG``, ``DISPLAY``,
``http_proxy`` and the user's ``HOME`` are not.

Build phases
============

The worker runs ``prepare``, ``build``, ``check`` (unless disabled) and
``package`` [B:4]. For each function it forks ``/bin/sh``, which sources the
recipe, changes into ``srcdir`` and calls the function, with output to
``/build/out/<function>.log`` and to the terminal. A non-zero status stops the
build and the worker reports the function and the status. ``package`` runs once
per package of a split recipe with ``pkgdir`` set to that package's directory.

R12: the build does not run ``autoreconf``. The recipe builds from the
``configure`` of the release tarball. The check is the recipe lint
(`Evaluation`_), not a block in the worker.

Finalize
--------

For each package, after its packaging function:

#. **Options.** Apply the recipe's and the configuration's ``options`` that
   version 1 knows: ``strip`` (strip ELF files with the configured flags),
   ``docs`` (when negated, remove the directories named by ``DOC_DIRS``),
   ``libtool`` (when negated, remove ``.la`` files), ``staticlibs`` (when negated,
   remove static libraries), ``emptydirs`` (when negated, remove empty
   directories), ``zipman`` (compress manual pages and info files with gzip
   without a name or time, using the same library as the ``.MTREE``), ``purge``
   (remove the files that ``PURGE_TARGETS`` names). ``debug`` and ``lto`` are
   accepted only when negated in version 1 [B:1, option names]. An unknown
   option is an error.
#. **Walk.** Build the entry list from ``pkgdir`` in the sorting order, reject
   special files, path rules and the hidden-name rule (`Package format`_), apply
   the ownership table (`Ownership without fakeroot`_), and set all times to
   ``SOURCE_DATE_EPOCH``.
#. **ELF scan.** `Soname scan`_ for sonames provided and needed; add the
   relations to ``provides`` and ``depends``.
#. **License check.** The package-level checks of `License engine`_ that need
   only the package (notices, license expression syntax).
#. **Metadata.** Write ``.PKGINFO``, ``.BUILDINFO``, copy ``.INSTALL``, write
   ``.MTREE`` (`Package format`_).
#. **Archive.** Write the tar, compress with zstd, and write the file.
#. **Read back.** Read the file with the verification code
   (`Verification of a package file`_). A package that fails here is not
   delivered.

Reproducibility
===============

ADR 0034 makes builds reproducible by default. This section gives the rules
that make that checkable.

Rules
-----

#. **Time.** ``SOURCE_DATE_EPOCH`` is the build time. The driver takes it from
   the environment of the build operation, otherwise from the repository tooling
   that publishes (the commit time of the recipe), otherwise from the time of
   the build with a warning that the result is not reproducible [F]. The value
   is passed to the worker, written to ``builddate`` in ``.PKGINFO`` and
   ``.BUILDINFO``, and used for the time of every tar entry and every ``.MTREE``
   entry. It is not clamped to file times: every entry gets the same time [B:4
   observed the same result with ``SOURCE_DATE_EPOCH`` set].
#. **Order.** Entries are in the sorting rule of `Package format`_. Directory
   scanning order never appears in the output.
#. **Owner.** From the ownership table only. No host ID or name.
#. **Environment.** Fixed paths, host name, time zone, locale, ``umask``, user
   and a cleared environment (`Build environment`_).
#. **Archive writer.** ``pax`` restricted tar, no atime, ctime, ACL, extended
   attribute or file flag. One zstd frame at level 19 with one thread [B:10]. Gzip
   (``.MTREE``) with time 0 and no name [B:1].
#. **Builder versions.** The versions of libarchive and zstd are in
   ``.BUILDINFO`` (``libarchive`` and ``zstd``, P10). Reproducibility is promised for equal versions: zstd
   may change its output between releases.
#. **Recipe discipline.** ``package()`` MUST NOT write the time, host or user
   into files. A recipe may name files that are known to vary between builds
   and states why (ADR 0034 item 5); the variable is ``varying`` (P5c). The
   comparison ignores those files and reports them.
#. **packager.** ``PACKAGER`` is part of the package. Reproducibility tests and
   ``core`` builds use one fixed value.

Comparison
----------

``repoc-compare a b`` reads both packages and compares, in this order: the
sorted entry names; metadata (``.PKGINFO`` and ``.BUILDINFO`` are compared field by
field, with a ``builddate`` mismatch reported separately); each entry's
mode, owner and link target; the SHA-256 sum of each file's content; and
finally the SHA-256 of the whole file. The result lists the first difference of
each kind. Files named by the recipe as variable are skipped in the content
comparison and listed. Exit status 0 means equal apart from the listed files,
and a separate status means that the packages are equal in everything but
the bytes of the compressed file (a hint that the library versions differ).

The tests of ADR 0034 consequences build every recipe twice (in two containers,
with different host names and times) and call ``repoc-compare``; both packages
must be byte-identical.

Version comparison
==================

``[epoch:]pkgver[-pkgrel]`` is compared in three steps: the epoch as a number
(absent is 0), then ``pkgver``, then ``pkgrel`` (compared only when both sides
have one) [P:1][P:2][B:7]. The permissive code treats an absent ``pkgrel`` as
smaller than a present one; the observed tool treats it as equal (``1.0`` and
``1.0-1`` compare equal [B:7]). The observed behavior is the one that
``repoc`` implements, because relations in dependencies often omit the release.

``pkgver`` comparison [P:1]:

#. Equal strings are equal.
#. Split each version into *segments*: runs of letters and runs of digits, with
   every other character acting as a delimiter. A run of letters after a run of
   digits (or the reverse) without a delimiter is a *sub-segment* of the same
   segment. Each segment remembers how many delimiters preceded it. Trailing
   delimiters produce a final empty segment.
#. Walk both lists in step.

   * If one list is exhausted: a remaining *segment* (one that follows a
     delimiter) makes that version newer (``1.0.1 > 1.0``); a remaining
     *sub-segment* that is alphabetic makes that version older
     (``1.0a < 1.0``, ``1.0alpha1 < 1.0``), and a numeric one newer.
   * If one side is an empty trailing segment: if the other segment is
     alphabetic, the empty side is newer, otherwise older; two empty segments
     are equal whatever the number of delimiters.
   * A segment and a sub-segment: the segment is newer. Two segments with a
     different number of leading delimiters: the one with more delimiters is
     newer.
   * Numeric against alphabetic: numeric is newer. Two numeric: compare as
     numbers without leading zeros (arbitrary length). Two alphabetic: compare
     as byte strings.

``pkgrel`` is ``major[.minor]`` and compares as numbers, with an absent
``minor`` smaller than a present one when the majors are equal [P:2].

The relations ``<``, ``<=``, ``=``, ``>=``, ``>`` are the ones in use [B:2]. A
relation ``name`` or ``name<op>version`` is satisfied by a package with that name
and a version in range, or by an entry of its ``provides`` with that name; a
provision with a version (``name=1.0``) is compared like a version, and **an
unversioned provision satisfies only an unversioned relation** [B:15: ``sh`` is
satisfied by a package that provides ``sh``, and ``sh>=1`` is not].

Pairs from the oracle (``vercmp`` of pacman 7.1.0 [B:7]); the test suite uses
them and a generated corpus:

.. list-table::
   :header-rows: 1
   :widths: 25 25 10 40

   * - a
     - b
     - Result
     - Reason
   * - ``1.0``
     - ``1.0.0``
     - -1
     - a longer version with a segment is newer
   * - ``1.0a``
     - ``1.0``
     - -1
     - trailing alphabetic sub-segment is older
   * - ``1.0rc1``
     - ``1.0``
     - -1
     - pre-release
   * - ``1.0alpha``
     - ``1.0beta``
     - -1
     - alphabetic order
   * - ``1.0``
     - ``1.0alpha``
     - 1
     - pre-release is older
   * - ``1.0+r5``
     - ``1.0``
     - 1
     - extra segment
   * - ``1.10``
     - ``1.9``
     - 1
     - numeric
   * - ``01``
     - ``1``
     - 0
     - leading zeros
   * - ``1_2``
     - ``1.2``
     - 0
     - any non-alphanumeric is a delimiter
   * - ``1:1.0``
     - ``2.0``
     - 1
     - epoch
   * - ``0:1``
     - ``1``
     - 0
     - absent epoch is 0
   * - ``1.0``
     - ``1.0-1``
     - 0
     - absent ``pkgrel`` is ignored
   * - ``1.0-1``
     - ``1.0-1.1``
     - -1
     - ``pkgrel`` with a minor part is newer
   * - ``1.0-1.1``
     - ``1.0-1``
     - 1
     - same
   * - ``1.0.a``
     - ``1.0.1``
     - -1
     - alphabetic segment against numeric
   * - ``2.0.rc1``
     - ``2.0``
     - 1
     - separate segment
   * - ``20240101``
     - ``2024.1.1``
     - 1
     - one large number against three small ones
   * - ``r100.g1234``
     - ``r99.g1234``
     - 1
     - numeric

Repositories and databases
==========================

Kinds
-----

The policy file (`Policy file`_) declares the kind of each repository name:
``binary`` (publishes packages) or ``recipes`` (publishes recipe archives).
``core`` is ``binary``; ``extra`` and ``rev`` are ``recipes`` (ADR 0019 rule 5,
ADR 0030 item 6). A name that the policy does not list is a user's own
repository and is ``binary`` with no restriction; this is what a local
repository of locally built packages is. The database tool refuses to add a
binary package to a database whose name the policy declares ``recipes``, and
refuses to add a recipe archive to a ``binary`` one. Packages that the policy
would not accept in ``core`` can not be added to ``core`` (`License engine`_).

Files of a repository
---------------------

Published under a server directory (the ``Server`` line, with ``$repo`` and
``$arch``) [B:5][F]:

.. list-table::
   :header-rows: 1
   :widths: 40 60

   * - File
     - Content
   * - ``<repo>.db.tar.zst``
     - The sync database (below).
   * - ``<repo>.db.tar.zst.sig``
     - Detached signature (`Signatures and keys`_).
   * - ``<repo>.db``, ``<repo>.db.sig``
     - Links to the two files above (symbolic links, or copies where the
       server cannot serve links). A client requests these names [B:5].
   * - ``<repo>.files.tar.zst`` and links and ``.sig``
     - The file database. Only for ``binary`` repositories.
   * - ``<name>-<fullver>-<arch>.pkg.tar.zst`` and ``.sig``
     - Packages (``binary``).
   * - ``<pkgbase>-<fullver>.src.tar.zst`` and ``.sig``
     - Recipe archives (``recipes``).

Every file that a client downloads on the strength of a database entry has a
``.sig`` file, not only the database: recipe archives are covered in the same
way as packages, so that one verification path exists (ADR 0032 item 1 says
"Packages and repository databases are both signed"; recipe archives are the
same kind of artifact).

Sync database
-------------

A tar archive, compressed as one zstd frame when written by ``repoc`` [F] (the
real databases observed are gzip [B:2], and readers accept any filter that
libarchive detects). Tar encoding as in `Package format`_, with time
``builddate`` of the package for the entries of that package, owner 0:0, and no
extended headers. Entries, sorted by path as in the sorting rule:

* ``<name>-<fullver>/`` a directory, mode 0755 [B:2][B:5].
* ``<name>-<fullver>/desc`` a regular file, mode 0644 [B:2][B:5]. In the file
  database also ``<name>-<fullver>/files`` [B:5][P:6].

There is one entry per package name, and one per package of a split recipe. The
database holds the newest version of each name.

``desc`` is a sequence of sections. A section is a line ``%NAME%``, then one or
more value lines, then one empty line [B:2][P:5]. A section occurs at most once
and is never empty; a violation is a parse error [P:5]. A reader ignores
sections it does not know, and so can read a database with later additions [F]
(the permissive reader rejects unknown sections [P:5]; ignoring them keeps old
clients working). The writer emits the sections in this order [B:2][B:5]:

.. list-table::
   :header-rows: 1
   :widths: 18 12 70

   * - Section
     - Required
     - Value
   * - ``%FILENAME%``
     - yes
     - The file name of the package or recipe archive.
   * - ``%NAME%``
     - yes
     - Package name.
   * - ``%BASE%``
     - yes
     - ``pkgbase``.
   * - ``%VERSION%``
     - yes
     - ``[epoch:]pkgver-pkgrel``.
   * - ``%DESC%``
     - yes
     - ``pkgdesc``.
   * - ``%GROUPS%``
     - no
     - One group per line.
   * - ``%CSIZE%``
     - yes
     - Size of the file named by ``%FILENAME%`` in bytes.
   * - ``%ISIZE%``
     - packages
     - Installed size: the ``size`` of ``.PKGINFO``. Omitted for recipe
       archives.
   * - ``%MD5SUM%``
     - never
     - Read when present [B:2]; never written. MD5 is not used for integrity.
   * - ``%SHA256SUM%``
     - yes
     - SHA-256 of the file named by ``%FILENAME%``, 64 lower-case hex digits.
   * - ``%PGPSIG%``
     - never
     - Read when present [B:2] (it is how Arch databases carry the signature);
       never written. ``repoc`` signatures are detached files (ADR 0032); the
       database is itself signed.
   * - ``%URL%``
     - no
     - Upstream address.
   * - ``%LICENSE%``
     - yes
     - SPDX expressions, one per line, lines combined with ``AND``
       (`Package format`_). Expressions contain blanks, so the whole line is the
       value [B:2].
   * - ``%ARCH%``
     - yes
     - ``x86_64`` or ``any``.
   * - ``%BUILDDATE%``
     - yes
     - Seconds since the epoch.
   * - ``%PACKAGER%``
     - yes
     - As in ``.PKGINFO``.
   * - ``%REPLACES%``, ``%CONFLICTS%``, ``%PROVIDES%``, ``%DEPENDS%``,
       ``%OPTDEPENDS%``, ``%MAKEDEPENDS%``, ``%CHECKDEPENDS%``
     - no
     - One relation per line [B:2][B:5]. ``%DEPENDS%`` includes the soname
       relations of the package (`Soname scan`_), which is what lets the closure
       walk work from the database alone (ADR 0031).

For a recipe archive entry the relations come from the evaluated recipe:
``depends``, ``makedepends``, ``checkdepends``, ``optdepends``, ``provides``,
``conflicts`` and ``replaces`` of that package, with no soname relations (they
are only known after a build); ``%CSIZE%`` and ``%SHA256SUM%`` describe the recipe
archive [F].

The ``files`` entry is ``%FILES%`` followed by the paths of the package, sorted,
directories with a trailing ``/``, no leading ``./``, and an empty line
[B:5][P:6]. It has no ``%BACKUP%`` section [B:5].

Updating a database
-------------------

``repoc-add`` takes package files (or recipe
archives) and a database file [B:5]:

#. Take the lock ``<db>.lck`` (create with ``O_EXCL``; ``-w`` waits).
#. Read the existing database, if any.
#. For each given file, run the verification of `Verification of a package
   file`_ (and the signature check, when the file has a ``.sig`` and the trust
   store has keys). For a ``core`` database also run the license check
   (`License engine`_) on the package: the license expression must be accepted
   without any allow-list and the notices must be present.
#. Replace the entry of the same name, or add one. ``-n`` skips a name already
   present; ``-p`` refuses a lower version.
#. Run the closure walk over the new set of entries when the database is
   ``core`` (`Closure walk`_). A violation aborts: the database file is not
   written.
#. Write the new files to temporary names in the same directory, ``fsync``,
   rename into place, and set the ``.db`` links.
#. With ``--sign``, write the ``.sig`` files (`Signatures and keys`_).

``repoc-remove`` deletes entries by name. Neither form changes the package files
unless ``-R`` was given.

Client use
----------

``-Sy`` downloads ``<repo>.db`` and ``<repo>.db.sig`` for each enabled repository
with a conditional request, verifies them (`Signatures and keys`_), stores them
under ``var/lib/repoc/sync/``, and parses them into memory. For ``core`` it runs
the closure walk over the new database, so that a mirror that serves a database
with a dependency outside ``core`` is refused even when no keys exist (ADR 0031).
A database whose newest entry time is older than that of the database it would
replace is refused as a rollback [F]; the check is a design extension and its
limits are in `Signatures and keys`_.

Local database
==============

The installed packages are recorded under ``var/lib/repoc/local/`` in the layout
of the pacman local database [B:3]:

* ``ALPM_DB_VERSION`` holds the text ``9`` and a newline [B:3]. The file name
  and content are kept as they are, so that a file in this layout is readable by
  other tools that know it. A Curve name for this marker is not needed.
* One directory ``<name>-<fullver>`` per package [B:3].
* In it: ``desc``, ``files``, ``mtree`` (the gzip-compressed ``.MTREE`` of the
  package, byte for byte) and ``install`` (the ``.INSTALL``, when the package has
  one) [B:3].

``desc`` sections, in this order [B:3]: ``%NAME%``, ``%VERSION%``, ``%BASE%``,
``%DESC%``, ``%URL%``, ``%ARCH%``, ``%BUILDDATE%``, ``%INSTALLDATE%``,
``%PACKAGER%``, ``%SIZE%``, ``%REASON%`` (only for a package installed as a
dependency, value ``1``), ``%GROUPS%``, ``%LICENSE%``, ``%VALIDATION%``,
``%REPLACES%``, ``%DEPENDS%``, ``%OPTDEPENDS%``, ``%CONFLICTS%``, ``%PROVIDES%``,
``%XDATA%``. ``makedepends`` and ``checkdepends`` are not stored [B:3].
``%XDATA%`` holds every ``xdata`` entry of the package [B:3][B:8], so the
extension entries of `The .PKGINFO file`_ survive installation.
``%VALIDATION%`` lists how the package was validated: ``none``, ``sha256`` and a
value for a verified signature; the value pacman uses for its signatures is
``pgp`` [B:3], and the Curve value is ``ed25519`` (P14).

``files`` holds ``%FILES%`` (every path, sorted, directories with a trailing
``/``) and, when the package has backup files, ``%BACKUP%`` with one
``path TAB hash`` per file [B:3]. Arch writes an MD5 sum; ``repoc`` writes the
SHA-256 sum of the file as installed (64 hex digits) and reads either form, told
apart by length [F]. The hash is what `Backup files`_ compares.

All writes to the local database go through one function that writes a
temporary directory and renames it, so that a power loss leaves the old record
or the new one [F].

Soname scan
===========

The scan has two parts: reading ELF files, and turning sonames into relations.

ELF reader
----------

``elf.c`` reads what is needed from the file bytes without a library [F]
(``libelf`` is under a copyleft license; the format is fixed and short):

#. Check the magic, the class (32 or 64 bit), and the data encoding (little
   endian only in version 1). Refuse a file shorter than its headers.
#. Read the program headers (the count is limited to 512, the table must lie
   within the file). Record ``PT_INTERP`` (a link-editor path), ``PT_LOAD``
   segments and ``PT_DYNAMIC``.
#. If there is no ``PT_DYNAMIC``, the file is static: report it as such and
   stop.
#. Read the dynamic entries until ``DT_NULL`` (at most 4,096). Take
   ``DT_STRTAB`` and ``DT_STRSZ``; translate the ``DT_STRTAB`` address to a file
   offset with the ``PT_LOAD`` segment that contains it.
#. For each ``DT_NEEDED``, and for ``DT_SONAME``, ``DT_RPATH`` and ``DT_RUNPATH``,
   read the string at the offset (it must end inside the string table).

Every offset and length is checked against the file size; any failure is an error
for this file, reported by path, and does not stop the scan of the other files.
The reader needs no section headers, so it works on stripped files. Files that
are ELF by magic but not ``ET_DYN`` or ``ET_EXEC`` (object files, core files)
are ignored, with a warning when found in a package.

File content comes from the disk (``pkgdir``) when the worker scans, and from
the archive entry when ``-Qk`` or ``repoc-lint`` re-scan a finished package. An entry
is read into memory up to a limit (128 MiB, configurable); a larger ELF is
reported as "not scanned" and is a warning, not an error.

Sonames to relations
--------------------

The relation form is the observed one [B:1][B:2][P:3]:

* A soname ``libz.so.1`` is split at the first ``.so`` that is followed by the end
  of the string or a ``.``: the name ``libz.so`` and the version ``1``. The
  relation is ``libz.so=1-64``: name, ``=``, version, ``-``, the number of bits of
  the ELF class (``64`` or ``32``) [B:2: ``libasan.so=8-32``].
* A soname without a version, such as ``libwlroots-0.20.so``, gives the relation
  ``libwlroots-0.20.so=libwlroots-0.20.so-64``: the whole soname takes the place
  of the version [B:2][P:3].
* The form with a library-directory prefix (``lib:libz.so.1``) is not used in
  Arch's data [B:2] and is not used by ``repoc``.

``provides``: every ELF with a ``DT_SONAME`` under a directory of ``LIB_DIRS``
(default ``usr/lib``) gives one provision [F]. ``depends``: every ``DT_NEEDED``
of every ELF of the package is looked up:

#. If another ELF of the same package has that ``DT_SONAME``, the need is internal
   and gives no relation (a private library may live in any directory) [F].
#. Otherwise the relation is looked up among the ``provides`` of the packages
   installed in the build container (the local database of the worker). If a
   package provides it, the relation is added to ``depend`` (once) [P:4][B:1].
#. If nothing provides it, the build fails with the soname and the file that needs
   it. This is the "undeclared library" check of R9 and ADR 0031: a package built
   against a library that no package provides cannot be indexed.

Static linking is not visible to the scan (ADR 0031, consequences). The scan
lists the files that are static executables in its report; the link flags are in
``.BUILDINFO`` (`The .BUILDINFO file`_). Scripts are not scanned.

The relation lookup uses ``provides`` only; it does not check the version of the
provider beyond equality of the relation string, which is how the observed
dependencies behave (the relation is an exact ``=``) [B:2].

License engine
==============

The license engine has four parts: the expression parser and evaluator, the
policy file, the checks of a package, and the closure walk. R4, R5, R6, R9 and R10
are met here. It is small code that decides what enters ``core``, so every part
is covered by tests (`Test plan`_).

Expression parser
-----------------

An SPDX license expression has this grammar [F: written from the shape of the
SPDX expression syntax; no text of the specification was copied]::

   expression  = or-expr
   or-expr     = and-expr { " OR " and-expr }
   and-expr    = with-expr { " AND " with-expr }
   with-expr   = simple [ " WITH " exception-id ]
   simple      = license-id [ "+" ] | licenseref | "(" expression ")"
   licenseref  = [ "DocumentRef-" idstring ":" ] "LicenseRef-" idstring
   license-id  = idstring
   idstring    = 1*( ALPHA / DIGIT / "." / "-" )

* Precedence: ``WITH`` binds tighter than ``AND``, which binds tighter than ``OR``.
* ``AND``, ``OR`` and ``WITH`` are upper-case only; a lower-case operator is a
  syntax error. Identifiers are matched case-insensitively.
* Blanks: one or more blanks around an operator; none inside an identifier. A
  leading or trailing blank is ignored.
* Limits: the string is at most 4,096 bytes, nesting at most 32, and the tree at
  most 1,024 nodes. A longer input is an error, not a truncation.
* A ``DocumentRef-`` form is refused (no document context exists).
* Legacy values of Arch [B:2] are handled in two ways. A value such as
  ``custom:BSD`` does not parse (the colon is not allowed). A value such as ``GPL``,
  ``BSD`` or ``Apache`` parses as an identifier that no policy record names, so it
  is *unknown* (rank 3 in `Verdicts`_). In a ``core`` or ``repoc-lint`` context a value that does not
  parse is a syntax error; in a foreign repository it becomes the unknown
  identifier ``<unparsed>``, so that ``repoc`` can read an Arch database in the
  test container without failing.

The output is a tree of nodes ``atom`` (an identifier, with the ``+`` flag, the
optional exception, or a ``LicenseRef``), ``and`` and ``or``. A ``+`` on a GPL,
LGPL, AGPL or GFDL identifier is rewritten to the ``-or-later`` identifier, and a
bare deprecated identifier of the same families (``GPL-2.0``, ``LGPL-2.1``) to
the ``-only`` one, so that the policy file needs one spelling [F]. For another
identifier ``X+`` is classified as ``X`` and the lint warns.

Normalization is a fixed table of the deprecated identifiers of those four
families (about forty entries), kept in the source. The full SPDX list is not
embedded: ``repoc`` does not need it to decide, because classification is by the
policy file (below). The list can be embedded later for a "not an SPDX identifier"
warning; its data are CC0-1.0 [B:13, repository data not yet checked for a
license file] and would be re-verified at that time.

Policy file
-----------

The machine-readable counterpart of ``docs/license-policy.rst``. The file is
``license-policy.conf``, installed as ``usr/share/repoc/license-policy.conf``
(P8). Text, UTF-8, one record per line; ``#``
starts a comment; blank lines are ignored. A record is a verb, blanks, and the
rest of the line [F]. The verbs reuse the words of the license policy and of
ADR 0019 (permitted, prohibited, exception, notice).

.. list-table::
   :header-rows: 1
   :widths: 24 76

   * - Record
     - Meaning
   * - ``permitted <atom>``
     - The atom is permitted. An atom is an identifier or ``<id> WITH <exception>``;
       the rest of the line is the atom, with blanks as written. Repeated for
       each atom.
   * - ``prohibited <pattern>``
     - Identifiers that match the pattern are copyleft. ``*`` matches any run of
       characters. Matching is case-insensitive.
   * - ``exception <package> <scope> <atom>``
     - The license in ``<atom>`` is accepted for the package, in the scope
       ``shipped``, ``build-time`` or ``test-time``, as in the "License
       exceptions" table of ``docs/license-policy.rst``. The package is a
       name, or ``*`` for tools that live outside any package (not used
       in ``core``).
   * - ``notice <package> <path> [marker <text>]``
     - The package MUST contain the regular file ``<path>`` (relative to the
       root, shell-style ``*`` allowed in the last component), non-empty. With a
       marker the file MUST contain the text (at most 256 bytes, searched in the
       first 1 MiB of the file).
   * - ``repository <name> <kind>``
     - ``binary`` or ``recipes`` (`Repositories and databases`_).

Draft content derived from ``docs/license-policy.rst`` (package names are
illustrative; the actual names are those of the recipes):

.. code-block:: text

   # permitted licenses
   permitted   MIT
   permitted   BSD-2-Clause
   permitted   BSD-3-Clause
   permitted   ISC
   permitted   0BSD
   permitted   Apache-2.0
   permitted   Apache-2.0 WITH LLVM-exception
   permitted   Zlib
   permitted   Unlicense
   permitted   CC0-1.0
   permitted   NCSA
   permitted   bzip2-1.0.6
   permitted   LicenseRef-Public-Domain

   # copyleft
   prohibited  GPL-*
   prohibited  LGPL-*
   prohibited  AGPL-*
   prohibited  MPL-*
   prohibited  EPL-*
   prohibited  CDDL-*
   prohibited  EUPL-*
   prohibited  CC-BY-SA-*
   prohibited  OSL-*

   # exceptions (docs/license-policy.rst)
   exception   linux                shipped     GPL-2.0-only
   exception   linux-api-headers    shipped     GPL-2.0-only WITH Linux-syscall-note
   exception   credere-diff         shipped     BSD-1-Clause
   exception   credere-diff         shipped     Caldera-no-preamble
   exception   credere-awk          shipped     LicenseRef-Lucent-awk
   exception   python               build-time  PSF-2.0
   exception   perl                 build-time  Artistic-1.0-Perl
   exception   perl                 build-time  GPL-1.0-or-later

   # notices (ADR 0014, 0026, 0039)
   notice      credere-diff  usr/share/licenses/credere-diff/diffreg.notice  marker <text>
   notice      credere-diff  usr/share/licenses/credere-diff/patch.notice    marker <text>
   notice      credere-awk   usr/share/licenses/credere-awk/awk.LICENSE      marker <text>

   repository  core   binary
   repository  extra  recipes
   repository  rev    recipes

The policy file is part of a ``repoc`` release and is covered by its package
signature. A user cannot widen it: the only user input is the allow-list in the
configuration (`Allow-list and acceptance`_). The file is parsed with the same
code in the tools and the tests. A syntax error stops ``repoc`` with the
configuration status.

Verdicts
--------

Every atom gets a *rank*, and the rank of a tree is computed bottom up:

.. list-table::
   :header-rows: 1
   :widths: 8 24 68

   * - Rank
     - Name
     - Atom is
   * - 0
     - permitted
     - matched by a ``permitted`` record (identifier and exception together, or
       the identifier alone when the atom has no exception).
   * - 1
     - excepted
     - matched by an ``exception`` record for this package and a scope that the
       context allows.
   * - 2
     - allowed
     - matched by the user's allow-list (client only, never in ``core`` checks).
   * - 3
     - unknown
     - not matched by any rule above and by no ``prohibited`` pattern.
   * - 4
     - copyleft
     - matched by a ``prohibited`` pattern and by no rule above.

``AND`` takes the worst (highest) rank of its operands; ``OR`` takes the best
(lowest). The ranks are tried for an atom in the order 0, 1, 2, 4, 3, so that a
permitted identifier is never reported as copyleft. A ``LicenseRef-`` atom is
unknown unless a ``permitted`` or ``exception`` record names it. The verdict of a
package is acceptable for ``core`` when its rank is at most 1, and acceptable for
another repository when its rank is at most 2.

The *context* of an evaluation says which exception scopes count: ``shipped`` for
a package reached through ``depends`` or a soname relation or installed on its
own, ``build-time`` for a package reached only through ``makedepends`` or
``checkdepends``, ``test-time`` for none in ``core``. A package whose only
exceptions are ``build-time`` is a build tool: it may be a ``core`` package, and
the closure walk fails if a ``shipped``-context edge reaches it.

A verdict names the atoms that decided it, so that an error can say "``X``
is copyleft" and a table can show it.

Allow-list and acceptance
-------------------------

R6 and ADR 0019 rule 3. The allow-list (configuration key ``AllowLicense``, P7) is a list
of patterns of atoms, with ``*`` as a wildcard, for example ``GPL-3.0-or-later``
or ``LGPL-*``. A pattern ``*`` accepts every license.

* Applies to every package that is not from ``core``: a package from ``extra`` or
  ``rev``, a package given to ``-U``, and a package built by ``repoc-build -i``.
* A package is acceptable when its rank, computed with the allow-list, is at most
  2. A package that fails is refused with the names of the atoms; **there is no
  prompt**, and ``--noconfirm`` does not accept licenses. The only way to accept is
  to edit the configuration (ADR 0019 rule 3, "never with a prompt that can be
  skipped").
* The check is done before any download of a recipe archive or package and again
  before extraction, using the verified database entry and then the package's own
  ``.PKGINFO``; a difference between the two is an error (the entry and the
  package disagree).
* Packages of ``core`` are evaluated without the allow-list. A ``core`` package
  that fails the policy file (a corrupted or malicious mirror) is refused whatever
  the allow-list says.
* With ``-p`` (and in ``repoc-lint --table``) the license table is printed and nothing is
  changed. One row per package: name, version, repository, license expression,
  rank name, and the allow-list pattern or policy record that decided it.
  Example (illustrative):

  .. code-block:: text

     name      version  repo   license             verdict
     gawk      5.3.2-1  extra  GPL-3.0-or-later   allowed by allow-list: GPL-3.0-or-later
     readline  8.3-1    rev    GPL-3.0-or-later   refused: copyleft, not in the allow-list

Closure walk
------------

ADR 0031 gives the edges. The walk is run by ``repoc-lint --closure``, by the database
operation for ``core``, by the client at ``-Sy`` for ``core``, and by the recipe
lint against the enabled databases (`Evaluation`_).

Input: a set of databases (at least ``core``, possibly others, to name where an
offender lives), the policy, and a start set. The start set is every package of
``core`` (database check), or one recipe or package (lint).

For each package ``P`` of the start set, depth first, with a visited set [F]:

#. For each relation of ``P``: ``depends`` and the soname relations in it
   (``edge = runtime``); ``makedepends`` and ``checkdepends``
   (``edge = build``); and for ``core`` packages ``optdepends`` (``edge =
   runtime``, with the description removed). The ``provides`` of a package are not
   edges; they are how a relation is resolved.
#. Resolve the relation in ``core`` only: the candidates are the packages of
   ``core`` whose name equals the relation's name, or that provide it, with the
   version in range (`Version comparison`_). All candidates are walked, not
   only the one that the client would choose, because a later database may
   change that choice.
#. If there is no candidate in ``core``: look in the other databases for a
   provider, and report ``P -> relation (provided only by <repo>:<package>)``
   if one exists, otherwise ``P -> relation (no provider)``. For an ``optdepends``
   entry the report is "must be a ``core`` package or be removed".
#. For each candidate ``Q``: check ``Q``'s license verdict in the context of the
   edge. A rank above the limit is a violation, with the path from the start
   package. A ``build``-only package reached by a ``runtime`` edge is a violation.
#. Walk ``Q`` unless it was visited (the visited key includes the edge context, so
   a package reached first through a build edge is walked again for a runtime
   edge).

The walk is linear in the number of packages and relations. The result is the list
of violations; the walk stops at the first violation only in ``--quiet`` mode.
``extra`` and ``rev`` packages are not walked (ADR 0031: the closure rule applies
to ``core``); their licenses are checked by the allow-list.

Package checks
--------------

Run by the worker's finalize step, by ``-Qk`` for package files, by ``repoc-lint``, and by
the database operation. For a package:

#. The ``license`` lines parse; for ``core`` the verdict is acceptable with
   context ``shipped`` (or ``build-time`` for the exception-only build tools).
#. **Notices** (R10). For every ``notice`` record of the policy for this package:
   the path matches a regular file of the archive (its size from the entry), it
   is not empty, and the marker, if given, is found. In addition, a ``core``
   package with data files MUST contain at least one non-empty regular file under
   ``usr/share/licenses/<pkgname>/`` [B:1][F]; the license conditions of the
   permitted licenses require the notice to travel with binaries, and the rule is
   easy to check. For another repository a missing license file is a warning.
#. **Soname scan** is consistent with the metadata: the relation of each
   ``DT_NEEDED`` of every ELF file of the package either is provided by another
   ELF file of the package or appears in ``depend``. A mismatch means that the
   package was not built by ``repoc``, or that its metadata was changed, and is an
   error in ``core``.
#. **License of the contents.** ``repoc`` cannot read the legal text of the files.
   The check is on declared data only, which is why the notice and the soname
   checks matter.

Verification of a package file
==============================

``-Qk`` and the database commands share one routine, ``pkg_open_verified``. It
reads the file once, with libarchive, and applies these checks; the first failure
stops it and is reported with the path and the reason [F]:

#. Size limits: the file at most 8 GiB (configurable), at most 1,000,000 entries,
   at most 64 GiB of uncompressed data. These bound decompression bombs.
#. The first four entries that start with ``.`` are the metadata entries and no data entry
   starts with ``.``; the order of the metadata entries is as in the table of
   `Package format`_ (for packages built by ``repoc``; a foreign package is
   accepted in any order).
#. ``.PKGINFO`` is at most 1 MiB, each line at most 64 KiB, UTF-8, ``key = value``
   form, valid values (`Package format`_, character rules). The file name of the
   package agrees with ``pkgname``, ``pkgver`` and ``arch``.
#. Every path is relative, has no ``..`` or empty component, no ``NUL``, at most 4,096
   bytes; no two entries have the same path; every entry is a regular file, a
   directory or a symbolic link; the ``mode`` has only permission and set-id bits;
   a symbolic link target is not empty and at most 4,096 bytes.
#. ``.MTREE``: decompresses; every keyword is in the accepted set; every entry of
   the archive has a line with the same type, mode, owner, size, link target and
   time, and every file a ``sha256digest`` equal to the SHA-256 of its content (the
   routine computes the sums while it reads); no line has no entry. The
   metadata files themselves are checked against the ``.MTREE`` lines for them.
#. ``size`` of ``.PKGINFO`` equals the sum of the regular files.
#. Backup files named by ``backup`` exist in the archive as regular files.
#. For a ``core`` package or a ``repoc-lint`` run, the license checks of `Package checks`_.

A package without ``.MTREE`` (a foreign package) passes the checks that need no
``.MTREE`` and is flagged as unchecked in its local database entry
(``%VALIDATION%`` has no ``sha256`` for the files).

Client operations
=================

The client is the largest part of ``repoc`` (work item W8). Its rules follow the
observable behavior of pacman where that is an existing convention [B:6][B:12];
differences are marked.

Resolution
----------

Input: the targets, the local database, the enabled sync databases in
configuration order, the options. The resolver builds two hash tables per
database, by name and by provided name (including soname relations), so that
one lookup costs one hash probe plus the provider list [F].

#. **Targets.** A target is ``name``, ``repo/name``, a group name (``-S`` only;
   it expands to the packages of the group), or for ``-U`` a file name. A name
   that several repositories provide takes the first repository in
   configuration order, and inside it the highest version [B:12].
#. **Providers.** A relation that no package of that name satisfies is resolved
   through ``provides``: the candidates are the packages whose provision matches
   (`Version comparison`_). One candidate is taken. Several: the first repository in
   configuration order, then the lowest package name in byte order, and a note
   names the choice. There is no question (pacman asks) because a prompt would
   hide a choice from a script [F].
#. **Expansion.** For each package to install, each relation of ``depends``
   (including soname relations) is satisfied by, in order: a package already in
   the transaction, an installed package that stays, or a new candidate that
   joins the transaction. Optional dependencies are listed in the plan and are not
   installed. A relation that cannot be satisfied stops the resolution and the
   report prints the chain from the target.
#. **Conflicts.** For each package of the transaction, each ``conflicts`` relation
   is matched against the packages that will be installed after the transaction
   (installed ones that stay, plus the transaction's) and against the package's
   own ``provides``; a name is a conflict with itself only when it names another
   package. A conflict with an installed package is removed from the plan when the
   incoming package ``replaces`` it (from a sync repository only; ``-U`` does not
   process ``replaces``), and is otherwise an error [F]. The plan lists what is
   removed.
#. **Build targets.** A target that comes from a recipes-only repository becomes a
   build (below); its ``makedepends`` and, unless ``--nocheck``, ``checkdepends``
   are resolved the same way as ``depends`` but into the build container, not
   into the plan for the host.
#. **Order.** The installation order is a topological sort of ``depends`` edges
   (a package after the packages it needs). A cycle is broken at the edge whose
   package has the fewest ``depends``, with a warning. Removal order is the
   reverse.
#. **License gate.** For every package that does not come from ``core``,
   `Allow-list and acceptance`_ runs on the plan, and the plan is refused if any
   package fails. This happens before any download.

Upgrades (``-Su``) compare each installed package with the sync entry of the same
name (`Version comparison`_), skip names in ``IgnorePkg`` and groups in
``IgnoreGroup``, and add the packages that replace an installed package. A package
is not upgraded to a version that is lower; ``-U`` installs any version (downgrade)
without question.

Removal (``-R``) refuses when a package outside the removal set depends on a
removed package, unless ``-d``; ``-c`` adds the dependents to the set; ``-s`` adds
packages that were installed as dependencies (``%REASON%``), are not required
by any package that stays, and are not explicit; ``-u`` removes only such packages.
A name in ``HoldPkg`` is not removed without ``--noconfirm`` being absent and a
confirmation [B:14].

Builds from recipes
-------------------

For a target of a recipes-only repository the client, in this order [F]:

#. Evaluates the license gate on the database entry (`Allow-list and
   acceptance`_).
#. Downloads the recipe archive and its ``.sig``, verifies them (`Signatures and
   keys`_) and the SHA-256 sum of the database entry, and unpacks the archive into
   a work directory.
#. Evaluates the recipe in the sandbox and checks that the result agrees with the
   database entry (name, version, license, relations): a recipe that does not
   match its signed entry is refused.
#. Runs the build (`Build driver`_) with the dependency list from the plan.
#. Verifies the built package (`Verification of a package file`_), places it in
   the package cache, and continues as if it had been given to ``-U``, with the
   repository recorded as the recipes repository (for the allow-list).

The built package is never published by this path: ``repoc`` has no operation that
uploads, and the database operation refuses packages whose ``origin`` entry
(P10) names a recipes repository when the target database is declared
``binary`` by the policy (`Repositories and databases`_). This is R8: Curve distributes no
binary of ``extra`` or ``rev``.

Transaction
-----------

A transaction is the unit of ``-S``, ``-U`` and ``-R``. Steps:

#. **Lock.** Create ``var/lib/repoc/db.lck`` with ``O_CREAT|O_EXCL`` and write the
   process ID and the boot identifier. A held lock fails with the lock status
   (`Error handling`_). A lock whose process does not exist and whose boot
   identifier equals the current one is stale; it is reported and removed only with
   an explicit option [F].
#. **Plan and confirm.** Print the plan; unless ``--noconfirm``, ask.
#. **Fetch.** Download missing files (``ParallelDownloads`` at a time) to
   ``var/cache/repoc/pkg/`` under a temporary name; verify size, SHA-256 against the
   database entry, and signature; rename into place. A file in the cache whose
   verification fails is deleted.
#. **Integrity pass.** Open every package with the verification routine
   (`Verification of a package file`_) before changing the system. A failure aborts
   with nothing changed.
#. **File conflicts.** For each package, for each path (not directories): it is a
   conflict if another package of the transaction has the same path; if a package
   that stays owns it; or if it exists on the file system and no package owns it,
   unless the path matches ``--overwrite`` or the file is a symbolic link or file
   whose content equals the package's. A directory conflicts only with a non-directory
   (a symbolic link to a directory counts as a directory when the local database
   says a package owns the link). All conflicts are listed together.
#. **Log.** Append ``begin`` to the log.
#. **Per package** (removals and upgrades in plan order, then installations):

   a. ``pre_*`` scriptlet (`Scriptlets`_), unless ``--noscriptlet``;
   b. extract (below), or remove (below);
   c. write the local database entry (`Local database`_);
   d. ``post_*`` scriptlet.

#. **Log.** Append ``end``. Release the lock.

The transaction does not roll back: packages that completed stay installed. An
interruption (SIGINT, SIGTERM) is handled by finishing the file being written,
stopping, writing ``interrupted`` to the log, and exiting with the status of an
interrupted run; the local database always matches the packages whose step c
completed. A ``begin`` entry of a package without its ``end`` is reported on the
next run, with the advice to install the package again with ``--overwrite``
(pacman has the same gap; `Open questions`_ asks whether to close it).

Extraction
----------

Each package is read with libarchive in one pass. For every entry [F]:

* The path is checked again (`Verification of a package file`_). The metadata
  entries are skipped (``.INSTALL`` and ``.MTREE`` are saved for the database).
* A path that matches ``NoExtract`` is skipped, unless a ``!`` pattern re-includes it
  [B:14].
* A **regular file** is written to a temporary name in the target directory
  (``.repoc-<pid>-<n>``, mode 0600), then ``fchown`` (numeric IDs from the entry, only
  when running as root), ``fchmod`` (the mode of the entry, with set-id bits),
  the time set to the entry time, and then ``rename`` over the destination. A
  program that is running keeps its old file; a crash leaves either file complete.
* A **directory** is created if missing with the entry's mode and owner; an existing
  directory keeps its mode and owner (a package must not change ``/usr``'s mode by
  shipping it) [F].
* A **symbolic link** is created under a temporary name and renamed.
* Path resolution uses ``openat`` with ``O_NOFOLLOW`` for every component below
  the root. A component that is a symbolic link is followed only when it is a
  directory link recorded as owned in the local database; any other link in the
  path is an error (the path-traversal guard).
* Ownership is not applied when ``repoc`` does not run as root (a test or a user
  root); a note is printed once.

The ``files`` and ``mtree`` entries of the local database are written from the
package. File contents are not checked again after writing; ``-Qkk`` does that on
request.

Removal
-------

For each path in ``files`` of the old record, in reverse order: a file or link is
unlinked unless it is a backup file (`Backup files`_); a directory is removed with
``rmdir`` and a non-empty directory is left (shared directories). A missing path
is not an error. The local database directory is removed last.

Backup files
------------

A path in ``backup`` is a configuration file that the administrator may edit. The
local database keeps the SHA-256 sum of the version that was installed
(`Local database`_), and the package's ``.MTREE`` has the sum of the new version.
On installation, upgrade and removal ``repoc`` compares three sums: *old* (the
local database), *disk* (the file now) and *new* (the incoming ``.MTREE``) [F;
the observable results in B:6 are the saved file on removal; the upgrade table is
the usual one and is tested against the oracle]:

.. list-table::
   :header-rows: 1
   :widths: 22 22 56

   * - Case
     - Condition
     - Action
   * - First install
     - no old record, file absent
     - Write the new file.
   * - First install, file present
     - no old record, file exists
     - A file conflict (`Transaction`_), unless ``--overwrite`` matches.
   * - Upgrade, unmodified
     - disk = old
     - Write the new file (also when new = old).
   * - Upgrade, only the user changed it
     - disk != old, new = old
     - Keep the file on disk; write nothing.
   * - Upgrade, both changed
     - disk != old, new != old
     - Keep the file on disk; write the new file with the suffix ``.repocnew`` and print a
       warning.
   * - Upgrade, file absent
     - disk missing, old known
     - Do not recreate it; write the new file with the suffix ``.repocnew`` and warn.
   * - Removal, unmodified
     - disk = old
     - Delete it.
   * - Removal, modified
     - disk != old
     - Rename it to the same name with the suffix ``.repocsave`` and warn [B:6: the
       observed removal result is the saved file].
   * - ``NoUpgrade`` match
     - path listed in ``NoUpgrade``
     - Treated as modified.

A new file written beside a modified file takes the suffix ``.repocnew``, and a
user's file saved at removal takes the suffix ``.repocsave``.

Scriptlets
----------

A scriptlet runs in the target root with the system's own shell [B:6][F]:

#. Copy ``.INSTALL`` (taken from the package, or from the local database for
   removal) to a file under ``tmp/`` in the target root, mode 0600.
#. ``fork``. In the child: ``chroot`` to the root (when the root is not ``/``),
   ``chdir("/")`` [B:6], close all descriptors but 0-2, redirect input from
   ``/dev/null``, and ``execve`` ``/bin/sh -c '. "$1"; command -v "$2" >/dev/null
   2>&1 || exit 0; shift; "$@"' sh <file> <function> <arguments>`` with a cleared
   environment and ``PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin``
   [B:6] plus ``LC_ALL=C.UTF-8``. An absent function is not an error [B:6: only
   the functions that the file defines run].
#. Arguments: ``pre_install`` and ``post_install``: the new version. ``pre_upgrade``
   and ``post_upgrade``: the new version, then the old version. ``pre_remove`` and
   ``post_remove``: the version [B:6].
#. Output of the scriptlet goes to the terminal and the log. Paths in a scriptlet
   are relative to ``/`` of the root (``usr/bin/foo``) [B:3].
#. A ``post_*`` that returns non-zero produces a warning and the transaction
   continues [B:6]. A ``pre_*`` that returns non-zero stops that package and the
   transaction, with the failing function named [F].
#. ``chroot`` needs privilege. When ``repoc`` runs without it and the root is not
   ``/``, scriptlets are skipped with one warning (a test setting). When the root
   is ``/`` and the user is not root, ``repoc`` stops before the transaction
   starts.
#. The shell is ``/bin/sh`` of the target. A package that installs ``oksh`` must
   be installed before a package with a scriptlet; the resolver adds ``sh`` as an
   implicit dependency of any package with ``.INSTALL`` if no installed package
   provides ``sh`` [F].

Hooks (the pacman mechanism for actions on sets of files) are not in version 1
(`Open questions`_).

Signatures and keys
===================

ADR 0032 fixes the algorithm and the file extension. This section fixes the
contents.

Algorithm
---------

* Ed25519 (RFC 8032), implemented by libcrypto (``EVP_PKEY_ED25519``, the one-shot
  ``EVP_DigestSign`` and ``EVP_DigestVerify`` with no digest) [F].
* The message that is signed is the 64-byte SHA-512 digest of the file. The
  one-shot interface of libcrypto needs the whole message in memory, and packages
  are hundreds of megabytes; a digest can be computed while the file is
  downloaded. Using one digest function and pure Ed25519 over it works with any
  implementation of Ed25519 (the prehashed variant of the algorithm is not used,
  because not every library offers it). The SHA-512 sum is also the data that
  ``repoc-key --sign`` shows.

Signature file
--------------

``<file>.sig``, exactly 74 bytes [F]:

.. list-table::
   :header-rows: 1
   :widths: 14 14 72

   * - Offset
     - Length
     - Content
   * - 0
     - 2
     - Magic bytes, which identify the signature scheme and its version. Value
       pending, because it follows the name of the format (P6).
   * - 2
     - 8
     - Key identifier: the first eight bytes of the SHA-256 sum of the 32-byte
       public key.
   * - 10
     - 64
     - The Ed25519 signature.

A file of another length, or with another magic, is not a signature and is an
error. The layout is the one of ``signify`` and ``minisign`` (two bytes for the
algorithm, eight for the key, 64 for the signature), recalled from their
documentation and not verified here. The pacman convention that a signature is a
file with the suffix ``.sig`` next to the file is kept [B:5].

Trust store
-----------

The keyring is installed by ``curve-keyring`` (ADR 0032 item 3). By analogy with the
Arch keyring package, which installs three files in a directory of its own
(``<name>.gpg``, ``<name>-trusted`` and ``<name>-revoked``) [B:16], the keyring has three parts: the public keys, the list of
keys that are trusted for which repositories, and the list of revoked key
identifiers. The directory and file names are pending (P6). Content:

* **Keys.** For each key: the 32-byte public key (base64), a comment.
* **Trusted.** For each key identifier: the repositories it may sign for
  (``core``, ``rev``, ``extra``, or ``*``) and optionally a last day of validity.
* **Revoked.** Key identifiers that are never accepted. Updating the keyring
  package updates this list; a revoked key is rejected even if an older package
  still lists it as trusted.

``repoc-key --populate`` copies these into the trust store under
``etc/repoc.d/`` (``repoc-key --import`` adds a key by hand). The trust store
is read by ``repoc`` at every use.

Key file format
~~~~~~~~~~~~~~~

The key files use encodings that already exist, so they need no Curve name:

* Secret key: a PKCS#8 PEM file, encrypted with a passphrase (AES-256 and PBKDF2
  with SHA-256, written by ``PEM_write_bio_PKCS8PrivateKey``). Any OpenSSL tool
  can read it.
* Public key: base64 of the 32 raw bytes of the Ed25519 key, as the trust store
  holds it.

Verification flow
-----------------

The client verifies, in this order, before it parses or extracts anything from the
file [F]:

#. Download ``<file>`` and ``<file>.sig`` to temporary names. Compute the SHA-512 of
   ``<file>`` while it is written.
#. If ``SigLevel`` for this kind (``Package`` or ``Database``) is ``Never``: skip to 5.
#. If the ``.sig`` is absent: an error for ``Required``, a note for ``Optional``.
#. Check length and magic; find the key by identifier in the trust store; reject
   a revoked key, an expired key, and a key that is not trusted for this repository
   (the repository is the one whose entry or database named the file). Verify the
   signature over the SHA-512. Any failure is a verification error (exit status 5)
   and the files are deleted.
#. For a package or recipe archive: compare the size and the SHA-256 sum with the
   signed database entry. For the database: apply the rollback check below.
#. Rename the files into place.

``-U`` of a local file uses ``LocalFileSigLevel`` [B:14] for the file given.

SigLevel and ``Never``
~~~~~~~~~~~~~~~~~~~~~~

Until keys exist (ADR 0032 item 4) the shipped ``SigLevel`` is ``Never`` and the
only integrity checks are the SHA-256 sums of the database entries, fetched over
HTTPS. ``libcurl`` verifies the certificate chain and the host name against the
system certificate store; there is no option to turn that off in ``repoc``. The
documentation says that this is the whole guarantee while ``SigLevel`` is
``Never``.

Rollback and freshness
~~~~~~~~~~~~~~~~~~~~~~

A signature proves who wrote a file, not that it is current. Version 1 has one
check: a database whose newest entry time is older than the newest entry time of
the copy in ``var/lib/repoc/sync/`` is refused [F]. It does not detect a frozen
mirror (the same old database served again) and does not detect the removal of a
package from a database that has other, newer entries. A signed generation number
or expiry in the database would close both; it needs a field in the database that
pacman's readers do not know, and is an open question.

Error handling
==============

Reporting
---------

* Every failure prints at least one line to standard error of the form
  ``repoc: error: <message>``; a warning is ``repoc: warning: <message>``. The
  message names the object (file, package, relation, path) and the cause in plain
  words. Texts are written for ``repoc`` and are not taken from pacman.
* A message that comes from a parse error gives the file, the line and the byte
  offset when they are known.
* ``--debug`` adds the module and function and the failing system call with its
  ``errno`` text; ``-v`` adds detail to a plan.
* ``--quiet`` and ``--machine`` suppress progress and change the layout, not the
  content of errors.
* The log file gets one line per transaction step with a time stamp, the action,
  and the package.

Exit status
-----------

.. list-table::
   :header-rows: 1
   :widths: 8 24 68

   * - Status
     - Name
     - Meaning
   * - 0
     - ok
     - Everything requested was done.
   * - 1
     - failed
     - A failure that has no more specific status (for example, an operation was
       refused by the user).
   * - 2
     - usage
     - Bad command line or an operation that does not fit the targets.
   * - 3
     - configuration
     - Syntax or value error in the configuration file, the policy file or the trust
       store; a missing required file.
   * - 4
     - network
     - A download failed: connection, timeout, HTTP error, TLS error.
   * - 5
     - verification
     - A checksum, signature, ``.MTREE`` or format check failed; a package is
       malformed or unsafe.
   * - 6
     - policy
     - The license policy refused a package: not accepted, closure violation,
       missing notice, undeclared soname.
   * - 7
     - resolution
     - Unsatisfiable dependency, unresolvable conflict, held package.
   * - 8
     - build
     - A recipe function failed, the sandbox could not start, a resource limit was
       hit, a build output failed its checks.
   * - 9
     - lock
     - The database lock is held, or the lock could not be taken.
   * - 10
     - system
     - File system, memory or other system failure (disk full, permission denied,
       file conflict).
   * - 127
     - unsatisfied
     - ``-T``: a dependency is not satisfied (the pacman convention [B:15]).
   * - 130, 143
     - interrupted
     - SIGINT, SIGTERM (128 plus the signal number).

With several targets (``-Qk``, ``repoc-lint``), every target is processed and reported,
and the exit status is that of the first failure.

Principles
----------

* **No partial state outside a transaction step.** Files are written under temporary
  names in the destination directory and renamed. Databases and the local database
  are written to a temporary name and renamed. A crash leaves complete old or
  complete new files, plus ``repoc``'s temporary names, which the next run
  reports and removes under the lock.
* **Check before change.** Resolution, license gate, download, verification and
  conflict check all complete before the first file of the system is touched
  (`Transaction`_).
* **Fail closed.** A value that cannot be parsed, an unknown policy verb, a
  signature of the wrong length: refuse. The one place that is lenient is the
  reading of foreign databases and packages, and it is lenient in what it
  accepts, never in what it writes.
* **Bounded input.** Every reader has limits (sizes, counts, nesting, line length)
  and reports the limit that was exceeded. No reader allocates from a length that
  it has not compared with the remaining input.
* **Memory.** Allocation goes through wrappers that report failure and stop the
  program with the memory status of the system status (10); a library function
  that returns an error code returns it to the caller.
* **Errors as values.** Functions return ``0`` or a negative error code from one
  enumeration and fill a small error record (code, object, detail). The command
  line layer maps the code to an exit status and prints the message. Library
  modules never print.
* **Signals.** The handlers set a flag; the long loops (download, extraction, build
  wait) check it between steps. Child processes (the container, scriptlets) are
  sent SIGTERM and then SIGKILL after a delay, and the container is removed by
  its identifier (`Podman backend`_).
* **Temporary files.** Created with ``mkstemp`` or ``O_EXCL`` in a directory owned
  by the user of ``repoc``; never under a shared ``/tmp`` name that can be guessed.

Module layout and sizes
=======================

Language rules (ADR 0002, ADR 0029)
-----------------------------------

* C99, built with the compiler of the Phase 3 image: ``-std=c99 -Wall -Wextra
  -Werror -pedantic``. POSIX 2008 interfaces are used where C99 has none
  (``openat``, ``fstatat``, ``mkstemp``, ``clock_gettime``, ``chroot``);
  Linux-only interfaces (``openat2``, ``getrandom``) only behind a feature test
  with a fallback.
* No dependency that is not in the image and not on the permitted list
  (`Dependencies`_). No Rust, no scripting language, and no code generator at
  build time. The one generated file is the optional table of SPDX identifiers
  (`Expression parser`_), produced by a script that is not part of the build.
* No bash, no GNU make extension: the build files are plain ``make`` (the ``make``
  of Curve) and POSIX ``sh``.
* Library code returns error codes and never prints or exits, except the
  allocation wrappers (`Error handling`_). One thread; downloads use
  ``curl_multi``. ``fork`` and ``exec`` are used for children, never ``system`` or
  ``popen`` with a composed string.
* Sanitizer builds (``-fsanitize=address,undefined``) and fuzz builds of the
  parsers are part of the test setup, not of the release (ADR 0029
  consequences).

Source tree
-----------

The tree is the ``repoc`` repository, with the library modules under ``src/``,
the programs under ``src/cmd/``, tests under ``test/``, and the harness and
worker shell texts under ``src/sh/`` (kept as C string constants at build time by
a ``sed`` script, so that no file has to be found at run time) [F].

Modules
-------

Line counts are estimates of C source and headers, comments and blank lines
excluded, tests excluded. They are meant to size the work items, not to bound
them.

.. list-table::
   :header-rows: 1
   :widths: 18 10 56 8 8

   * - File
     - Layer
     - Content
     - Lines
     - Item
   * - ``util.c``
     - common
     - Allocation wrappers, buffers, string lists, safe path functions, atomic
       file write, lock file, log, error record.
     - 950
     - W5
   * - ``vercmp.c``
     - formats
     - ``[epoch:]pkgver-pkgrel`` parse and compare; relation parse and match.
     - 600
     - W5
   * - ``kv.c``
     - formats
     - ``key = value`` files (``.PKGINFO``, ``.BUILDINFO``); ``%SECTION%`` files
       (``desc``, ``files``).
     - 450
     - W5
   * - ``mtree.c``
     - formats
     - mtree reader and writer (the subset of `The .MTREE file`_), path escapes.
     - 450
     - W5
   * - ``spdx.c``
     - formats
     - Expression parser, normalization table, evaluation.
     - 650
     - W5
   * - ``policy.c``
     - formats
     - Policy file parser, atom classification, allow-list patterns.
     - 450
     - W5
   * - ``conf.c``
     - formats
     - Configuration parser, defaults, repository sections.
     - 450
     - W5
   * - ``pkg.c``
     - objects
     - Package model; reading and verifying with libarchive; archive writer;
       ownership table.
     - 950
     - W5
   * - ``recipe.c``
     - objects
     - Harness runner, record parser, recipe model, recipe lint,
       ``--printsrcinfo`` output.
     - 650
     - W5
   * - ``fetch.c``
     - ops
     - ``libcurl`` downloads, cache, checksum, signature flow.
     - 550
     - W6
   * - ``build.c``
     - ops
     - Build driver and worker, phases, finalize.
     - 900
     - W6
   * - ``sandbox_podman.c``
     - ops
     - Podman command line, cleanup by identifier.
     - 450
     - W6
   * - ``sandbox_userns.c``
     - ops
     - User-namespace sandbox (ADR 0033 item 2; later).
     - 900
     - W6, later
   * - ``elf.c``
     - formats
     - ELF reader, soname relations.
     - 450
     - W7
   * - ``sig.c``
     - formats
     - Signature file, key files, sign and verify (``libcrypto``), trust store.
     - 450
     - W7
   * - ``db.c``
     - objects
     - Sync database and file database read and write, database update.
     - 800
     - W7
   * - ``closure.c``
     - objects
     - Relation resolution in ``core``, the closure walk, the report.
     - 500
     - W7
   * - ``lint.c``
     - objects
     - Package checks: notices, soname consistency, verdicts, table output.
     - 650
     - W7
   * - ``key_main.c``
     - program
     - ``repoc-key``.
     - 300
     - W7
   * - ``localdb.c``
     - objects
     - Local database read, write, queries, backup sums.
     - 650
     - W8
   * - ``resolve.c``
     - ops
     - Resolver, conflicts, ordering, upgrades.
     - 1000
     - W8
   * - ``trans.c``
     - ops
     - Transaction, extraction, removal, backup files, file conflicts.
     - 1500
     - W8
   * - ``scriptlet.c``
     - ops
     - Scriptlet execution.
     - 250
     - W8
   * - ``query.c``
     - ops
     - ``-Q``, ``-S``, ``-F`` output, search, info.
     - 500
     - W8
   * - ``cli.c``, ``main.c``
     - program
     - Option parsing, operation dispatch, output, confirmation.
     - 1000
     - W5 to W8
   * - **Total**
     -
     - Without the user-namespace sandbox.
     - **15,550**
     -
   * - **Total**
     -
     - With it.
     - **16,450**
     -

By work item, without the user-namespace sandbox: W5 5,600; W6 1,900; W7 3,150;
W8 3,900; the command line 1,000 grows across all four. The research estimate was
about 11,000 lines; this one counts the ELF reader, the signature code, the mtree
subset, the policy engine and the key tool as modules of their own, which the
earlier figure did not. The tests are estimated at 9,000 to 11,000 lines of C
and shell, plus the corpus files.

Dependency between modules
--------------------------

.. code-block:: text

   util
    ├─ vercmp ── kv ── mtree ── spdx ── policy ── conf ── elf ── sig
    │                   │
    │                   └─ pkg ── recipe
    │                        ├─ db ── closure ── lint
    │                        ├─ localdb
    │                        └─ fetch
    ├─ build ── sandbox_podman, sandbox_userns
    └─ resolve ── trans ── scriptlet
                   └─ query
   cli, main  ── everything above;   key_main ── sig, util

The formats and objects layers have no process, network or file-system side effects
beyond the reading and writing of the files they are given, so that the tests
run them with no container.

Dependencies
============

Libraries linked into ``repoc``
-------------------------------

.. list-table::
   :header-rows: 1
   :widths: 18 16 30 36

   * - Library
     - License
     - Used for
     - Notes
   * - libarchive 3.8.11
     - BSD-2-Clause (some files BSD-3-Clause, public domain; Apache-2.0 for the
       BLAKE2 files)
     - Reading and writing tar, the mtree reader, gzip and zstd filters, source
       archive extraction.
     - Verified in ``audit/license-verification.rst``. Built with
       ``--disable-acl``; the ACL and extended-attribute calls are not used.
   * - libzstd 1.5.7
     - BSD-3-Clause (dual: also GPL-2.0-only; used under the BSD terms)
     - Compression, through libarchive.
     - Audit entry says "BSD".
   * - zlib 1.3.1
     - Zlib
     - gzip, through libarchive.
     -
   * - liblzma 5.8.1, libbz2 1.0.8, liblz4 1.10.0
     - 0BSD, bzip2-1.0.6, BSD-2-Clause
     - Source archives in those formats, through libarchive.
     - The ``xz`` and ``lz4`` command programs are not used.
   * - OpenSSL ``libcrypto`` 3.5.2
     - Apache-2.0
     - Ed25519, SHA-256, SHA-512 and PKCS#8 key encryption.
     - Already linked by libarchive.
   * - libcurl 8.23.0
     - curl license (SPDX ``curl``; MIT style)
     - HTTPS downloads.
     - Permitted under ADR 0040. See section F of the
       `license audit <../audit/license-verification.rst>`_.
   * - the C library
     - glibc LGPL (until Phase 6); ``lovelibc`` MIT (ADR 0041)
     - Everything.
     - The program is dynamically linked; the C library is a platform
       dependency, not a ``repoc`` choice.

``repoc`` links no other library. In particular it does not use ``libelf``
(LGPL/GPL), ``gpgme`` or GnuPG (GPL), SQLite, ``readline``, or any
JSON or XML library.

Programs used at run time
-------------------------

.. list-table::
   :header-rows: 1
   :widths: 22 24 54

   * - Program
     - License
     - Used for
   * - ``/bin/sh`` (oksh)
     - public domain, ISC, BSD-3-Clause
     - Recipe harness, build phases, scriptlets (ADR 0016).
   * - ``printf`` of ``curio``
     - 0BSD
     - Printing from the harness (oksh has no ``printf`` builtin [B:11]).
   * - ``podman``
     - Apache-2.0
     - Podman sandbox backend only.
   * - ``newuidmap``, ``newgidmap``
     - shadow; license to be verified for W6
     - User-namespace sandbox only.
   * - ``strip``
     - from the build image (GNU binutils until Phase 5)
     - ``strip`` option of `Finalize`_; a build-image tool, never a ``repoc``
       dependency.

Test-time tools (never shipped)
-------------------------------

.. list-table::
   :header-rows: 1
   :widths: 30 20 50

   * - Tool
     - License
     - Use
   * - pacman, ``makepkg``, ``repo-add``, ``repo-remove``, ``vercmp``,
       ``pacman-key``, fakeroot
     - GPL
     - Oracles (ADR 0029 item 5): they validate packages and databases written by
       ``repoc``, and give expected values for version comparison. Run as black
       boxes in an Arch container under the test-time exception in the
       `license policy <license-policy.rst>`_.
   * - ALPM validators (``alpm-pkginfo``, ``alpm-buildinfo``, ``alpm-mtree``,
       ``alpm-repo-db``, ``alpm-package``)
     - Apache-2.0 OR MIT
     - Format validators, built from the crates in a Rust container.
   * - A coverage-guided fuzzer (AFL++ or honggfuzz, both Apache-2.0, to be
       verified)
     - Apache-2.0
     - Fuzzing of the parsers.
   * - GCC sanitizer runtime
     - GPL with the runtime library exception
     - ``-fsanitize`` builds, in the build image, test-time only.
   * - ``readelf`` of binutils
     - GPL
     - Oracle for ``DT_NEEDED`` and ``DT_SONAME`` in the ELF reader tests (until
       Phase 5 replaces binutils).

Test plan
=========

Test levels follow the research note (L1 units, L2 integration, L3 oracles, L4
shell, L5 init and L6 VM); this section details the ones that ``repoc`` needs.
Every test runs in rootless Podman, with the resource limits of ``docs/workspace.rst``.
Nothing runs on the host.

Unit tests (L1)
---------------

.. list-table::
   :header-rows: 1
   :widths: 18 82

   * - Module
     - Tests
   * - ``vercmp``
     - The 18 pairs of `Version comparison`_; a corpus of 100,000 generated version
       pairs (random segments, delimiters, letters, digits, epochs and releases)
       compared with ``vercmp`` of the oracle container, bit for bit; the relation
       matrix (operators, unversioned provisions); parse errors.
   * - ``kv``
     - Every ``.PKGINFO`` and ``.BUILDINFO`` of the 24 probe packages parses and
       writes back to the same text (apart from the removed comment lines);
       duplicate sections, empty sections, over-long lines, NUL bytes.
   * - ``mtree``
     - Round trip of the 24 probe ``.MTREE`` files (read, write, compare the meaning,
       not the text); escape table over all 256 byte values against the probe
       [B:9]; every keyword error; ``/set`` and ``/unset``; the odd names of the
       probe package.
   * - ``spdx``
     - The 730 distinct license values of the real databases [B:2]: those that
       are valid expressions parse and print back; the others fail with the
       expected error in strict mode and give ``<unparsed>`` in foreign mode;
       precedence and parenthesis cases; the rank tables for ``AND`` and ``OR``;
       limit cases (length, depth, nodes).
   * - ``policy``
     - The draft policy file parses; every error line; matching of patterns and
       atoms, case rules, ``WITH`` atoms; an allow-list matrix.
   * - ``closure``
     - Synthetic databases: a chain with an offender at each depth; cycles;
       ``provides`` with and without versions; soname relations; ``optdepends`` of
       ``core``; a build-time-scope tool reached by a runtime edge; a package in
       two databases; relations that only ``extra`` or ``rev`` satisfy.
   * - ``elf``
     - Every ELF file of the Phase 3 image is read, and its ``DT_NEEDED`` and
       ``DT_SONAME`` are compared with ``readelf``; static files; stripped files;
       truncated and malformed files made by mutating real ones.
   * - ``sig``
     - The RFC 8032 test vectors for Ed25519; sign and verify; a flipped bit in the
       file, the signature or the identifier; wrong length; revoked and
       not-trusted-for-repository keys; key file round trip.
   * - ``pkg``
     - Entry rules (every rejection of `Verification of a package file`_ has a
       test package); the ownership table; hard links; set-id bits; UTF-8 rules;
       limits.
   * - ``conf``
     - The pacman-style syntax cases; ``Include``; unknown keys; limits.
   * - ``recipe``
     - The harness on recipes with each variable type, quoting, a function with a
       hyphen-free name, a syntax error, an array, a top-level command, and a
       split recipe, all with oksh as ``/bin/sh``.

Format conformance (L3, oracles)
--------------------------------

#. **Package → oracles.** Packages that ``repoc`` builds from the probe recipes
   are read by the ALPM validators (``.PKGINFO``, ``.BUILDINFO``, ``.MTREE``) and
   installed by pacman into an empty root with ``-U -dd``; ``pacman -Qk`` and
   ``-Qkk`` report no error; ``pacman -Qip`` shows the metadata. Whether the
   ``.BUILDINFO`` validator accepts the extra keys of `The .BUILDINFO file`_ is
   decided here; if it does not, the extra keys move to ``xdata`` of ``.PKGINFO``.
#. **Oracle → repoc.** The 24 probe packages and the real ``core`` and ``extra``
   databases are read by ``repoc``: ``repoc -Qk`` accepts the packages, ``-Sy`` and
   ``-Ss`` parse the 15,598 entries of the databases in under one second on the
   test host (a target, not a promise), and ``repoc -U`` installs a probe package
   into an empty root with the same result as pacman (``-Ql`` equal, local ``desc``
   equal apart from fields that differ by design).
#. **Database.** ``repoc-add`` builds a database from the probe packages; pacman uses it
   as a ``file://`` repository with ``SigLevel Never`` (``-Sy``, ``-Si``, ``-S``);
   ``repo-add`` builds one from the same packages and the two are compared entry by
   entry.
#. **Scriptlets.** The probe package with every function runs under both
   ``repoc`` and pacman; the arguments and the order of calls are compared [B:6].
#. **Backup files.** The matrix of `Backup files`_ run under both; differences
   from pacman are listed and each is either fixed or recorded as a design
   difference.

Build and reproducibility (L2)
------------------------------

* The recipes of Phases 1 to 3 (``scripts/phase{1,2,3}/recipes``) and the ``gawk``
  recipe are converted and built; each package's file list is compared with the
  Phase 3 harness result.
* Every recipe is built twice, in two containers with different times, host names
  and process IDs; ``repoc-compare`` must find the packages byte-identical (ADR
  0034). The first run of this test also decides the open points of `Archive
  writer`_ (below).
* Sandbox tests: a recipe that writes outside the mounts, one that opens a network
  connection, one that reads a host path, one that exceeds the memory limit, and one
  that runs forever. Each must fail with the build status and leave the host
  unchanged and no container behind.
* The worker with a read-only ``recipe`` mount cannot change the recipe.
* A recipe that uses ``fakeroot`` or ``autoreconf`` fails the lint.

Client integration (L2)
-----------------------

* Install, upgrade, downgrade, remove, remove with ``-s``, ``-c``, ``-u``, in an empty
  root inside a container, for chains of packages made by the build tests.
* Conflicts: file against file, file against unowned file, directory against file,
  ``replaces``, ``conflicts`` with and without the replacing package.
* Interruption: ``SIGKILL`` at each step of a transaction (by a test hook that
  stops after the named step); the next run reports the unfinished package and the
  local database is consistent.
* Lock: two processes; a stale lock.
* A repository served by a local ``file://`` and an HTTPS test server with a
  self-signed certificate: certificate failure must stop the download (also with
  ``SigLevel Never``); a truncated file; a wrong ``%SHA256SUM%``; a database from
  an older time (rollback check).

Policy and signing (L2)
-----------------------

* Every rule of ADR 0019, 0031 and 0039 has a test that builds a small repository
  and checks the result: a ``core`` package with a ``readelf``-visible link to
  ``readline`` is refused; a ``core`` package that depends on an ``extra``
  package is refused, also through ``provides`` and through a soname relation;
  ``optdepends`` of ``core`` naming ``extra`` is refused; the ``diff`` package
  without its notice is refused; a package from ``extra`` is refused without the
  allow-list and accepted with it; ``--noconfirm`` never accepts a license.
* The signing tests of `Signatures and keys`_: a package signed by a key trusted
  for another repository is refused; a revoked key; an expired key; a database
  signed and then modified; a ``.sig`` with the wrong length.

Robustness (L5-style)
---------------------

* Sanitizer builds of every unit test, run under the fuzz corpus.
* Coverage-guided fuzzing of: ``.PKGINFO``/``.BUILDINFO``, ``desc``/``files``,
  mtree, the harness records, SPDX expressions, the policy file, the configuration
  file, the package reader (the whole archive, with the libarchive filter
  fixed to a no-op so that mutations reach the parsers), the ELF reader, the
  signature reader. A fuzz target runs for a fixed time per release; a crash is a
  release blocker.
* Path-safety suite: archives with ``..``, absolute names, symbolic link traps
  (a link to ``/`` followed by a path through it), device and FIFO entries,
  hard-link entries, a name that differs only by case, and decompression bombs
  against the limits of `Verification of a package file`_.

Archive writer
~~~~~~~~~~~~~~

Two properties of libarchive's output are not established yet and are tested before
W5 closes: that a path longer than the ustar limit produces an extended header with
a name that does not depend on the process, that the archive of a tree with
a hard-linked pair is byte-identical across runs, and that the gzip filter
writes the header bytes of the probe [B:1] for the ``.MTREE``. If either fails, ``pkg.c`` writes
that part of the header itself.

Acceptance
----------

* **W5 (core).** The L1 tests of ``vercmp``, ``kv``, ``mtree``, ``spdx``, ``policy``,
  ``conf``, ``pkg`` and ``recipe`` pass under the sanitizers; the L3 package→oracle
  checks pass for the probe recipes; two builds of each probe recipe compare equal.
* **W6 (build).** The Phase 1 to 3 recipes and ``gawk`` build in the podman
  sandbox; the sandbox tests pass; ``--printsrcinfo`` and the build agree with the
  evaluated recipe.
* **W7 (index).** L3 database checks pass in both directions; every policy test
  passes; the ELF and signature unit tests pass; the fuzz targets run clean for
  the agreed time.
* **W8 (client).** The L3 oracle → ``repoc`` checks, the client integration and
  the interruption tests pass.

.. _Pending names:

Naming decisions
================

The table records names without a direct Arch or pacman equivalent.
“Observed” marks precedents checked in the probes. Other precedents
come from common practice and were not independently verified.
P6 was deferred to the repository implementation (W7).

.. list-table::
   :header-rows: 1
   :widths: 6 22 24 48

   * - Label
     - What needs a name
     - Where used
     - Precedent
   * - P3
     - Approved: ``repoc-compare``, a separate program in the style of
       ``repoc-build``. It compares two builds.
     - `The verification operations (-Qk, -Dk)`_, `Reproducibility`_
     - None in pacman. For comparison: ``diffoscope`` (common practice, recalled).
   * - P4
     - Approved: ``repoc-lint``, a separate program. It is the license check.
     - `The license check program (repoc-lint)`_, `License engine`_
     - None in pacman. Package linters: ``namcap`` (Arch, GPL; recalled),
       ``lintian``, ``rpmlint``; license linters: ``reuse lint``
       (recalled).
   * - P5
     - Approved: (a) the recipe variable ``ownership``; (b) the prefix
       ``override_`` for per-package overrides in a split recipe, for example
       ``override_license_credere_diff``; (c) the recipe variable ``varying``
       (ADR 0034 item 5)
     - `Recipe format`_, `Ownership without fakeroot`_, `Reproducibility`_
     - (a) Arch has none (it relies on ``chown`` under fakeroot); mtree has the
       keywords ``uid`` and ``gid`` [P:7]; xbps-src has a ``make_dirs`` variable
       (recalled). (b) Arch: assignments inside ``package_<name>()``, shown in the
       ``--printsrcinfo`` output [B:4]; Alpine and Void use subpackage functions
       (recalled). (c) None known; ``diffoscope`` has ignore options.
   * - P6
     - **Deferred.** (a) The two magic bytes of the
       signature file; (b) the keyring directory and file names
     - `Signatures and keys`_, `Command line`_
     - (a) ``signify`` and ``minisign`` use two letters naming the algorithm
       (recalled). (b) Arch: the directory ``usr/share/pacman/keyrings`` with
       ``<name>.gpg``, ``<name>-trusted`` and ``<name>-revoked`` (observed).
   * - P7
     - Approved: the configuration key ``AllowLicense``
     - `Configuration file`_, `Allow-list and acceptance`_
     - Arch: none. Gentoo ``ACCEPT_LICENSE`` with license groups; Nix
       ``allowUnfreePredicate`` (recalled).
   * - P8
     - Approved: the policy file ``usr/share/repoc/license-policy.conf`` and
       the configuration key ``PolicyFile``
     - `Policy file`_
     - Arch: none. Gentoo ``license_groups`` (recalled). The vocabulary inside the
       file is taken from ``docs/license-policy.rst``.
   * - P9
     - Approved: the configuration keys ``Sandbox``, ``BuildImage``,
       ``BuildCpus``, ``BuildMemory``, ``BuildPids`` and ``BuildTimeout``; the
       value of ``Sandbox`` that means "already in the sandbox" is ``current``
     - `Configuration file`_, `Build sandbox`_
     - Arch: none in ``makepkg.conf`` (its ``devtools`` use a chroot) [B:14]. The
       podman flags ``--cpus``, ``--memory``, ``--pids-limit``, ``--timeout`` give
       the vocabulary [B:12].
   * - P10
     - Approved: the ``xdata`` keys ``origin`` (repository kind) and
       ``recipedigest`` (recipe digest); the ``.BUILDINFO`` keys
       ``buildimage`` (build image digest), ``libarchive`` and ``zstd``
       (versions)
     - `The .PKGINFO file`_, `The .BUILDINFO file`_
     - Arch: ``xdata = pkgtype=...`` [B:1][P:8]; ``.BUILDINFO`` keys
       ``buildtool``, ``buildtoolver``, ``installed`` [B:1].
   * - P11
     - Approved: the option ``repoc-build --worker``, which runs the worker
       inside the sandbox
     - `Build driver`_
     - None observed.
   * - P13
     - Approved: the Caldera notice (ADR 0026) uses the SPDX identifier
       ``Caldera-no-preamble``, which is not a ``LicenseRef``; the Lucent awk
       notice (ADR 0014) is ``LicenseRef-Lucent-awk``
     - `Policy file`_
     - SPDX defines ``LicenseRef-<idstring>`` for local names. Arch uses it:
       ``LicenseRef-Public-Domain`` (decided for the public-domain part) appears in
       96 database entries, plus ``LicenseRef-Java``, ``LicenseRef-WHENCE`` and
       others [B:2]. SPDX has ``Caldera``, ``Caldera-no-preamble``,
       ``BSD-1-Clause``, ``HPND`` and ``CC-PDDC`` [B:13]; it has no identifier for
       the Lucent notice.
   * - P14
     - Approved: the ``%VALIDATION%`` value ``ed25519`` for a package verified
       with an Ed25519 signature
     - `Local database`_
     - pacman writes ``pgp`` for a verified OpenPGP signature and ``none`` [B:3].

Names taken by analogy
----------------------

These names follow existing conventions.

* ``repoc.conf`` (after ``pacman.conf`` and ``makepkg.conf`` [B:14]), ``etc/repoc.d/``
  (after ``etc/pacman.d/``), ``var/lib/repoc/``, ``var/cache/repoc/pkg/``,
  ``var/log/repoc.log``, ``db.lck``.
* The configuration section and key names of `Configuration file`_ (those of
  ``pacman.conf`` and ``makepkg.conf`` [B:14]), and ``LocalFileSigLevel``.
* ``PKGBUILD``, ``.PKGINFO``, ``.MTREE``, ``.BUILDINFO``, ``.INSTALL``, ``desc``,
  ``files``, ``mtree``, ``install``, ``ALPM_DB_VERSION`` (kept so that the layout
  is readable by existing tools [B:3]), ``<repo>.db.tar.zst``,
  ``<repo>.files.tar.zst`` and ``.sig`` (ADR 0032).
* ``.src.tar.zst`` for recipe archives (``SRCEXT`` convention [B:14]).
* The function name rule ``package_`` plus the package name with characters other
  than ``A-Za-z0-9_`` replaced by ``_``. It extends the PKGBUILD rule to POSIX
  ``sh``, which has no hyphen in function names.
* The pacman operation letters and long names, and the option names of
  `Command line`_ [B:12]. The two options of ``repoc-key`` that ``pacman-key`` does
  not have (``--sign``, which ``makepkg`` and ``repo-add`` have, and
  ``--generate-key``, which ``gpg`` has).
* Exit status 127 for ``-T``.

Open questions
==============

These issues were recorded before implementation.

Design choices
--------------

#. **Names.** W4 left the signature magic and keyring filenames
   unspecified (P6 in `Naming decisions`_).
#. **Build tools with exceptions in ``core``.** Python and Perl, which
   ``docs/license-policy.rst`` allows as build-time-only exceptions, are ``core``
   packages with an ``exception`` record of scope ``build-time`` (`Policy file`_).
   They are used only as build dependencies of ``core`` recipes; a runtime edge to
   them is an error (`Closure walk`_). A fourth repository for build tools is not
   used.
#. **Every non-empty ``core`` package ships a license file** under
   ``usr/share/licenses/<pkgname>/`` (`Package checks`_). ADR 0039 requires this
   for ``credere``; the design extends it to all non-empty ``core`` packages,
   because the permitted licenses require the notice to travel with binaries.
#. **Key format.** Private keys are standard PKCS#8 PEM files; public keys are
   base64 of the raw 32-byte Ed25519 key (`Key file format`_).
#. **Signature freshness.** Version 1 has only a monotonic check of the newest entry
   time. A signed generation number or an expiry needs an extra field that pacman's
   readers do not know. Decide before the first public ``core`` release (ADR 0032
   item 3).
#. **User and group IDs.** Package ownership is numeric (`Ownership without
   fakeroot`_). The design leaves ID allocation and target account
   creation unspecified.
#. **Hooks.** ``libalpm``-style hooks are left out of version 1. Packages that need
   a trigger (a cache rebuild, ``ldconfig``) use scriptlets, which run once per
   package, not once per transaction. Decide whether version 1 is enough.
#. **Build image on user machines.** ``extra`` and ``rev`` are built locally in a
   container (ADR 0019 rule 5, ADR 0033). How the build image reaches a user's
   machine (an image export, or one assembled from packages) is not decided, and the
   ``extra`` flow depends on it.
#. **Hard links and special files.** Packages store hard links as copies and
   refuse device nodes, FIFOs and sockets (`Package format`_).
#. **Interrupted transactions.** A crash between extraction and the database write
   leaves files with no owner. Closing that gap needs a journal; the design
   follows pacman and reports it.

Policy and documents
--------------------

#. The license policy now covers the pacman family as test tools
   and libcurl as a runtime dependency (ADR 0040). The design also
   flagged the GCC sanitizer runtime and shadow's ``newuidmap`` for
   license review.
#. **Verification of the embedded data.** If the SPDX identifier list is embedded
   later (`Expression parser`_), its license file has to be checked at that time;
   the repository that was fetched for the probe had no ``LICENSE`` file at the
   address tried [B:13].
#. **ALPM validator behavior** for unknown ``.BUILDINFO`` keys is not known and is
   decided by the first oracle test (`Format conformance (L3, oracles)`_).
#. **Local database hash.** ``%BACKUP%`` carries SHA-256 where Arch's carries MD5
   (`Local database`_). Tools that read the Arch layout and check the hash will
   disagree on those lines.
#. **Version 1 limits** that are recorded and not designed: VCS sources, ``pkgver()``
   functions, signed upstream sources, ``debug`` packages, ``lto`` option, other
   architectures than ``x86_64`` and ``any``, multilib.
