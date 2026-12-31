.. SPDX-License-Identifier: 0BSD

=========================
ADR 0022: rsync for users
=========================

:Status: Accepted
:Date: 2025-09-06

Context
=======

Users expect an ``rsync`` command. GNU rsync is GPL-3.0-or-later.
``audit/rsync-replacement.rst`` evaluated two permissively licensed
candidates:

openrsync (ISC)
    Interoperates with stock rsync for the common cases. Defects fixable
    with small patches: an assertion failure when pulling over ssh or from
    a daemon, and broken ``-c``. Missing features: ``-m``, ``-A``, ``-X``,
    ``--inplace``, correct receiver-side ``-H``, and a daemon server.

copia (MIT)
    Not rsync-compatible. It has its own command line and wire protocol.

Decision
========

1. **Now:** GNU rsync is offered only through the opt-in ``extra``
   repository (ADR 0019, ADR 0020). ``core`` has no ``rsync``.
2. **Later:** ``orsync``, a fork of openrsync, becomes ``core``'s
   ``rsync``. It fixes the known defects and adds the missing features,
   with priority on interoperability with stock rsync.

Consequences
============

* ``orsync`` is created from a pinned openrsync revision. The bundled
  4-clause BSD Blowfish code in ``compats.c`` is deleted before the first
  build.
* ``orsync`` replaces GNU rsync in ``core`` only once a differential
  test suite against GNU rsync passes for the supported options.
* copia is not adopted.

Amendments
==========

* **fts(3) in the C library.** ``lovelibc`` provides ``<fts.h>`` directly in
  ``libc`` (ADR 0041), so ``orsync`` needs no external ``musl-fts`` library in
  Phase 6.
