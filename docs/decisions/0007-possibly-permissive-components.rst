.. SPDX-License-Identifier: 0BSD

===================================================
ADR 0007: Components that may already be permissive
===================================================

:Status: Accepted
:Date: 2025-09-02

Context
=======

Several base and base-devel components are not GNU projects and may
already use permissive licenses: ``file``, ``bzip2``, ``xz``, ``pkgconf``,
``sudo``, and ``flex``.

Decision
========

These components are not replaced until their licenses have been
verified against their source trees. The results are recorded in
``audit/license-verification.rst``.

Consequences
============

See ``audit/license-verification.rst`` for each component's result and
any build conditions it requires.
