.. SPDX-License-Identifier: 0BSD

=============================================
ADR 0036: Removal of bash from the base image
=============================================

:Status: Accepted
:Date: 2025-09-21

Context
=======

ADR 0016 makes oksh ``/bin/sh``. The Phase 3 image still has bash, because
``/bin/sh`` is a link to it. The Phase 4 research ran the package-build
harness of Phase 3 with oksh as ``/bin/sh`` and bash hidden: all 19 packages
built and installed, and the installed files and the kernel image equal the
bash build's, apart from files that are also unstable between two bash
builds.

Four scripts of glibc (``ldd``, ``tzselect``, ``sotruss`` and ``xtrace``) and
two scripts of e2fsprogs (``e2scrub`` and ``e2scrub_all``) start with
``#!/bin/bash``. They break when bash is removed. ``ldd`` was shown to give
identical output under oksh. The others were only parsed.

Decision
========

1. bash is removed from the base image in Phase 4, after oksh is
   ``/bin/sh`` and the 19-package pass has been repeated with oksh.
2. The shebang of glibc's scripts is changed to ``#!/bin/sh`` in the glibc
   package build. ``tzselect``, ``sotruss`` and ``xtrace`` are run under oksh
   before the removal relies on this.
3. The e2fsprogs scripts are left to the e2fsprogs decision, which is an open
   scope item in the roadmap.
4. The other ``#!/bin/bash`` scripts of the image are checked in the removal
   work item. A script that cannot run under oksh has its shebang changed, or
   is removed with its package.
5. bash stays in ``curve/kernel-build`` as a fallback only (ADR 0023,
   ``docs/license-policy.rst``).

Consequences
============

* Every recipe, every ``configure`` run and ``repoc``'s own test suite run
  under oksh.
* A program that calls ``system()`` or ``popen()`` runs its command with
  oksh.
* The removal follows the pattern of ``scripts/phase3/remove-gnu.sh``:
  manifests, a removal image, and checks.
* readline stays in the image until its own replacement (``libedit``,
  roadmap). Other programs use it, and none of them needs bash.

Amendments
==========

* **e2fsprogs scripts.** ``e2scrub``, ``e2scrub_all``, their manual pages and
  ``96-e2scrub.rules`` are removed with bash, together with ``mansect``,
  ``pdfman``, ``diffman-git`` and ``init-net-rules.sh``; none of them runs
  without bash and nothing in the image calls them. Item 3 no longer applies.
