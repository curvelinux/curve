.. SPDX-License-Identifier: 0BSD

=====================================
ADR 0011: Autotools-generated scripts
=====================================

:Status: Accepted
:Date: 2025-09-03

Context
=======

Upstream release tarballs include generated build scripts:
``configure``, ``config.guess``, ``config.sub``, ``ltmain.sh``, and
``*.m4``. These scripts are GPL with the Autoconf or Libtool exception.
Building from them, as ADR 0006 requires, depends on these scripts.

Decision
========

Autotools-generated scripts are a build-time-only license exception.
They are never installed into the Curve rootfs, and Curve never modifies
them.

Consequences
============

``docs/license-policy.rst`` lists the exception.
