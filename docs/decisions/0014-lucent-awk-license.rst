.. SPDX-License-Identifier: 0BSD

============================
ADR 0014: Lucent awk license
============================

:Status: Accepted
:Date: 2025-09-03

Context
=======

onetrue-awk is licensed under a Lucent Technologies permission notice
(HPND-style) that has no exact SPDX identifier. Toybox's ``awk`` is still
in its pending directory and is disabled by default.

Decision
========

* The Lucent awk notice is a permitted license.
* onetrue-awk is the ``awk`` implementation until ``curio``'s ``awk`` is
  complete.

Consequences
============

gawk can be replaced in Phase 3 without waiting for ``curio``'s
``awk``.
