.. SPDX-License-Identifier: 0BSD

=====================================
ADR 0009: License of Curve's own code
=====================================

:Status: Accepted
:Date: 2025-09-02

Context
=======

Curve's original code and documentation need a license that satisfies
the project's own license policy.

Decision
========

* Original Curve code and documentation are licensed under 0BSD.
* Each project directory contains a ``COPYING`` file with the 0BSD text.
* Each file carries an ``SPDX-License-Identifier: 0BSD`` header. In
  reStructuredText, write it as the comment
  ``.. SPDX-License-Identifier: 0BSD``.

Consequences
============

* ``curio`` stays under 0BSD, the license of Toybox, from which it is
  forked.
* Upstream copyright notices are kept as they are.
