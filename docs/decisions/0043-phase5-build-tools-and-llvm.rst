.. SPDX-License-Identifier: 0BSD

====================================================
ADR 0043: Phase 5 build tools and LLVM toolchain
====================================================

:Status: Accepted
:Date: 2025-10-08

Context
=======

Phase 5 of the roadmap replaces the remaining copyleft build-system programs,
``libelf``, GNU binutils and GCC in the base image (ADR 0012, ADR 0023,
ADR 0024):

* GNU ``bison`` 3.8.2 (the sole remaining consumer of the GNU ``gettext``
  shared libraries in ``phase4``), GNU ``m4`` 1.4.20, C++ ``ninja`` 1.13.1,
  GNU ``libtool`` 2.5.4, GNU ``make`` 4.4.1, and ``elfutils`` ``libelf`` 0.193;
* ``flex`` 2.6.4's bundled ``src/gettext.h`` (``LGPL-2.0-or-later``);
* GNU ``binutils`` 2.45, ``gcc`` 15.2.0 (including ``libstdc++`` and
  ``libgcc_s``), and their build-only support libraries ``gmp``, ``mpfr``,
  ``mpc`` and ``gperf``.

During Phase 5, the root file system still runs transitional ``glibc`` 2.42
until Phase 6 switches to ``lovelibc`` ``v2.0.2`` (ADR 0041). At run time,
``glibc``'s ``pthread_cancel()`` loads ``libgcc_s.so.1`` via ``dlopen(3)`` to
locate ``_Unwind_*`` symbols. In addition, transitional ``iproute2`` in
``phase4`` links ``libelf.so.1`` with ``ELFUTILS_1.0`` symbol versions.

Decision
========

1. **Build tools and ``libelf`` in ``core``:**

   * ``byacc`` 20260126 (``LicenseRef-Public-Domain``) provides ``byacc`` and
     ``yacc``; GNU ``bison`` and all remaining GNU ``gettext`` libraries
     (``libtextstyle``, ``libgettextlib``, ``libgettextsrc``, ``libgettextpo``,
     ``libasprintf``, ``preloadable_libintl.so``) are removed.
   * ``om4`` 6.7 (portable OpenBSD ``m4``, commit
     ``db1c369dac8768fbbe26000614e27a42b08c8f56``,
     ``ISC AND BSD-2-Clause AND BSD-3-Clause``) provides ``om4`` and ``m4``;
     GNU ``m4`` is removed.
   * ``flex`` 2.6.4 (``BSD-3-Clause-flex AND 0BSD``) is built with
     ``--disable-nls --disable-static`` after replacing ``src/gettext.h`` with
     ``msgc``'s 0BSD ``gettext.h``, and moves from ``rev`` to ``core``;
     ``BSD-3-Clause-flex`` is listed under permitted licenses in
     ``docs/license-policy.rst``.
   * ``samurai`` 1.3 (``ISC AND Apache-2.0 AND MIT``) provides ``samu`` and
     ``ninja -> samu``; C++ ``ninja`` is removed.
   * ``slibtool`` 0.7.4 (``MIT``) provides ``slibtool`` and
     ``libtool -> slibtool``; GNU ``libtool`` and ``libltdl`` are removed.
   * ``bmake`` 20260912 (``BSD-3-Clause``, ADR 0024) provides ``bmake``,
     ``/usr/share/mk`` and ``make -> bmake``; GNU ``make`` is removed from the
     base image and remains only in ``curve/kernel-build`` (ADR 0023).
   * ``libelf`` (``elftoolchain`` commit
     ``f7e9afc6f9ad0d84ea73b4659c5d6d13275d2306`` with the three-line
     ``gelf_update_symshndx`` patch of ADR 0023, ``BSD-2-Clause``) replaces
     ``elfutils`` ``libelf`` in ``core``; transitional ``iproute2`` is rebuilt
     against it so ``/usr/sbin/ip`` drops ``ELFUTILS_1.0`` symbol-version
     references.

2. **Two-stage self-hosted LLVM 23.1.7 and split ``core`` packages:**

   * ``llvm-project`` 23.1.7 (tag ``llvmorg-23.1.7``,
     ``Apache-2.0 WITH LLVM-exception AND NCSA``, ADR 0012) is bootstrapped in
     two stages: Stage 1 builds with the transitional host compiler, ``cmake``
     (ADR 0042) and ``samurai``; Stage 2 rebuilds ``llvm``, ``clang``, ``lld``
     and the runtimes (``compiler-rt``, ``libunwind``, ``libc++abi``,
     ``libc++``) with Stage-1 ``clang``/``lld`` defaulting to
     ``-rtlib=compiler-rt``, ``--unwindlib=libunwind``, ``-stdlib=libc++`` and
     ``-fuse-ld=lld``, so that shipped binaries and shared libraries have no
     ``DT_NEEDED`` dependency on ``libstdc++`` or ``libgcc_s``.
   * The single recipe repository ``curvelinux/llvm`` (``pkgbase=llvm``)
     emits six ``core`` packages: ``libunwind``, ``libc++`` (bundling
     ``libc++abi``), ``compiler-rt``, ``lld``, ``clang`` and ``llvm``.

3. **Toolchain links and transitional unwind compatibility:**

   * Standard ``/usr/bin`` links point to the LLVM tools: ``cc`` and ``gcc`` to
     ``clang``, ``c++`` and ``g++`` to ``clang++``, ``cpp`` to ``clang-cpp``,
     ``ld`` to ``ld.lld``, ``ar`` to ``llvm-ar``, ``ranlib`` to
     ``llvm-ranlib``, ``nm`` to ``llvm-nm``, ``objcopy`` to ``llvm-objcopy``,
     ``objdump`` to ``llvm-objdump``, ``strip`` to ``llvm-strip``, ``readelf``
     to ``llvm-readelf``, ``addr2line`` to ``llvm-addr2line``, ``c++filt`` to
     ``llvm-cxxfilt``, ``strings`` to ``llvm-strings`` and ``size`` to
     ``llvm-size``, plus a 0BSD ``/usr/bin/as`` wrapper invoking
     ``clang -x assembler``.
   * ``libunwind`` installs ``/usr/lib/libgcc_s.so.1 -> libunwind.so.1`` and a
     linker script ``/usr/lib/libgcc_s.so`` (``INPUT(-lunwind)``) to satisfy
     transitional ``glibc`` ``dlopen("libgcc_s.so.1")`` calls and ``-lgcc_s``
     link flags until Phase 6.
   * ``gcc``, GNU ``binutils``, ``gmp``, ``mpfr``, ``mpc`` and ``gperf`` are
     removed from ``curve/base:phase5``, from ``curve/kernel-build`` (which
     switches to ``LLVM=1``, ADR 0023), and—together with the eight replaced
     build-tool/``libelf`` entries—from ``curvelinux/rev`` (ADR 0030).

Consequences
============

* ``curve/base:phase5`` contains no GNU compiler, assembler, linker, ``make``,
  ``m4``, ``bison``, ``libtool``, ``gettext`` library or ``elfutils`` binary.
* Runtime images can install ``libunwind`` and ``libc++`` without pulling the
  compiler or ``libLLVM``.
* Phase 6 can rebuild the entire C/C++ userland and ``lovelibc`` ``v2.0.2``
  directly with the self-hosted Curve LLVM toolchain.
