.. SPDX-License-Identifier: 0BSD

========================================
ADR 0026: Caldera and Larry Wall notices
========================================

:Status: Accepted
:Date: 2025-09-14

Context
=======

Phase 2 replaces GNU ``diffutils`` and ``patch`` with the FreeBSD
implementations (ADR 0027). Two old, permissive notices in those programs
are not on the permitted list in ``docs/license-policy.rst``:

* **Caldera International license** (2001-2002), in ``diff/diffreg.c`` (the
  diff engine) and ``diff3/diff3.c``. It has the two BSD conditions, a third
  condition that requires advertising materials "mentioning features or use
  of this software" to carry an acknowledgement ("This product includes
  software developed or owned by Caldera International, Inc."), and a fourth
  that forbids endorsement with the name of the owner. ``diffreg.c`` also
  carries a University of California BSD-3-Clause notice for part of the
  code. The code descends from the original Unix ``diff`` and ``diff3``.
* **Larry Wall's license** (1986), in ``patch/patch.c``, ``pch.c``,
  ``inp.c``, ``util.c``, the headers ``common.h``, ``inp.h``, ``pch.h`` and
  ``util.h``, and the manual page ``patch.1``. It is a one-condition BSD
  license (SPDX ``BSD-1-Clause``): source redistributions retain the
  copyright notice, the condition and the disclaimer. Binary
  redistributions have no condition.

Neither license is copyleft. ``audit/phase2-verification.rst`` lists the
license found in every file of the programs that Phase 2 builds. Two further
files carry notices that are not wanted: ``diff/xmalloc.[ch]`` (a notice
with a "clearly marked" condition and a clause about the name of another
program) and ``patch/backupfile.[ch]`` (an FSF notice, "without
restriction", on code copied from a GNU program).

No maintained, permissively licensed ``diff`` with a different engine
exists. The OpenBSD engine that would replace ``diffreg.c`` is not complete.

Decision
========

1. The Caldera license is accepted for ``diff/diffreg.c`` and
   ``diff3/diff3.c`` of chimerautils, and for nothing else.
2. Larry Wall's one-condition BSD license (``BSD-1-Clause``) is accepted for
   ``patch/patch.c``, ``pch.c``, ``inp.c``, ``util.c``, the headers
   ``common.h``, ``inp.h``, ``pch.h`` and ``util.h``, and ``patch.1``.
3. Both are accepted for ``core`` as shipped binaries. They are added to
   ``docs/license-policy.rst`` as exceptions scoped to these files.
4. The other two notices are not accepted. Curve replaces
   ``diff/xmalloc.c``, ``diff/xmalloc.h``, ``patch/backupfile.c`` and
   ``patch/backupfile.h`` with new files under 0BSD
   (``scripts/phase2/patches/0007-diff-replace-xmalloc.patch`` and
   ``0008-patch-replace-backupfile.patch``). They were written without
   reading the originals: from the callers, the declarations in the
   headers, the ``patch(1)`` manual page, and the observed behaviour of
   ``patch -b``, ``-B``, ``-V``, ``-z``, ``VERSION_CONTROL`` and
   ``SIMPLE_BACKUP_SUFFIX``. The build deletes the originals before it
   applies the patches.
5. The compatibility function ``strftime_bsd`` (BSD-4.3-Tahoe, which also
   has an acknowledgement clause) is not linked into ``diff``: the build
   defines it to the C library's ``strftime``. ``scripts/phase2/check-image.sh``
   checks the binaries for the symbol.

Consequences
============

* The advertising condition of the Caldera license applies to advertising
  that mentions features or use of ``diff`` or ``diff3``. Curve's
  documentation does not do that. A release that names these programs in
  advertising must carry the acknowledgement.
* Every package that ships ``diff``, ``diff3`` or ``patch`` ships the
  upstream notices with it. Packaging is Phase 4 work (``repoc``); until then
  the notices are in the pinned source archive.
* Source files with these notices are never copied into Curve's own code,
  which stays 0BSD (ADR 0009).
* If a permissive diff engine without an advertising clause becomes
  available, ``diffreg.c`` and ``diff3.c`` can be replaced and this ADR
  superseded.
* The license policy and ``audit/components.rst`` list the exceptions and
  their scope.
