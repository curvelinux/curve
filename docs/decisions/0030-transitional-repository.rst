.. SPDX-License-Identifier: 0BSD

=================================
ADR 0030: Transitional repository
=================================

:Status: Accepted
:Date: 2025-09-21

Context
=======

ADR 0019 requires every ``core`` package to use a permitted license and to
have a permissive dependency closure. The Phase 3 image still contains GPL
and LGPL packages that the roadmap replaces only in Phase 5 and Phase 6
(binutils, gcc, make, bison, libtool, m4 and the C library), and packages
that are open scope items (util-linux, e2fsprogs, readline, kmod and
others). If ``repoc`` enforces ADR 0019 on every package, the existing system
cannot be packaged into ``core`` in Phase 4.

Decision
========

1. A transitional repository, ``rev``, holds the components
   that are not yet replaced.
2. It is not part of ``core`` and is excluded from the installation ISO. The
   ISO is still built only from ``core`` (ADR 0020).
3. ``repoc`` treats it as a repository other than ``core`` when it checks a
   closure (ADR 0031). A ``core`` package never depends on a package in it,
   directly or through other packages.
4. Packages in it record their SPDX license expression like any other
   package. Copyleft licenses are accepted in it, because it exists to hold
   them until they are replaced.
5. A list of what remains in it is kept in the repository. The list shrinks
   as each phase replaces components. The repository is removed when it is
   empty.
6. ADR 0019 rule 5 applies to it unchanged: Curve distributes no copyleft
   binary from it. A decision to publish its binaries would have to say how
   the corresponding source is distributed.

Consequences
============

* ``core`` can be built in Phase 4 from the permissive packages alone, and
  the system image can still be assembled from packages.
* Every phase after Phase 4 updates the list, and a replaced component moves
  from the transitional repository to ``core`` as a new package.
* Recipes for the transitional repository are a large work item
  (about one hundred packages of the LFS build). The Phase 1 to Phase 3
  recipes and the LFS book scripts are the starting point.
* ``docs/components.rst`` lists the repository next to ``core`` and ``extra``.

Amendments
==========

* **Repository layout.** Because ``rev`` is temporary and removed once empty,
  its recipes are hosted together under ``<pkg>/PKGBUILD`` subdirectories in a
  single public Hugging Face dataset repository (``curvelinux/rev``), with
  an ``index.tsv`` manifest, rather than in separate per-package repositories.
