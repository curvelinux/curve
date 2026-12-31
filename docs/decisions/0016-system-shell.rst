.. SPDX-License-Identifier: 0BSD

======================
ADR 0016: System shell
======================

:Status: Accepted
:Date: 2025-09-03

Context
=======

``/bin/sh`` needs a POSIX shell under a permissive license. dash links
in ``mksignames.c``, which is GPL. mksh is under the MirOS license, which
is not on the permitted list.

Decision
========

oksh is ``/bin/sh``. Neither mksh nor dash is used.

Consequences
============

* Curve scripts and ``repoc`` recipes are tested against oksh.
* The MirOS license is not added to the permitted list.

Amendments
==========

* **Build of oksh.** Phase 4 builds oksh 7.9 with these choices:

  * ``--disable-curses``, with a Curve patch that adds the missing
    ``NO_CURSES`` condition to three ``#ifndef SMALL`` guards, because 7.9
    does not compile without it. The rescue system then needs no ncurses;
  * ``/bin/sh`` is a link to ``oksh``, not a copy;
  * no ``printf`` builtin. Scripts that print with ``printf`` run
    ``/usr/bin/printf``, which ``curio`` provides, so the shell depends on
    ``curio``. A builtin is added only if a measured cost justifies it;
  * a Curve patch fixes the ``test`` and ``[`` builtin, which gives the wrong
    result for a two-argument test whose operand is ``<``, ``>`` or ``=``
    (two libtool tests fail without it).

  The patches are small, so oksh is not forked (ADR 0027 sets the limit at
  about 500 changed lines).
* **Patches to oksh 7.9.** Phase 4 applies five patches, in name order, to the
  pinned archive (``scripts/phase4/patches/oksh/``). The files they change are
  in the public domain (``LEGAL`` of the oksh tree), and the patches are
  dedicated to it (``CC-PDDC``), as Curve is a permissive-first distribution. Together they change about 70 lines of code,
  under the limit of ADR 0027.

  .. list-table::
     :header-rows: 1
     :widths: 8 30 62

     * - No.
       - Name
       - Purpose
     * - 0001
       - no-curses-guards
       - Adds ``&& !defined(NO_CURSES)`` to three ``#ifndef SMALL`` blocks, so
         that ``./configure --disable-curses`` compiles.
     * - 0002
       - test-two-argument-unary
       - With two arguments, ``test`` applies a unary primary to its operand
         (POSIX), also when the operand is ``<``, ``>`` or ``=``. Two libtool
         tests need it.
     * - 0003
       - use-real-ids-without-p
       - A shell started with effective ids that differ from its real ids and
         without ``-p`` uses the real ids, as bash, dash and the FreeBSD
         ``sh`` do. A set-user-id program that runs ``system()`` then runs its
         command unprivileged, and a program that drops privileges with
         ``seteuid()`` only (the libarchive test suite) gets its children
         back with the real ids. With ``-p`` nothing changes.
     * - 0004
       - pass-on-foreign-environment
       - Environment entries whose names are not shell variable names
         (``a-b``, ``a.b``, names with bytes above 127) are kept and passed on
         to the programs the shell starts. Without it a ``#!/bin/sh``
         wrapper drops them, and the logging wrappers of the verification
         changed the environment that a Perl test sets.
     * - 0005
       - translated-string-dollar-dquote
       - Reads the translated string ``$"..."`` as ``"..."``, as bash does
         when there is no message catalog. The glibc scripts ``ldd``,
         ``sotruss`` and ``xtrace`` write their usage, version and error
         messages this way; without the patch each line has a stray ``$`` in
         front. The ``$`` stays literal inside double quotes and in
         here-documents.

  The patches are kept for Curve. Sending 0001 to 0005 to the oksh project is
  not decided.
* **bash.** bash is removed from the base image in Phase 4 (ADR 0036).
