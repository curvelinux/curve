.. SPDX-License-Identifier: 0BSD

===============
Component names
===============

Every Curve component is listed here. A component's name is recorded
here before its repository is created.

.. list-table::
   :header-rows: 1
   :widths: 15 30 20 35

   * - Name
     - Role
     - Language
     - Origin
   * - ``curve``
     - Distribution repository: containers, build scripts, docs, audit
     - POSIX sh, rst
     - New
   * - ``filesystem``
     - Base file-system directory hierarchy, merged-``/usr`` symbolic links and
       default ``/etc`` configuration files (ADR 0009)
     - POSIX sh
     - New (0BSD)
   * - ``curio``
     - Extended multicall userland (coreutils, sed, the procps and psmisc
       tools, ``getty``, ``modprobe``, ``syslogd``, etc.; ADR 0038)
     - C99
     - Fork of Toybox 0.8.15 (0BSD), without Toybox's GPLv2 ``kconfig/``
       snapshot
   * - ``credere``
     - FreeBSD userland tools: ``grep``, ``find``, ``xargs``, ``sort``,
       ``awk``, ``join``, ``unexpand``, ``pathchk``, ``stdbuf``, and the
       Phase 2 tools (``diff``, ``patch``, ``gzip``, etc.) (ADR 0028).
       Packaged as three packages split by license class (ADR 0039).
     - C
     - Fork of chimerautils 15.1.2 (FreeBSD 15.1 userland); Curve's changes
       are 0BSD
   * - ``texforge``
     - ``makeinfo``/``texi2any`` and ``install-info`` stand-ins for build
       systems. Stage 1 writes stub documents; ``install-info`` is complete.
     - C99
     - New, clean-room
   * - ``msgc``
     - gettext tools: a real ``msgfmt`` producing standard ``.mo``
       catalogs; ``msgmerge``, ``xgettext``, ``msginit`` stand-ins;
       ``msgcat``, ``msgunfmt``; a clean-room ``gettext.h``
     - C99
     - New, clean-room
   * - ``repoc``
     - Package builder and manager (``.pkg.tar.zst``, POSIX-sh recipes)
     - C99 (ADR 0002, ADR 0029)
     - New. No GPL source is read; may borrow from permissively licensed
       code (ADR 0029)
   * - ``orsync``
     - ``rsync`` for ``core``, compatible with stock rsync (ADR 0022)
     - C99
     - Fork of openrsync (ISC); planned
   * - ``plugd``
     - libudev for ``core``, used with mdevd (ADR 0025)
     - C99
     - Fork of libudev-zero 1.0.5 (ISC)
   * - ``lovelibc``
     - C standard library and dynamic linker (Phase 6; ADR 0041)
     - C99, assembly
     - Fork of musl 1.2.6 (MIT)

Package repositories
====================

.. list-table::
   :header-rows: 1
   :widths: 15 85

   * - Name
     - Contents
   * - ``core``
     - Base system. Permitted licenses only; enabled by default; the
       source of the installation ISO (ADR 0020).
   * - ``extra``
     - Packages outside ``core``, under any public licence. Disabled by default;
       build recipes only (ADR 0019, ADR 0020).
   * - ``rev``
     - Transitional repository. Holds the components not yet replaced. Not
       part of ``core`` and excluded from the ISO; ``core`` never depends on
       it (ADR 0030).
