.. SPDX-License-Identifier: 0BSD

==============================
ADR 0018: iproute2 replacement
==============================

:Status: Accepted
:Date: 2025-09-05

Context
=======

iproute2 is GPL-2.0. Toybox ships an ``ip`` command in its ``pending``
directory; it is incomplete and disabled by default.

Decision
========

* iproute2 is replaced by ``curio``'s ``ip``.
* ``curio`` extends Toybox's pending ``ip`` until it covers the subcommands
  the base system needs: ``link``, ``addr``, ``route``, and ``neigh``.

Consequences
============

* ``curio`` takes on netlink networking work.
* Until ``curio``'s ``ip`` is complete, network setup in the base system is
  limited to what it supports.
