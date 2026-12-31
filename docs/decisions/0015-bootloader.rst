.. SPDX-License-Identifier: 0BSD

====================
ADR 0015: Bootloader
====================

:Status: Accepted
:Date: 2025-09-03

Context
=======

GRUB is GPL-3.0-or-later. Limine is BSD-2-Clause. Limine's BIOS first
stage derives from CC-BY-3.0 code, which Limine states it relicensed under
BSD-2-Clause.

Decision
========

* Limine is the bootloader, including its BIOS first stage.
* Limine's ``3RDPARTY.md`` ships with its binaries.

Consequences
============

Curve can boot on both UEFI and BIOS machines.
