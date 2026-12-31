.. SPDX-License-Identifier: 0BSD

=================================================
ADR 0028: Phase 3 userland tools and credere fork
=================================================

:Status: Accepted
:Date: 2025-09-15

Context
=======

Phase 3 of the roadmap replaces GNU ``coreutils``, ``findutils``, ``grep``,
``sed``, ``gawk``, ``procps-ng`` and ``psmisc``. The Phase 3 research compared
curio and the FreeBSD programs in chimerautils 15.1.2 against the GNU programs
on 2,694 black-box cases, and built 19 packages, the Linux kernel among them,
with each candidate set.

Two results decided the source of some programs. Curio's ``awk`` rejects a
literal ``{`` in a regular expression; the kernel build continues without the
ORC table and produces a different ``bzImage`` while every step exits 0. With
FreeBSD ``awk`` the image is identical to the GNU build. FreeBSD ``grep``,
``find``, ``xargs`` and ``sort`` pass more cases than the curio applets.

ADR 0027 requires a fork once the chimerautils patch series passes about 500
changed lines. The Phase 2 and Phase 3 series together reach 1,228.

Decision
========

**Sources**
    curio provides the coreutils programs, ``sed`` with GNU extensions, the
    procps and psmisc programs Curve keeps (``ps pgrep pkill pidof killall
    free uptime vmstat top w watch pmap pwdx sysctl pstree fuser``) and a new
    ``users`` applet. procps-ng is not ported. ``kill`` stays with
    util-linux.

    credere provides ``grep egrep fgrep find xargs sort awk join unexpand
    pathchk stdbuf`` and ``libstdbuf.so``. ``gawk`` moves to the ``extra``
    repository.

**credere**
    chimerautils is forked as credere, starting at tag v15.1.2. One fork
    carries the Phase 2 and Phase 3 programs. The patch series becomes
    commits, and the fork builds the Curve programs with ``-Dsubset=curve``.
    Curve builds from a pinned credere commit.

**Dropped programs**
    ``gawkbug b2sum basenc numfmt sum ptx pinky pr dircolors chcon runcon pstree.x11
    locate updatedb hugetop slabtop tload pidwait peekfd prtstat pslog``.
    ``dir`` and ``vdir`` are curio aliases of ``ls`` with the GNU defaults.

**Libraries**
    The curio applets that link ``libcrypt`` (LGPL-2.1) are disabled until
    the C library provides ``crypt``. ACL support is removed from ``find``
    (``libacl`` and ``libattr`` are LGPL). ``sort`` is built without
    ``libcrypto``; ``-R`` uses a keyed hash in its place. FreeBSD ``users``
    is not used because it links ``libstdc++``.

**xargs/strnsubst.c**
    The file's custom notice is not on the license list. It is replaced by
    a 0BSD implementation written from the manual page and the caller's
    interface.

**Policy**
    Every program Curve provides gets a ``/usr/bin`` link. Phase 3 ships the
    FreeBSD manual pages and the curio manual pages. Curio treats text as
    bytes in the ``C`` and ``POSIX`` locales and when no locale is set, and
    as UTF-8 when the locale is a UTF-8 one, as the GNU programs do. Curio
    resets ``SIGPIPE``; this difference is documented. The comparison
    harness stays in Python 3. Verification compares installed-file digests and the kernel image
    against a GNU baseline.

Consequences
============

* The kernel and the 19 test packages build with the same result as with
  GNU tools, apart from files that also differ between two GNU builds.
* The source of a program follows test results, not one project, so Curve
  maintains two code bases for userland: curio and credere.
* ``import-src.sh`` in credere would overwrite Curve's changes. Upstream
  releases are merged by hand.
* ``sort -R --random-source=FILE`` gives a different order from GNU for the
  same source file.
* ``xargs -I`` keeps the FreeBSD default limit of 255 bytes per replaced
  argument.

Amendments
==========

* **Character type.** The first version of this decision kept curio's
  UTF-8 ``LC_CTYPE`` in every locale. Curio now treats text as bytes in the
  ``C`` and ``POSIX`` locales and when no locale is set, and as UTF-8 in a
  UTF-8 locale, so that ``wc -m``, ``cut -c``, regular expressions and the
  other character operations give the GNU results in the ``C`` locale.
* **Manual pages.** Curio ships its own manual pages, installed under
  ``/opt/curve/share/man`` next to the credere pages.
* **mandoc.** Curve carries one local patch to mandoc 1.14.6
  (``scripts/phase3/patches/mandoc/``, ISC, applied by the Phase 1 build):
  ``man -w NAME`` prints the page that ``man NAME`` shows first, instead of
  every match in section order. It is the first local change to mandoc.
