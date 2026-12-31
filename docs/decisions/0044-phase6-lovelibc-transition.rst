.. SPDX-License-Identifier: 0BSD

===============================================
ADR 0044: Phase 6 lovelibc C runtime transition
===============================================

:Status: Accepted
:Date: 2025-10-08

Context
=======

With Phase 5 complete, ``curve/base:phase5`` compiles and links all C and C++
code with the self-hosted Curve LLVM 23.1.7 toolchain, ``bmake``, ``samurai``
and ``cmake``, while still running transitional ``glibc`` 2.42
(``LGPL-2.1-or-later``) and ``libxcrypt`` 4.4.38 (``LGPL-2.1-or-later``).
Phase 6 of the roadmap replaces ``glibc`` and ``libxcrypt`` with ``lovelibc``
``v2.0.2`` (MIT; ADR 0041) and rebuilds the entire userland and toolchain
against it.

Replacing the system C library cannot be performed safely by deleting
``glibc`` files in-place from a ``glibc``-compiled root file system whose
shared libraries and headers assume ``glibc`` ABI internals. In addition,
replacing ``glibc`` removes the last obstacle to enabling ``curio``'s
``crypt(3)`` authentication applets (ADR 0028, ADR 0038), replacing GNU
``readline`` with ``libedit``, replacing ``iproute2`` and ``inetutils`` with
``curio`` (ADR 0018), and promoting the remaining verified permissive base
libraries from transitional ``rev`` into ``core`` (ADR 0030).

Decision
========

1. **Target triple and standalone ``lovelibc`` layout:**

   * ``lovelibc`` ``v2.0.2`` (commit
     ``5591a2bc20821031a79397a14c17f265515bcbde``, ADR 0041) is installed as
     the root file system C standard library with ``--prefix=/usr
     --syslibdir=/usr/lib`` and ``make install install-compat-links``.
   * ``/usr/lib/libc.so`` serves as both the C library and dynamic linker,
     with compatibility links for ``ld-musl-x86_64.so.1``,
     ``ld-lovelibc-x86_64.so.1``, ``ld-linux-x86-64.so.2``, ``libc.so.6``,
     ``libm.so.6``, ``libpthread.so.0``, ``libdl.so.2``, ``librt.so.1``,
     ``libresolv.so.2``, ``libmvec.so.1``, ``libanl.so.1`` and
     ``libcrypt.so.1``.
   * Phase 6 ``llvm``/``clang`` 23.1.7 is built with
     ``LLVM_DEFAULT_TARGET_TRIPLE=x86_64-pc-linux-musl`` and
     ``LLVM_HOST_TRIPLE=x86_64-pc-linux-musl`` so ``libc++``, ``compiler-rt``,
     Autotools, Meson, CMake, Python and Perl target musl-compatible headers
     and emit ``PT_INTERP: /lib/ld-musl-x86_64.so.1`` without assuming
     ``glibc``-private symbols.

2. **Clean sysroot bootstrap and rollback:**

   * ``localhost/curve/base:phase6`` is bootstrapped into a clean ``lovelibc``
     sysroot from ``localhost/curve/base:phase5`` using Clang/LLD
     (``--target=x86_64-pc-linux-musl --sysroot=...``), followed by a native
     self-hosted rebuild of LLVM 23.1.7, CMake and the ``core`` packages
     inside the ``lovelibc`` environment.
   * ``localhost/curve/base:phase5`` (``73eca8fa6fc6``) remains untouched as
     the rollback baseline; no ``phase6-shadow`` image is built because
     ``glibc`` and ``lovelibc`` cannot coexist as ``/usr/include`` and
     ``/usr/lib/libc.so`` in the same image.

3. **Phase 6 component replacements and ``curio`` extensions:**

   * ``lovelibc`` ``v2.0.2`` replaces ``glibc`` 2.42 and ``libxcrypt`` 4.4.38.
   * ``libedit`` (``BSD-3-Clause``, verified PASS) replaces GNU ``readline``
     8.3.
   * ``curio`` enables its six ``crypt(3)`` authentication applets
     (``passwd``, ``su``, ``login``, ``sulogin``, ``mkpasswd``, ``chsh``;
     ADR 0028, ADR 0038, ADR 0041) and networking applets (``ip``, ``ping``,
     ``hostname``; ADR 0018), removing ``iproute2`` and ``inetutils`` from the
     base image and from ``rev``.
   * ``orsync`` (ADR 0022), ``e2fsprogs`` and ``util-linux`` (open scope), and
     Limine / ISO assembly remain outside Phase 6.

4. **``core`` packages, ``curve-bin`` rebuild and ``rev`` shrink:**

   * ``curvelinux/lovelibc`` updates from ``2.0.2-1`` (coexisting
     ``/usr/lib/lovelibc``) to ``2.0.2-2`` (standalone ``/usr``).
   * All existing ``core`` recipes update from ``glibc`` to ``lovelibc``,
     ``curvelinux/libedit`` is added, and the 15 verified permissive base
     packages (``zlib``, ``bzip2``, ``xz``, ``zstd``, ``expat``, ``libffi``,
     ``openssl``, ``pkgconf``, ``file``, ``iana-etc``, ``tzdata``,
     ``linux-api-headers``, ``libcap``, ``less`` and ``bc``) are promoted from
     ``rev`` into public Hugging Face ``core`` recipe repositories so
     ``core`` forms a self-contained ``lovelibc`` dependency closure.
   * Every ``core`` package is rebuilt natively on ``phase6``, verified for
     two-container byte-identical reproducibility, and published to
     ``curvelinux/curve-bin``; ``curvelinux/rev`` drops all replaced
     and promoted entries.

Consequences
============

* ``curve/base:phase6`` contains zero ``glibc``, zero ``libxcrypt``, zero GNU
  ``readline``, zero ``iproute2`` and zero ``inetutils`` files; every ELF
  binary and shared library in the image links ``lovelibc`` ``v2.0.2``.
* ``curve/kernel-build`` is rebuilt on ``curve/base:phase6`` and verified by
  building Linux 6.16.1 with ``LLVM=1 LLVM_IAS=1`` and passing the three-boot
  QEMU/KVM verification suite on a ``lovelibc`` root file system.
* Carried-over ``lovelibc`` checks from Phases 2 and 3 (``bsdtar`` locale
  handling, ``stdbuf`` preload of ``libstdbuf.so``, and ``sort`` code-point
  collation) are executed and recorded in ``audit/phase6-verification.rst``.
