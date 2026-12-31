.. SPDX-License-Identifier: 0BSD

=========================================
ADR 0021: rsync for kernel header install
=========================================

:Status: Accepted
:Date: 2025-09-06

Context
=======

The kernel's ``make headers_install`` runs ``rsync`` (GPL-3.0-or-later).
The build trace in ``audit/gnu-flags.rst`` shows that it runs exactly one
command::

   rsync -mrl --include='*/' --include='*\.h' --exclude='*' SRC DEST

Neither openrsync nor copia accepts this command as it stands
(``audit/rsync-replacement.rst``). A POSIX shell implementation of this
single command produced a header tree identical to GNU rsync's.

Decision
========

* The ``curve/kernel-build`` container provides ``rsync`` as a small
  POSIX shell script that implements only the command above.
* Any other option or form makes the script exit with an error. It does
  not fall back to partial behaviour.
* GNU rsync is not added to ``curve/kernel-build``. ADR 0005 is not
  extended to cover it.

Consequences
============

* The script lives in the ``curve`` repository, is licensed 0BSD, and is
  installed only in ``curve/kernel-build``. It is never shipped as a
  general-purpose ``rsync``.
* Each kernel update is checked for changes to the rsync command, by
  tracing ``headers_install`` with ``scripts/trace/``.
* The script is tested by comparing its output tree with GNU rsync's for
  the same kernel version.
