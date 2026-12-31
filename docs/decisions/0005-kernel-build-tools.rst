.. SPDX-License-Identifier: 0BSD

============================
ADR 0005: Kernel build tools
============================

:Status: Superseded by ADR 0023
:Date: 2025-09-02

Context
=======

The Linux kernel build system requires GNU make 4 or later, grammar
features only bison provides, and scripts that run under ``#!/bin/bash``.
No permissively licensed tool can stand in for any of these.

Decision
========

GNU make, bison, and bash may be used inside the dedicated
``curve/kernel-build`` container. They are never installed in the Curve
rootfs.

Consequences
============

* The kernel and its modules are built only in ``curve/kernel-build``.
* ``curve/kernel-build`` is never the parent image of a ``curve/base``
  image.
