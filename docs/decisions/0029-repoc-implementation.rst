.. SPDX-License-Identifier: 0BSD

==============================
ADR 0029: repoc implementation
==============================

:Status: Accepted
:Date: 2025-09-21

Context
=======

ADR 0002 requires C99 for any component needed before the Phase 5 toolchain
exists. ADR 0004 makes ``repoc`` Curve's package builder and manager, written
clean-room, and the roadmap schedules it in Phase 4. ``docs/components.rst``
listed its language as "C99 or Rust (decided per component)", which allowed
a choice that ADR 0002 does not.

The Phase 4 research examined three code bases that could carry ``repoc``:

* the Arch Linux ALPM crates (Apache-2.0 OR MIT, Rust). They need a Rust
  compiler that the image does not have before Phase 5;
* xbps (BSD-2-Clause, C). It has its own package format, not the one fixed by
  ADR 0004;
* kiss (MIT, POSIX ``sh``). ``sh`` is not an ADR 0002 language, and a package
  manager that runs as root needs a parser for license expressions and
  metadata that ``sh`` does not provide safely.

The ALPM project also publishes specification texts for the package,
``.PKGINFO``, ``.MTREE`` and repository database formats. They are licensed
CC-BY-SA-4.0, a share-alike license that is not on the permitted list in
``docs/license-policy.rst``. The clean-room rules allow permissively licensed
documentation and the black-box behavior of tools.

Decision
========

1. ``repoc`` is written new, in C99. It builds with the Phase 3 image's
   toolchain and uses libraries that are already in the image (libarchive,
   libzstd, libcurl and libcrypto).
2. ``repoc`` is not a fork. It may borrow from permissively licensed code
   (for example xbps, kiss and the ALPM crates). Each borrowed file keeps
   its notice, and its origin and license are recorded in ``repoc``'s design
   notes. Borrowed code must be under a permitted license. ``repoc`` itself
   stays 0BSD (ADR 0009).
3. GPL source, in particular the source of pacman and makepkg, is never
   read (``docs/license-policy.rst``).
4. The CC-BY-SA-4.0 ALPM format specifications may be read but not copied:
   neither their text nor their tables appear in ``repoc``'s code or
   documentation. Format details come from permissively licensed ALPM code
   and from black-box inspection of real packages and databases.
5. pacman, ``makepkg`` and the ALPM validators may be run as black boxes in a
   test container, as test oracles for ``repoc``'s packages, databases and
   version comparison. They are never shipped.

Consequences
============

* ``docs/components.rst`` lists ``repoc`` as C99.
* "Clean-room" in ADR 0004 means that no GPL source is read. It does not
  forbid reading permissively licensed code.
* A fork of xbps was considered. It would replace the package format and
  supersede ADR 0004, so it was not chosen. Extending the ALPM crates would
  need Rust before Phase 5, which ADR 0002 does not allow.
* Memory safety rests on sanitizer builds and on fuzzing the parsers for
  ``.PKGINFO``, ``.MTREE``, the repository database and recipes.
* Rust remains available for later components that ADR 0002 allows.
* Each new reference that ``repoc`` uses is recorded in its design notes, as
  the clean-room rules require.
