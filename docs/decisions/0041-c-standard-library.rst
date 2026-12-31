.. SPDX-License-Identifier: 0BSD

============================
ADR 0041: C standard library
============================

:Status: Accepted
:Date: 2025-10-06

Context
=======

Phase 6 of the roadmap moves Curve from glibc (LGPL-2.1-or-later) to a
permissively licensed C standard library. Earlier planning documents named
stock musl 1.2.6 (MIT). Stock musl omits ``<fts.h>``, ``<argp.h>``,
``<obstack.h>``, ``<error.h>``, ``<execinfo.h>``, ``_FORTIFY_SOURCE`` runtime
checks and compatibility SONAME dispatch, requiring external shim libraries
such as ``musl-fts`` for userland programs (for example ``orsync``, ADR 0022)
and lacking a bundled self-test suite.

``lovelibc`` (``https://github.com/curvelinux/lovelibc``) is an
MIT-licensed Linux C standard library forked from musl 1.2.6. It keeps musl's
code base and adds:

* ``<fts.h>``, ``<argp.h>``, ``<obstack.h>``, ``<error.h>``, ``<execinfo.h>``,
  ``<printf.h>`` and extended POSIX, C23 and Linux syscall interfaces;
* ``_FORTIFY_SOURCE`` (levels 1 to 3) header and ``*_chk`` runtime checks;
* the page-sharded ``mi-nano`` default memory allocator (with ``mallocng``
  selectable via ``--with-malloc=mallocng``);
* ``<ucontext.h>`` on x86_64 and AArch64;
* ``crypt(3)`` and ``libcrypt.so.1`` matching, alongside ``<libintl.h>``;
* versioned symbol resolution and relative SONAME and dynamic-linker
  compatibility links (``tools/install-compat-links.sh``), plus coexisting
  sysroot support under ``/usr/lib/lovelibc``;
* portable POSIX ``make`` rules supporting both ``make`` and ``bmake``, and an
  end-to-end ABI and runtime verification suite (``tools/verify-compat.sh``).

The source tree at tag ``v2.0.2`` (commit
``5591a2bc20821031a79397a14c17f265515bcbde``) passed source-tree licence
verification (``audit/license-verification.rst``, section H): MIT overall,
with the same permissive third-party notices as musl 1.2.6 and no copyleft
files.

Decision
========

1. ``lovelibc`` replaces stock musl as Curve's target C standard library for
   the Phase 6 C runtime transition, pinned at ``v2.0.2`` (commit
   ``5591a2bc20821031a79397a14c17f265515bcbde``).
2. ``lovelibc`` provides ``<libintl.h>``, ``crypt(3)`` (enabling the six
   ``curio`` authentication applets of ADR 0028 and ADR 0038 in Phase 6), and
   ``<fts.h>`` (removing the external ``musl-fts`` dependency for ``orsync``
   and other ``fts(3)`` callers).
3. Starting in Phase 4, the 19-package verification harness builds ``lovelibc``
   ``v2.0.2`` and runs ``tools/verify-compat.sh`` in place of the earlier musl
   1.2.6 stress build. Completed Phase 1 to 3 verification records remain
   unchanged as historical artefacts.
4. A coexisting ``lovelibc`` package under ``/usr/lib/lovelibc`` may be
   published in ``core`` before Phase 6; replacing glibc as the root file
   system C library remains in Phase 6 after the Phase 5 compiler toolchain.

Consequences
============

* ``lovelibc`` is recorded in ``docs/components.rst`` and section H of
  ``audit/license-verification.rst``.
* ``orsync`` builds against ``lovelibc`` in Phase 6 without ``musl-fts``
  (ADR 0022 amended).
* Any newer ``lovelibc`` release must pass source-tree licence verification
  before the pinned tag advances.
