.. SPDX-License-Identifier: 0BSD

=============================
ADR 0039: Packages of credere
=============================

:Status: Accepted
:Date: 2025-09-21

Context
=======

ADR 0028 forks chimerautils as ``credere``, which carries the Phase 2 and
Phase 3 programs. Its sources carry several licenses: the Caldera notice in
``diffreg.c`` and ``diff3.c`` (ADR 0026), Larry Wall's license in ``patch``
(ADR 0026), the Lucent notice in ``awk`` (ADR 0014) and BSD licenses
elsewhere. ADR 0026 scopes its exceptions to files, which a package-level
exception cannot express. One package with all of these has a long license
expression and one large exception entry, and every package that depends on it
inherits all of them.

Decision
========

``credere`` is built as several packages, split by license class:

* the programs that carry the notices of ADR 0026: ``diff``, ``diff3`` and
  ``patch``. This package is ``credere-diff``;
* ``awk``, which carries the Lucent notice (ADR 0014). This package is
  ``credere-awk``;
* all other programs, under BSD licenses. This package is
  ``credere``.

Each package ships the license notices of the programs it contains, and
``repoc`` checks that they are present and not empty when it lints the package. ``docs/license-policy.rst`` keeps one exception entry per
class, scoped to the files that ADR 0026 and ADR 0014 name. The source stays
one repository, pinned as in ADR 0028.

Consequences
============

* The license expression of each package is short, and each exception applies
  to one package.
* A package that needs only ``grep`` or ``find`` does not pull in the notices
  of ``diff``, ``patch`` or ``awk``.
* The exact membership of each package is recorded in its recipe. ``gawk`` stays
  outside ``core``; its recipe belongs to ``extra`` (ADR 0028).
* ``curio`` is one package.
* ``docs/components.rst`` records the split next to ``credere``.
