.. SPDX-License-Identifier: 0BSD

========================================
ADR 0040: libcurl in the core repository
========================================

:Status: Accepted
:Date: 2025-10-02

Context
=======

``repoc`` downloads sources and sync databases over HTTP and HTTPS through
libcurl (ADR 0029, ADR 0031). libcurl was not on the permitted list until its
licence was audited (``audit/license-verification.rst``, section F): it uses the
``curl`` licence, an MIT-style notice with a no-advertising clause. The build
of ``repoc`` that linked it used a private prefix outside the image.

Decision
========

1. libcurl 8.23.0 is a package of the ``core`` repository. It is built from the
   release tarball whose SHA-256 is recorded in the repoc ``SOURCES.rst``, with
   OpenSSL for TLS and no other optional library.
2. The package ships the licence and copyright notice of libcurl, as the notice
   rule of ADR 0039 requires for every ``core`` package.
3. ``repoc`` links libcurl from the system library path. It does not depend on
   a private prefix or a run-time path set at build time.
4. The package is installed into the image when the image that carries ``repoc``
   is built. That step is part of the Phase 4 image work and is not done by this
   record.

Consequences
============

* libcurl is a runtime dependency of ``repoc`` and of the ``core`` packages
  that download sources through it, so its closure is checked like any other
  ``core`` package (ADR 0031).
* A licence change in libcurl requires a new audit entry before the next
  release of the package.
