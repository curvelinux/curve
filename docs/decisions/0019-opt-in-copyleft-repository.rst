.. SPDX-License-Identifier: 0BSD

====================================
ADR 0019: Opt-in copyleft repository
====================================

:Status: Accepted
:Date: 2025-09-05

Context
=======

The license policy keeps copyleft software out of Curve. Some widely used
software has no permissively licensed equivalent (for example, git), and
users may want it on their own systems. Excluding it entirely makes Curve
harder to use without making the base system any cleaner.

Decision
========

The license policy applies to the base system and the installation ISO.
Copyleft software may be offered separately, under these rules:

1. **Copyleft-free base.** Every package in the base repository and on the
   installation ISO uses a permitted license. The only exceptions are the
   ones in ``docs/license-policy.rst``: the Linux kernel, and firmware if a
   later decision adds it.
2. **Permissive dependency closure.** No base package may depend on a
   package from the copyleft repository, directly or through other
   dependencies, at build time or at runtime.
3. **Separate opt-in repository.** Copyleft packages live in their own
   repository, which is disabled by default. Users accept licenses through
   a license allow-list in ``repoc``'s configuration.
4. **Fixed build options for base packages.** Base packages are always
   built without optional copyleft libraries, for example with libedit
   instead of readline. A variant linked against a copyleft library is a
   separate package in the copyleft repository.
5. **Recipes only, at first.** The copyleft repository initially publishes
   only build recipes, which users build locally. Curve does not distribute
   copyleft binaries, including through ``curve-bin``. If prebuilt copyleft
   binaries are offered later, a new decision must specify how the
   corresponding source is distributed with them.
6. **Curve's own code is unaffected.** ``curve``, ``curio``, ``texforge``,
   ``msgc``, and ``repoc`` stay 0BSD and follow the clean-room rules,
   whatever users choose to install.

Consequences
============

* ``repoc`` must:

  * record an SPDX license expression for every package;
  * reject a base package whose dependency closure includes a copyleft
    package;
  * enforce the user's license allow-list when installing.

* The base and ISO license claim is "copyleft-free apart from the kernel".
* The two repository names are not yet chosen. ``core`` and the copyleft
  repository's name are placeholders until a later decision names them.
* Open items such as e2fsprogs still need a permissively licensed solution
  for the ISO's installer.

Amendments
==========

* **Closure.** The edges that count in a dependency closure are defined in
  ADR 0031.
* **Transitional repository.** Components that Curve has not yet replaced
  live in a transitional repository that is not part of ``core`` and is not on
  the ISO (ADR 0030). Rule 5 applies to it.
* **Scope of ``extra`` (2026-12-02).** ``extra`` holds every package that is
  not in ``core``, under any public licence, permissive or copyleft alike. The
  rule that ``core`` is permissive-only is unchanged. Recipes only, no
  binaries, and the allow-list gate of ``repoc`` apply to all of ``extra``.
