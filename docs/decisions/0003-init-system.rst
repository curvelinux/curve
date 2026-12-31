.. SPDX-License-Identifier: 0BSD

=====================
ADR 0003: Init system
=====================

:Status: Accepted
:Date: 2025-09-02

Context
=======

LFS 12.4 SysV ships sysvinit (GPL-2.0-or-later). systemd is
LGPL-2.1-or-later. Curve needs a permissively licensed init system and
service supervisor.

Decision
========

runit (BSD-3-Clause) is the init system and service supervisor.

Consequences
============

* A permissively licensed device manager must be chosen separately.
  mdevd (ISC) and smdev (MIT) passed license verification.
* LFS bootscripts are replaced with runit service directories.

Amendments
==========

* **Version.** runit 2.3.1 is the pinned version (ADR 0037).
* **Service directory layout.** Active service links live in
  ``/var/service``, a symbolic link to ``/etc/runit/runsvdir/current``, and
  ``/service`` is a symbolic link to ``/var/service`` so that ``sv(8)``
  resolves service names without ``SVDIR``. Services are enabled and disabled
  with ``ln -s`` and ``sv``; no service-management wrapper command is added.
