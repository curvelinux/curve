.. SPDX-License-Identifier: 0BSD

=============================
ADR 0024: make implementation
=============================

:Status: Accepted
:Date: 2025-09-06

Context
=======

``core`` needs a ``make`` to replace GNU make (GPL-3.0-or-later). Two BSD
implementations were considered:

bmake (NetBSD make)
    Ships maintained portable releases that build on Linux. Already
    verified (BSD-3-Clause, ``audit/license-verification.rst``).

OpenBSD make
    Exists only inside the OpenBSD source tree. It depends on
    OpenBSD-specific interfaces, so using it on Linux would mean
    maintaining a port.

Neither implements GNU make's extensions, which the kernel's build system
requires.

Decision
========

* bmake is ``core``'s ``make``, adopted in Phase 5.
* OpenBSD make is not adopted.
* GNU make stays only in ``curve/kernel-build`` (ADR 0023).

Consequences
============

* Packages whose Makefiles require GNU make are identified by building
  them with bmake in Phase 5. Each one is either patched to work with
  bmake or recorded in a later decision.
* samurai, a ninja-compatible build tool, is a separate choice for
  packages that use ninja. It does not replace ``make``.
