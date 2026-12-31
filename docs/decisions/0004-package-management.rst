.. SPDX-License-Identifier: 0BSD

============================
ADR 0004: Package management
============================

:Status: Accepted
:Date: 2025-09-02

Context
=======

pacman and makepkg are GPL-2.0-or-later. PKGBUILD recipes depend on
bash, and no permissively licensed bash-compatible shell exists.

Decision
========

* ``repoc`` is Curve's package builder and package manager, written
  clean-room.
* Packages use pacman's ``.pkg.tar.zst`` archive format, written with
  libarchive (``bsdtar``).
* Build recipes resemble PKGBUILDs but are restricted to POSIX ``sh``.

Consequences
============

* Arch PKGBUILDs cannot be used unmodified. Recipes that use bash
  features must be rewritten.
* Root-owned files in packages come from ``bsdtar`` mtree metadata, which
  removes the need for fakeroot.

Amendments
==========

* **Clean-room.** "Clean-room" means that no GPL source is read, in particular
  none of pacman or makepkg. ``repoc`` is written new, in C99, and may borrow
  from permissively licensed code (ADR 0029).
* **Signing.** Packages and databases carry detached Ed25519 signatures
  (ADR 0032).
* **Build sandbox and reproducibility.** Recipes build in a rootless container
  first (ADR 0033), and packages are reproducible by default (ADR 0034).
