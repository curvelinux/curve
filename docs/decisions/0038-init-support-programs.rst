.. SPDX-License-Identifier: 0BSD

===================================
ADR 0038: Programs that runit needs
===================================

:Status: Accepted
:Date: 2025-09-21

Context
=======

runit supervises services. It does not mount, check file systems, log in or
log. Of the programs that stages 1 to 3 and the console need, the Phase 3
image gets ``agetty`` from util-linux, ``modprobe`` from kmod and ``syslogd``
from sysklogd, all GPL. The
``curio`` source tree already carries disabled Toybox ``pending`` sources for
``getty``, ``modprobe`` and ``syslogd``, under 0BSD. ``curio`` provides
``mount``, ``umount``, ``swapon``, ``mkswap``, ``mountpoint``, ``hwclock``,
``killall5``, ``losetup``, ``switch_root``, ``dmesg`` and ``blkid``.

Decision
========

``curio`` provides ``getty``, ``modprobe`` and ``syslogd``. Curve hardens and
tests the Toybox ``pending`` code and enables it in the Curve build, in
the usual way of extending ``curio``.

Not decided here:

* ``login``, ``su``, ``passwd`` and ``sulogin`` stay disabled until the C
  library provides ``crypt()`` (ADR 0028, roadmap Phase 6);
* ``fsck`` stays an open scope item with e2fsprogs;
* a DHCP client;
* the shutdown wrappers (``halt``, ``poweroff``, ``reboot`` and ``shutdown``)
  over ``runit-init``. The programs of those names in the image belong to
  sysvinit and fail under runit, and the ``curio`` applets of the same names do
  nothing under runit.

Consequences
============

* ``curio``'s ``modprobe`` is the kmod replacement that the roadmap's open
  scope items name.
* util-linux, kmod and sysklogd are no longer needed by init once these
  applets are enabled.
* The Toybox ``pending`` sources are untested code. The init work item tests
  each applet and records its result in ``audit/phase4-verification.rst``.
* The package that carries ``/etc/runit`` and the service directories is
  ``runit-curve``.

Amendments
==========

* **Shutdown wrappers.** ``runit-curve`` provides ``halt``, ``poweroff``,
  ``reboot`` and ``shutdown`` in ``/usr/sbin`` as POSIX ``sh`` scripts over
  ``runit-init 0`` and ``runit-init 6``, with section 8 manual pages. With
  ``-f`` they delegate to ``curio <cmd> -f``. The ``curio`` ``halt``,
  ``poweroff`` and ``reboot`` applets remain unlinked so they do not shadow
  the wrappers.
* **Kernel log daemon.** ``curio`` ``klogd`` is hardened, enabled and
  supervised as ``/etc/sv/klogd``, forwarding kernel messages to ``syslogd``.
* **Module tools and kmod removal.** kmod is removed in Phase 4 alongside
  sysvinit, systemd's udev and sysklogd. ``curio`` provides links for
  ``modprobe``, ``insmod``, ``rmmod``, ``lsmod`` and ``modinfo``; ``depmod``
  remains in ``curve/kernel-build`` only (ADR 0023). Phase 4 requires
  uncompressed ``.ko`` modules loaded through ``finit_module(2)``, keeping
  ``curio`` linked to ``libc`` and ``libm`` only.
* **Syslog configuration.** ``/etc/sv/syslogd`` runs ``curio``
  ``syslogd -n -f /etc/syslog.conf``, writing facility-split files under
  ``/var/log/`` with ``-s`` and ``-b`` rotation; ``syslogd`` also supports
  ``-O -`` for piping to ``svlogd``.
* **Applet link scope.** Only ``getty``, ``modprobe``, ``insmod``, ``rmmod``,
  ``lsmod``, ``modinfo``, ``syslogd``, ``klogd`` and ``killall5`` are newly
  linked to ``curio`` in the init work item. ``mount``, ``umount``,
  ``swapon``, ``blkid`` and ``hwclock`` stay with util-linux until their own
  replacement step.
