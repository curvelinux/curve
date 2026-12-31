.. SPDX-License-Identifier: 0BSD

===========================================================
ADR 0006: Python, Perl, and pre-generated configure scripts
===========================================================

:Status: Accepted
:Date: 2025-09-02

Context
=======

Building LLVM requires Python 3 (PSF-2.0). Many upstream build systems
require Perl 5 (Artistic-1.0-Perl OR GPL-1.0-or-later). Regenerating build
systems requires autoconf and automake (GPL), which have no permissively
licensed equivalents.

Decision
========

* Python 3 and Perl 5 are build-time-only license exceptions. Perl is
  used under the Artistic license.
* Packages are built from the ``configure`` scripts already present in
  their upstream release tarballs.
* ``autoreconf`` is never run.

Consequences
============

* autoconf and automake are not shipped.
* A package that has no pre-generated ``configure`` script needs a
  separate solution, recorded in a new decision.
* The generated scripts themselves are covered by ADR 0011.

Amendments
==========

* **Test-time tools.** ``docs/license-policy.rst`` has a "test-time only"
  scope beside "build-time only". QEMU is its first entry (ADR 0035).
