.. SPDX-License-Identifier: 0BSD

============================
ADR 0008: Bootstrap baseline
============================

:Status: Accepted
:Date: 2025-09-02

Context
=======

Every replacement must first be built with an existing toolchain. A
reproducible baseline built from source documents that bootstrap chain.

Decision
========

* The baseline is LFS 12.4 (SysV), built from source in rootless
  Podman.
* The baseline exists only for bootstrapping. None of its GNU components
  ship in Curve.

Consequences
============

* The baseline image is tagged ``curve/base:phase0``.
* Each later phase builds ``FROM`` the image of the phase before it.
