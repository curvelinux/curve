.. SPDX-License-Identifier: 0BSD

===========
Curve Linux
===========

.. image:: docs/assets/curve-logo.svg
   :alt: Curve Linux logo
   :width: 320

Curve is an x86-64 Linux distribution built around the LLVM toolchain,
lovelibc, runit and the repoc package manager. This repository contains
the bootstrap scripts, container definitions and tests for the base
system and two live images.

* ``curve-linux-x86_64.iso`` boots to a console for installation and recovery.
* ``curve-linux-livegui-x86_64.iso`` starts a Wayland desktop with
  ``curvewm`` and includes X11 support through ``yserver``.

Both images boot on BIOS and UEFI systems and include a signed package
repository for offline installation. The ``core`` repository supplies the
base system and both images. Its userland and toolchain use permissive
licenses. The `license policy <docs/license-policy.rst>`_ lists exceptions,
including the Linux kernel. The optional ``extra`` repository provides
build recipes for packages outside ``core``.

Building the baseline
=====================

From the repository root, run the Linux From Scratch 12.4 SysV bootstrap
with rootless Podman::

    scripts/phase0.sh all

This downloads sources, builds chapters 5–8 and tags the resulting image
``localhost/curve/base:phase0``. Logs go to ``build-logs/`` by default.
The host check updates ``audit/host-version-check.txt``.

Later phases replace the bootstrap tools, rebuild packages and assemble
the live images. See the `roadmap <docs/roadmap.rst>`_ for each phase's
tests and the `workspace guide <docs/workspace.rst>`_ for resource limits,
resuming a build and running the ISO scripts.

Contributing
============

See `Contributing to Curve <CONTRIBUTING.rst>`_ for the clean-room rules,
testing and review process. Curve's own code and documentation use
the `0BSD license <COPYING>`_.

* `Component list <docs/components.rst>`_ and `component audit <audit/components.rst>`_
* `Architecture decisions <docs/decisions/index.rst>`_
* `Package manager design <docs/repoc-design.rst>`_
* `Branding guide <docs/branding.rst>`_
