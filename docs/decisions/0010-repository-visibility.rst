.. SPDX-License-Identifier: 0BSD

===============================
ADR 0010: Repository visibility
===============================

:Status: Accepted
:Date: 2025-09-02

Context
=======

Curve's repositories hold work in progress that is not ready to be
published.

Decision
========

All Curve repositories are created private. A repository becomes public
only through a later decision that names it.

Consequences
============

Nothing is published until such a decision exists.

Amendments
==========

* **Public component source repositories.** ``curio``, ``credere``, ``repoc``,
  ``plugd``, ``texforge``, ``msgc`` and ``lovelibc`` are public on GitHub so
  that ``repoc-build`` recipes can fetch pinned upstream archives over HTTPS.
  ``curve`` remains private.
* **Public recipe and binary dataset repositories.** Recipe repositories
  (``curvelinux/<pkg>``, ``curvelinux/extra`` and
  ``curvelinux/rev``) and the permissive binary repository
  (``curvelinux/curve-bin``) are public dataset repositories on Hugging
  Face.
