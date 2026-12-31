.. SPDX-License-Identifier: 0BSD

==================================
ADR 0020: Package repository names
==================================

:Status: Accepted
:Date: 2025-09-05

Context
=======

ADR 0019 separates packages into a copyleft-free base repository and an
opt-in copyleft repository, but leaves both unnamed.

Decision
========

``core``
    The base repository. Every package uses a permitted license, its
    dependency closure is permissive, and it is enabled by default. The
    installation ISO is built only from ``core``.

``extra``
    The opt-in copyleft repository. It is disabled by default and
    publishes build recipes only (ADR 0019).

Consequences
============

* ``repoc``'s configuration, tooling, and documentation use these names.
* Unlike Arch Linux, where ``extra`` holds ordinary packages, Curve's
  ``extra`` is reserved for copyleft software. Permissively licensed
  packages belong in ``core``.

Amendments
==========

* **Third repository.** The transitional repository of ADR 0030 is a third
  repository beside ``core`` and ``extra``. Its name is
  ``rev``.
* **Scope of ``extra`` (2026-12-02).** The consequence above that ``extra`` is
  reserved for copyleft software is withdrawn. ``extra`` holds every package
  that is not in ``core``, under any public licence (ADR 0019 as amended).
  Permissively licensed packages that are not in ``core`` may be in ``extra``.
