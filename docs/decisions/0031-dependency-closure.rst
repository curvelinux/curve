.. SPDX-License-Identifier: 0BSD

============================
ADR 0031: Dependency closure
============================

:Status: Accepted
:Date: 2025-09-21

Context
=======

ADR 0019 rule 2 says that no base package may depend on a copyleft package
"directly or through other dependencies, at build time or at runtime". It
does not say which dependency edges count. A closure check that follows too
few edges lets a copyleft package into ``core`` through a build tool, an
optional feature or a linked library that the recipe did not declare.

Decision
========

The license closure of a ``core`` package follows these edges:

* ``depends``, ``makedepends`` and ``checkdepends``;
* the sonames that the package's ELF files link (``DT_NEEDED``), resolved to
  the package that provides each library, so that a library the recipe did not
  declare is still found;
* ``provides``, so that a virtual name resolves to its real package;
* ``optdepends``, for ``core`` packages only. An optional dependency of a
  ``core`` package must itself be a ``core`` package, or it is removed from the
  package's metadata.

``repoc`` fails a ``core`` package when its closure contains a package that is
not in ``core``, or whose license is not permitted after the exceptions in
``docs/license-policy.rst``. It runs the check when it lints a package, when
it builds a repository index, and in the client against the signed index.

Consequences
============

* A package built against ``libreadline`` is rejected in ``core``, which
  enforces ADR 0019 rule 4.
* The soname scan finds libraries that a recipe did not declare. It does not
  see static linking, so the link flags are recorded in ``.BUILDINFO``.
* ``optdepends`` of ``extra`` packages are not restricted, because the closure
  rule applies to ``core`` only.
* Other edges, for example the interpreter of a script, are not part of the
  closure until a later decision adds them.
* ``repoc`` needs a license policy engine that evaluates SPDX expressions
  (``AND``, ``OR``, ``WITH``) against the permitted list and the exception
  table.
