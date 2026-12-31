.. SPDX-License-Identifier: 0BSD

==============================
ADR 0033: Recipe build sandbox
==============================

:Status: Accepted
:Date: 2025-09-21

Context
=======

A recipe runs arbitrary build commands, so ``repoc`` needs a sandbox for
it. The roadmap removes fakeroot by using user namespaces and ``bsdtar``
mtree ownership. The Phase 4 research showed that, inside rootless Podman,
the container's root already owns files as ``root``, that ``bsdtar`` writes
a ``.pkg.tar.zst`` with any owner, group, mode and device node from an mtree
specification without privilege, and that nested user namespaces with a
multi-ID map work in the rootless container.

``docs/workspace.rst`` already requires every bootstrap build to run in a
rootless container.

Decision
========

1. Recipes are built in a rootless Podman container first. The container is
   the sandbox, and ``repoc`` needs no namespace code of its own to start.
2. ``repoc``'s own sandbox is implemented before ``repoc`` is offered to
   users on an installed system. It uses a user namespace with the ID map set
   by ``newuidmap``, a clean environment, a writable ``srcdir`` and
   ``pkgdir``, and a read-only file system elsewhere where the platform allows
   it.
3. Ownership of packaged files comes from the mtree metadata that ``bsdtar``
   reads. There is no fakeroot.

Consequences
============

* The build driver can be started as a container wrapper and replaced by
  the namespace sandbox later, without a change to the recipe format.
* Build environments set ``LC_ALL=C.UTF-8`` while the C library is glibc
  (ADR 0027).
* ``/etc/subuid`` and ``/etc/subgid`` are needed in a container that runs the
  namespace sandbox for tests.
