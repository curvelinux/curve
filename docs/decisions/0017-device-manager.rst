.. SPDX-License-Identifier: 0BSD

========================
ADR 0017: Device manager
========================

:Status: Accepted
:Date: 2025-09-05

Context
=======

runit (ADR 0003) only supervises services; it does not manage devices.
udev is part of systemd (LGPL-2.1-or-later), and eudev is GPL-2.0-or-later.
Two permissively licensed device managers passed license verification:
mdevd (ISC) and smdev (MIT).

Decision
========

* mdevd is the device manager.
* It runs as a runit service and handles kernel uevents through netlink.

Consequences
============

* skalibs (ISC), which mdevd depends on, joins the base system.
* Device rules use mdevd's ``mdev.conf`` format, not udev rules.
* Software that requires libudev needs a separate solution, recorded in a
  later decision.

Amendments
==========

* **Versions.** mdevd 0.1.8.2 and skalibs 2.16.0.0 are the pinned versions
  (ADR 0037).
* **Coldplug and netlink rebroadcast.** Stage 1 runs a one-time
  ``mdevd -O 4 -D 3`` instance and ``mdevd-coldplug -O 4`` before ``fsck`` and
  ``mount -a``, then stops the stage-1 daemon before stage 2 starts the
  supervised ``/etc/sv/mdevd`` service without ``-C``. Both run with ``-O 4``
  so that ``plugd`` receives post-rule device events on netlink multicast
  group 4 (ADR 0025).
