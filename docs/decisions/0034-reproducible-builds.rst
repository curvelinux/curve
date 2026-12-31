.. SPDX-License-Identifier: 0BSD

=============================
ADR 0034: Reproducible builds
=============================

:Status: Accepted
:Date: 2025-09-21

Context
=======

The closure check (ADR 0031) and the notice checks (ADR 0014, ADR 0026) are
claims about the content of packages. They are easier to audit when the same
recipe and the same sources give the same package. The Phase 3 verification
(``audit/phase3-verification.rst``) already shows that most files of a whole Curve image can be rebuilt with
identical digests.

Decision
========

1. ``repoc`` builds packages reproducibly by default.
2. ``SOURCE_DATE_EPOCH`` sets the ``builddate`` of ``.PKGINFO`` and the
   times of the archive entries and of the ``.MTREE`` entries. The recipe
   or the build driver provides it.
3. The file list of a package is sorted. Owner and group are fixed by the
   mtree metadata, and no host user or group name enters the package.
4. ``.BUILDINFO`` records the inputs of a build: the toolchain, the
   environment and the installed packages.
5. A recipe may name files that are known to vary between two builds. The
   test that compares two builds ignores them, and the recipe states why.

Consequences
============

* The integration tests build each recipe twice and compare the SHA-256 of
  the packages.
* A package that cannot be reproduced is a defect in the recipe or in the
  upstream build, and is recorded in the audit.
* Reproducible output does not replace signatures (ADR 0032).
