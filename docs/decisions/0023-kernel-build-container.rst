.. SPDX-License-Identifier: 0BSD

=========================================
ADR 0023: Kernel build container contents
=========================================

:Status: Accepted
:Date: 2025-09-06
:Supersedes: ADR 0005

Context
=======

ADR 0005 allowed GNU make, bison, and bash in ``curve/kernel-build``.
Building Linux 7.3.6 (``x86_64_defconfig``) showed that the build actually
needs more than that: GNU m4 (called by bison), libelf from elfutils (used
by ``objtool``), ``depmod`` from kmod (used by ``modules_install``), and
``rsync`` (used by ``headers_install``). See ``audit/gnu-flags.rst``.
The same build showed that it never runs bash.

``audit/kernel-build-deps.rst`` tested permissively licensed replacements.
Each configuration below produced ``vmlinux`` and ``bzImage`` with the same
SHA-256 as a build using the GNU tools.

Decision
========

``curve/kernel-build`` contains only the tools listed here. Each GPL tool
in it is allowed there and nowhere else.

.. list-table::
   :header-rows: 1
   :widths: 25 30 45

   * - Need
     - Provided by
     - License and notes
   * - ``make``
     - GNU make
     - GPL-3.0-or-later. Allowed in this container only.
   * - Parser generator
     - byacc, behind a ``bison`` front end
     - Public domain. The front end is a small Curve script (0BSD) that
       translates the four bison options the build uses and appends one
       ``yylval`` declaration to the genksyms header.
   * - Lexer generator
     - flex
     - BSD-2-Clause (``audit/license-verification.rst``).
   * - ``m4``
     - OpenBSD m4 (portable port), unpatched
     - ISC, BSD-2-Clause, BSD-3-Clause. Used by flex (``m4 -P``).
       Build with ``-include stdlib.h`` and without parallel ``make``.
   * - libelf
     - elftoolchain libelf
     - BSD-2-Clause. Carries a three-line patch: ``gelf_update_symshndx``
       accepts a NULL extended-index pointer, as ``objtool`` expects.
   * - ``rsync``
     - Single-purpose shell script (ADR 0021)
     - 0BSD.
   * - ``depmod``
     - kmod
     - GPL-2.0-or-later. Allowed in this container only, until ``curio``
       provides ``depmod``.
   * - ``bash``
     - GNU bash
     - GPL-3.0-or-later. Allowed only as a fallback, for kernel
       configurations that turn out to need it. It is not installed by
       default.
   * - Compiler and binutils
     - GCC and GNU binutils
     - GPL-3.0-or-later. Allowed until Phase 5, when the kernel is built
       with LLVM (``LLVM=1``).

Not installed:

* GNU bison and GNU m4.
* elfutils.
* GNU binutils development headers (``bfd.h``, ``dis-asm.h``). Without
  them, ``objtool`` does not link the GPL ``libopcodes``.

Consequences
============

* Nothing from ``curve/kernel-build`` ships in the Curve rootfs except its
  outputs: the kernel image, modules, and headers.
* The byacc front end, the rsync script, and the elftoolchain patch live in
  the ``curve`` repository. The working versions from the evaluation are
  turned into maintained scripts when the container is built.
* Only ``x86_64_defconfig`` has been tested, with and without
  ``CONFIG_MODVERSIONS``. Each new kernel version and configuration is
  traced with ``scripts/trace/``. Any newly needed tool requires a new ADR.
* Removing GNU make, kmod, and the GNU toolchain from this container
  depends on later work: a GNU-make-compatible make, ``curio``'s
  ``depmod``, and Phase 5 (LLVM).
