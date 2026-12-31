.. SPDX-License-Identifier: 0BSD

==========================================
ADR 0037: Init and device manager versions
==========================================

:Status: Accepted
:Date: 2025-09-21

Context
=======

ADR 0003, ADR 0017 and ADR 0025 chose runit, mdevd, skalibs and ``plugd``
without fixing versions. The audits recorded different ones: runit 2.2.0 and
mdevd 0.1.8.3 (the development head) in ``audit/license-verification.rst``,
and mdevd v0.1.8.2 and skalibs v2.16.0.0 in ``audit/libudev-replacement.rst``.
The newest released tag of mdevd is v0.1.8.2. runit 2.3.0 and 2.3.1 have been
released since the license audit. ADR 0025 says ``plugd`` is built from
libudev-zero 1.0.5, but ``meson.build`` of ``plugd`` still says 1.0.4.

Decision
========

Phase 4 pins these versions:

.. list-table::
   :header-rows: 1
   :widths: 25 25 50

   * - Component
     - Version
     - License
   * - runit
     - 2.3.1
     - BSD-3-Clause (``package/COPYING`` of the 2.3.1 tree)
   * - mdevd
     - 0.1.8.2
     - ISC
   * - skalibs
     - 2.16.0.0
     - ISC
   * - ``plugd``
     - libudev-zero 1.0.5 base
     - ISC

The build scripts pin each source archive by SHA-256 and scan its license
files, as the earlier phases do. The version string in ``plugd``'s
``meson.build`` is corrected to 1.0.5 when its patches are applied.

Consequences
============

* The entries of ``audit/license-verification.rst`` for runit and mdevd are
  replaced by the versions above when the Phase 4 build scripts are added.
* mdevd 0.1.8.3 and later development heads are not used until a release
  is tagged and verified.
* A newer runit, mdevd or skalibs release needs its license tree checked
  again before the pin changes.
