.. SPDX-License-Identifier: 0BSD

==================================
ADR 0002: Implementation languages
==================================

:Status: Accepted
:Date: 2025-09-02

Context
=======

New components and shims must build during bootstrap, before an LLVM or
Rust toolchain exists. Some later components benefit from a
memory-safe language.

Decision
========

* C99 and Rust are the implementation languages.
* C99 is used for anything required before the Phase 5 toolchain exists.
* Rust is used only for components that are not needed until the Phase 5
  toolchain is available.

Consequences
============

* Early-bootstrap components depend only on a C compiler.
* Rust components add ``rustc`` and ``cargo`` as build-time dependencies.
  Their licenses (MIT OR Apache-2.0) are permitted.
