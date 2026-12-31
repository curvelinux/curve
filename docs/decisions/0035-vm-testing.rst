.. SPDX-License-Identifier: 0BSD

=============================
ADR 0035: VM and QEMU testing
=============================

:Status: Accepted
:Date: 2025-09-21

Context
=======

Rootless Podman cannot test everything that the Phase 4 init work changes.
Booting, mounting file systems at boot, ``fsck``, coldplug, device node
creation, ``getty`` and login, halt and reboot, and ``plugd`` with
virtual devices need a machine, not a container. ``docs/workspace.rst``
requires builds and tests to run in rootless containers and nothing to be
installed on the host.

QEMU is GPL-2.0 (with LGPL and permissively licensed parts). It cannot be in
the Curve rootfs. ADR 0023 is the precedent for a container that holds GPL
tools and ships nothing.

The roadmap has no phase that builds a bootable image, so the Phase 4 boot
tests need a kernel and a root file system that the test harness provides.
The bootloader of ADR 0015 is not part of Phase 4.

Decision
========

1. QEMU runs inside a rootless Podman container, as a host-side test tool
   for boot and VM tests. The container passes ``/dev/kvm`` through when it
   is present. Without it, QEMU runs with TCG, which is slow but works.
2. The test image ``curve/vm-test`` (see amendment below) is excluded
   from distribution and from the ``curve/base`` image chain (ADR 0023).
   Its contents are listed in an audit file before use.
3. The guest runs a kernel built in ``curve/kernel-build`` and a root file
   system that the harness assembles from Curve packages.
4. ``docs/license-policy.rst`` permits GPL test tools on the host side only,
   as a "test-time only" scope that is separate from "build-time only", with
   QEMU as the first entry.

Consequences
============

* Nothing from QEMU is in any Curve image, package, repository or the ISO.
  Firmware that QEMU loads in the test container has the same scope.
* The init switch can be tested on a real boot in Phase 4. The Limine boot of
  the ISO is not tested until a phase that builds the bootable image is
  scheduled.
* Tests that need KVM run only on hosts that provide it. The same tests run
  more slowly with TCG.
* A GPL test tool other than QEMU needs its own entry in the exception table.

Amendments
==========

* **Container name.** The VM test container image is ``curve/vm-test``
  (``containers/Containerfile.vm-test``). Its installed contents are listed in
  ``audit/phase4-verification.rst`` before the VM test suite runs.
