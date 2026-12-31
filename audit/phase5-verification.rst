.. SPDX-License-Identifier: 0BSD

==============================
Phase 5 verification
==============================

:Result: ``localhost/curve/base:phase5`` (image ID ``73eca8fa6fc6``)
:Rollback image: ``localhost/curve/base:phase5-shadow`` (image ID
   ``d2ce4138abc0``)
:Parent: ``localhost/curve/base:phase4`` (image ID ``d4505905d122``)
:Previous images:
   * ``phase5-prev1`` ``1c6056563430`` / ``phase5-shadow-prev1`` ``e5dcb677e965``
     (initial build with ``llvm`` 23.1.7-1 before exporting
     ``__gcc_personality_v0`` in ``libunwind.so.1`` and fixing ``/opt/curve/bin``
     shadow symlink depth and ``.dbg`` cleanup)
:Pinned sources: ``repoc`` 0.1.0-3 (commit
   ``91db04bc79f3e4aa9456aed2942231c0b17efb75``,
   ``repoc-0.1.0-3-x86_64.pkg.tar.zst``, SHA-256 ``83efc1cd…``), ``byacc``
   20260126-2 (``byacc-20260126-2-x86_64.pkg.tar.zst``, SHA-256 ``01a2742a…``),
   OpenBSD ``m4`` 6.7-1 (``om4``, commit
   ``db1c369dac8768fbbe26000614e27a42b08c8f56``,
   ``om4-6.7-1-x86_64.pkg.tar.zst``, SHA-256 ``00eba85b…``), permissive
   ``flex`` 2.6.4-1 (``flex-2.6.4-1-x86_64.pkg.tar.zst``, SHA-256
   ``accd87d8…``), ``samurai`` 1.3-1 (``samurai-1.3-1-x86_64.pkg.tar.zst``,
   SHA-256 ``49413f8f…``), ``slibtool`` 0.7.4-1
   (``slibtool-0.7.4-1-x86_64.pkg.tar.zst``, SHA-256 ``a547440e…``), ``bmake``
   20260912-1 (``bmake-20260912-1-x86_64.pkg.tar.zst``, SHA-256 ``ec922dc0…``),
   ``elftoolchain`` ``libelf`` 0.8.13-1 (commit
   ``f7e9afc6f9ad0d84ea73b4659c5d6d13275d2306``,
   ``libelf-0.8.13-1-x86_64.pkg.tar.zst``, SHA-256 ``bb2a6187…``), ``cmake``
   4.5.1-1 (``cmake-4.5.1-1-x86_64.pkg.tar.zst``, SHA-256 ``db752fb0…``),
   self-hosted ``llvm-project`` 23.1.7-2 split into ``libunwind`` (SHA-256
   ``af9150cb…``), ``libc++`` (SHA-256 ``bcbe1d79…``), ``compiler-rt`` (SHA-256
   ``71c9f9d6…``), ``lld`` (SHA-256 ``f052d204…``), ``clang`` (SHA-256
   ``266266cc…``) and ``llvm`` (SHA-256 ``6b1db993…``), and transitional
   ``iproute2-6.16.0.tar.xz`` (SHA-256 ``5900ccc1…``) rebuilt against
   ``elftoolchain`` ``libelf`` and Clang
:Build files: ``containers/Containerfile.phase5``,
   ``containers/Containerfile.kernel-build``, ``scripts/phase5/``
:Decisions: ADR 0012, ADR 0021, ADR 0023, ADR 0024, ADR 0030, ADR 0034,
   ADR 0035, ADR 0042, ADR 0043

Summary
=======

* All Phase 5 permissive build tools and the self-hosted LLVM 23.1.7 toolchain
  are packaged as Curve ``core`` recipes, verified for two-container
  byte-identical reproducibility (``repoc-compare`` and ``cmp -s``), published
  to ``curvelinux/curve-bin`` (commit ``51bed11``, 33 ``core`` packages
  total), and installed in ``curve/base:phase5-shadow`` and
  ``curve/base:phase5``:

  * ``byacc`` 20260126-2 provides ``/usr/bin/yacc`` and ``/usr/bin/byacc ->
    yacc`` (public domain).
  * ``om4`` 6.7-1 provides ``/usr/bin/om4`` and ``/usr/bin/m4 -> om4`` (ISC,
    BSD-2-Clause and BSD-3-Clause).
  * ``flex`` 2.6.4-1 provides ``/usr/bin/flex``, ``/usr/bin/flex++ -> flex``,
    ``/usr/bin/lex -> flex`` and ``/usr/lib/libfl.so.2.0.0``, built with
    ``--disable-nls --disable-static`` and ``src/gettext.h`` replaced by
    ``msgc``'s 0BSD ``gettext.h`` before compilation (``BSD-3-Clause-flex AND
    0BSD``, permitted in ``docs/license-policy.rst`` and ``repoc``
    ``license-policy.conf``).
  * ``samurai`` 1.3-1 provides ``/usr/bin/samu`` and ``/usr/bin/ninja -> samu``
    (ISC, Apache-2.0 and MIT).
  * ``slibtool`` 0.7.4-1 provides ``/usr/bin/slibtool`` and ``/usr/bin/libtool
    -> slibtool`` (MIT).
  * ``bmake`` 20260912-1 provides ``/usr/bin/bmake``, ``/usr/share/mk/*`` and
    ``/usr/bin/make -> bmake`` (BSD-3-Clause and BSD-2-Clause; ADR 0024).
  * ``libelf`` 0.8.13-1 (``elftoolchain`` ``libelf`` with the three-line
    ``gelf_update_symshndx`` NULL extended-index fix) provides
    ``/usr/lib/libelf.so.1``, ``libelf.h``, ``gelf.h`` and
    ``sys/elfdefinitions.h`` (BSD-2-Clause); transitional ``iproute2`` 6.16.0
    is rebuilt with Clang and ``YACC=byacc`` against it so ``/usr/sbin/ip``
    drops its ``ELFUTILS_1.0`` symbol-version dependency.
  * ``cmake`` 4.5.1-1 provides ``/usr/bin/{cmake,ctest,cpack}`` (BSD-3-Clause,
    MIT, 0BSD and Apache-2.0; ADR 0042), linked against system ``libcurl``,
    ``libarchive``, ``expat``, ``zlib``, ``bzip2``, ``xz``, ``zstd`` and
    ``openssl``, with all six pre-generated GNU Bison parser outputs under
    ``Source/LexerParser/`` deleted before ``bootstrap --generator=Ninja`` and
    regenerated from ``.y`` sources with ``byacc -B`` (adapting
    ``cmDependsJavaParser.y``'s ``yyvsp`` macro reference to ``byacc``'s
    ``yystack.l_mark``).
  * ``llvm`` 23.1.7-2 (``llvmorg-23.1.7``; ADR 0012, ADR 0043) is bootstrapped
    in two stages (Stage 1 under ``/opt/stage1`` built once to compile Stage 2
    with Clang, LLD, ``compiler-rt``, ``libunwind`` and ``libc++``/``libc++abi``
    after removing GCC, GNU binutils and ``libatomic``) so every shipped ELF
    binary and shared library carries zero ``DT_NEEDED`` entries on
    ``libstdc++``, ``libgcc_s`` or ``libatomic``. ``pkgbase=llvm`` emits six
    disjoint ``core`` packages:

    * ``libunwind``: ``/usr/lib/libunwind.{so.1,a}``, unwinding headers, and
      the transitional ``/usr/lib/libgcc_s.so.1 -> libunwind.so.1`` symlink and
      ``/usr/lib/libgcc_s.so`` (``INPUT(-lunwind)``) linker script (with
      ``__gcc_personality_v0`` from ``compiler-rt`` builtins exported in shared
      ``libunwind.so.1`` so glibc 2.42 ``pthread_cancel()``'s runtime
      ``dlopen("libgcc_s.so.1")`` resolves all six unwinding symbols).
    * ``libc++``: ``/usr/lib/libc++.{so.1,a}``,
      ``/usr/lib/libc++abi.{so.1,a}``, and ``/usr/include/c++/v1/*``
      (configured with ``-DLIBCXX_HAS_ATOMIC_LIB=NO``).
    * ``compiler-rt``: ``/usr/lib/clang/23/lib/linux/*`` builtins,
      ``clang_rt.crtbegin-x86_64.o``, ``clang_rt.crtend-x86_64.o``, and
      sanitizer runtimes/headers.
    * ``lld``: ``ld.lld``, ``lld``, ``ld64.lld``, ``lld-link``, ``wasm-ld``,
      and ``/usr/bin/ld -> ld.lld``.
    * ``clang``: ``clang-23`` (configured with ``CLANG_DEFAULT_LINKER=lld``,
      ``CLANG_DEFAULT_RTLIB=compiler-rt``, ``CLANG_DEFAULT_UNWINDLIB=libunwind``,
      ``CLANG_DEFAULT_CXX_STDLIB=libc++``, ``CLANG_DEFAULT_PIE_ON_LINUX=ON``),
      ``libclang.so.23.1``, ``libclang-cpp.so.23.1``, ``/usr/bin/{cc,gcc} ->
      clang``, ``/usr/bin/{c++,g++} -> clang++``, ``/usr/bin/cpp ->
      clang-cpp``, and 0BSD ``/usr/bin/as`` (``clang -c -x assembler``) and
      ``/usr/bin/c99`` (``clang -std=c99``) wrappers.
    * ``llvm``: ``libLLVM.so.23.1``, ``llvm-*`` utilities, ``llvm-config``
      (with ``LLVM_SRC_ROOT`` and ``LLVM_OBJ_ROOT`` normalized to ``/usr``),
      CMake modules, and ``/usr/bin/{ar,ranlib,nm,objcopy,objdump,strip,readelf,addr2line,c++filt,strings,size}``
      compatibility links.

* ``remove-gnu.sh`` removes all 13 replaced build-system and compiler packages
  from ``curve/base:phase5`` using generated file manifests
  (``scripts/phase5/manifests/*.files``):

  * ``bison`` 3.8.2 (200 files)
  * remaining GNU ``gettext`` 0.26 libraries and headers (20 files:
    ``libtextstyle``, ``libgettextlib``, ``libgettextsrc``, ``libgettextpo``,
    ``libasprintf``, ``preloadable_libintl.so``; ``msgc`` tools and glibc
    ``libintl.h`` retained)
  * GNU ``m4`` 1.4.20 (32 files)
  * C++ ``ninja`` 1.13.1 (3 files)
  * GNU ``libtool`` 2.5.4 and ``libltdl`` (63 files)
  * GNU ``make`` 4.4.1 (37 files)
  * ``elfutils`` ``libelf`` 0.193 (replaced before staging)
  * GNU ``binutils`` 2.45 (339 files, including ``libbfd``, ``libopcodes``,
    ``libctf``, ``libsframe``, ``gprofng``)
  * ``gcc`` 15.2.0 (1,732 files plus LFS ``.dbg`` files, including
    ``libstdc++``, ``libgcc_s``, ``libgomp``, ``libatomic``, ``libquadmath``,
    ``libitm``, and GCC sanitizer libraries, plus unused ``libncurses++w``)
  * ``gmp`` 6.3.0 (159 files)
  * ``mpfr`` 4.2.2 (69 files)
  * ``mpc`` 1.3.1 (32 files)
  * ``gperf`` 3.3 (4 files)

Image and removal checks
========================

* ``scripts/phase5/check-image.sh`` passes with 0 failures in both
  ``phase5-shadow`` (``d2ce4138abc0``) and ``phase5`` (``73eca8fa6fc6``):

  * Tool version and compatibility-link checks pass for ``clang``/``cc``/``gcc``,
    ``clang++``/``c++``/``g++``, ``c99``, ``as --64``, ``ld.lld``/``ld``, all
    11 LLVM binary utility links, ``byacc``/``yacc``, ``om4``/``m4``,
    ``flex``/``lex``, ``samu``/``ninja``, ``slibtool``/``libtool``,
    ``bmake``/``make``, ``cmake``/``ctest``/``cpack``, and ``repoc``
    ``BSD-3-Clause-flex`` policy configuration.
  * Direct ``readelf -d`` ABI inspection confirms zero ``libstdc++`` or
    ``libgcc_s`` ``DT_NEEDED`` entries across ``clang-23``, ``ld.lld``,
    ``cmake``, ``libLLVM.so``, ``libclang-cpp.so``, ``libc++.so.1``,
    ``libc++abi.so.1`` and ``libunwind.so.1``.
  * Runtime compilation and execution tests pass for x86_64 assembly + C
    linking, C++20 exception throwing/catching against ``libc++.so.1`` and
    ``libunwind.so.1``, ``pthread_cancel()`` forced stack unwinding through
    ``libgcc_s.so.1 -> libunwind.so.1``, ``bmake`` pipeline builds, ``cmake -G
    Ninja`` + ``samurai`` C++ builds, ``slibtool`` shared-library compilation
    and linking, ``/usr/sbin/ip -V`` without ``ELFUTILS_1.0``, and all 14
    ``/usr/share/licenses/*`` directories.

* ``scripts/phase5/check-removal.sh`` passes with 0 failures in ``phase5``:

  * 0 unreplaced files remain from any of the 13 package manifests.
  * All 25 prohibited GNU toolchain binaries/headers/directories and all 22
    prohibited library glob patterns under ``/usr/lib`` are absent.
  * All 21 ``/usr/bin`` symlinks, ``/usr/bin/yacc`` + ``/usr/bin/byacc ->
    yacc``, the 0BSD ``/usr/bin/as`` and ``/usr/bin/c99`` wrappers, and
    ``/usr/lib/libgcc_s.so.1 -> libunwind.so.1`` + ``/usr/lib/libgcc_s.so``
    (``INPUT(-lunwind)``) match specification.
  * Full-image ELF dynamic dependency and forbidden-soname scan over all 1,213
    ELF files under ``/usr`` and ``/opt`` reports **0 missing libraries** and
    **0 references** to removed GNU libraries.
  * ``find /usr /opt -xdev -xtype l`` reports **0 dangling symlinks**.

* ``scripts/phase4/check-image.sh`` (updated to test ``bmake``'s ``!=`` shell
  assignment when ``make`` is ``bmake``) passes in ``phase5`` with 0 failures,
  including ``oksh -n`` parsing across every ``.sh`` script in the repository.

22-package toolchain verification pass
======================================

``scripts/phase5/run-pass.sh`` and ``scripts/phase5/compare-passes.sh``
built, tested and ``DESTDIR``-installed 22 packages in isolated ``--network=none``
containers across ``phase5-shadow`` (with compiled C tripwires over shadowed GNU
``gcc``, ``g++``, ``ld``, ``ld.bfd``, ``as``, ``ar``, ``ranlib``, ``nm``,
``strip``, ``objcopy``, ``objdump``, ``readelf``, ``yacc``, ``m4``, ``ninja``,
``libtool`` and ``make``) and ``phase5`` (``summary: OK (all Phase 5 checks
passed)``, exit 0):

* **Zero GNU tripwire hits** occurred across all 22 packages in
  ``phase5-shadow`` (``total GNU tripwire hits across shadow pass: 0``).
* **Zero ``libstdc++`` or ``libgcc_s`` ``DT_NEEDED`` entries** appeared in any
  installed ELF artifact across all 22 packages (``abi_bad=0``).
* **100% file-list and SHA-256 digest equality** between ``phase5-shadow`` and
  ``phase5`` across all 22 packages:

  * ``lovelibc`` ``v2.0.2`` (265 entries; built with ``bmake``, Clang, LLD and
    ``libclang_rt.builtins-x86_64.a``, passing ``verify-compat`` ABI symbol,
    IFUNC, compatibility-symlink and dynamic runtime smoke checks)
  * ``repoc`` ``0.1.0-3`` (7 entries; unit + integration tests pass)
  * ``curio`` ``0.8.15`` (118 entries; multicall binary + manual pages)
  * ``credere`` ``15.1.2.curve`` (89 entries; Meson + ``samurai`` + ``byacc`` +
    Clang/LLD)
  * ``plugd`` ``1.0.5`` (5 entries; ``libudev.so.1``)
  * ``oksh`` ``7.9`` (2 entries; 5 patches applied)
  * ``texforge`` ``0.1.0`` (6 entries)
  * ``msgc`` ``0.1.0`` (17 entries)
  * ``mandoc`` ``1.14.6`` (22 entries)
  * ``byacc`` ``20260126`` (3 entries; 253 upstream parser tests pass as
    unprivileged ``nobody``)
  * ``om4`` ``6.7`` (2 entries; ``om4 -P`` macro check passes)
  * ``flex`` ``2.6.4`` (16 entries; ``doc/Makefile.in`` GNU ``make`` order-only
    ``| $(FLEX)`` token removed for ``bmake``, passing stage-2 self-scanner
    regeneration, C + ``byacc -d`` parsing, and C++ ``yyFlexLexer`` scanning)
  * ``samurai`` ``1.3`` (3 entries)
  * ``slibtool`` ``0.7.4`` (29 entries)
  * ``bmake`` ``20260912`` (99 entries; full upstream unit-test suite passes)
  * ``libelf`` ``0.8.13`` (5 entries; ``elftoolchain`` ``libelf``)
  * ``xz`` ``5.8.1`` (153 entries; Autotools + ``bmake`` + ``msgc`` + full
    ``make check``)
  * ``p2-bzip2-patched`` ``1.0.8`` (0 ``DESTDIR`` entries; shared + static
    builds and ``make test`` pass)
  * ``libffi`` ``3.5.2`` (13 entries; 1,658 DejaGnu passes, 0 failures with
    ``--tool_opts=-Wno-unused-but-set-global`` for Clang 23)
  * ``libarchive`` ``3.8.11`` (56 entries; ``make check`` passes)
  * ``curl`` ``8.23.0`` (550 entries; OpenSSL TLS build)
  * ``cxx-cmake`` (5 entries; synthetic C++20 shared-library + executable +
    ``ctest`` fixture built with ``cmake -G Ninja``, ``samurai``, Clang++, LLD,
    ``libc++`` and ``libunwind``, unwinding exceptions across DSO boundaries)

Published ``core`` packages and ``rev`` repository shrink
=========================================================

* All 15 new and updated Phase 5 ``core`` recipe repositories on Hugging Face
  pass two-container ``repoc-build --check`` byte-identical reproducibility,
  ``oksh -n``, ``repoc-lint --repo core``, 33-package conflict-free
  co-installation into ``/tmp/freshroot`` without ``--overwrite``, and
  ``repoc -Qkk`` (0 missing, 0 altered), with binaries and ``SHA256SUMS``
  published in ``curvelinux/curve-bin`` (commit ``51bed11``):

  * ``curvelinux/repoc`` ``8d59c13``: ``repoc-0.1.0-3`` (SHA-256
    ``83efc1cdfbe3ce953dc0117815d29da1a70c37157a665d27c41ad9b9a0c17c6d``)
  * ``curvelinux/byacc`` ``5aefab0``: ``byacc-20260126-2`` (SHA-256
    ``01a2742accc9787e3daa1a16b263f38d06a857fe2127a24bbdea3407271f4c6c``)
  * ``curvelinux/om4`` ``b00dcbe``: ``om4-6.7-1`` (SHA-256
    ``00eba85b76cc539ab5f67355b331a7130e5ec03e1445c66bce5cb2d606c01086``)
  * ``curvelinux/flex`` ``12dd111``: ``flex-2.6.4-1`` (SHA-256
    ``accd87d84c43449c8f5f4b7ef75fba4c6e33258bc785dbb3e1f34783cdae6ea3``)
  * ``curvelinux/samurai`` ``654f91e``: ``samurai-1.3-1`` (SHA-256
    ``49413f8fcc7b889dd416a1c523d909a88548a3df3a1343ae1b9743aff9ec0dbd``)
  * ``curvelinux/slibtool`` ``f8da1d8``: ``slibtool-0.7.4-1`` (SHA-256
    ``a547440e1e10273b1ba233ef417b4a026325e2dfa94a630b333c82d1f10f9ffd``)
  * ``curvelinux/bmake`` ``c8c5859``: ``bmake-20260912-1`` (SHA-256
    ``ec922dc0d94ba6ea6877b7b884f22dc5878846f534d423a6c165c752a3366b3b``)
  * ``curvelinux/libelf`` ``f08b405``: ``libelf-0.8.13-1`` (SHA-256
    ``bb2a61874d6d76eb21b03bcd181fb3a6061b3959754fc7abcb418a06bafbd9cb``)
  * ``curvelinux/cmake`` ``0f36e47``: ``cmake-4.5.1-1`` (SHA-256
    ``db752fb0f4eae4c35617c30064ddd515663ff81f93db4c84a6a037cf9baf85ed``)
  * ``curvelinux/llvm`` ``4b4f549``: ``23.1.7-2`` split into ``libunwind``
    (``af9150cb1dd8ed3c13455225528791f4e8a3b28c497bed72b4577c4cc2051983``),
    ``libc++``
    (``bcbe1d79a61e426647960e68fcec1af2e93afc753e122eb51271520f3e6d8636``),
    ``compiler-rt``
    (``71c9f9d6f89415dee1c562bbbd6c47844f5be5a130f3fa0ee56d57d320b33807``),
    ``lld``
    (``f052d2042ece7696c6d81d8217db2fbde938d0191bd71bc13948c65d76192c75``),
    ``clang``
    (``266266cc6d9db91f6d0bc8e6a10a6abca03dc1a191f02d8f259694e400a7898d``) and
    ``llvm``
    (``6b1db993bd4c25e275ee83625f658d36cacfc258385937207f6e6de5f28894f7``)

* Transitional ``rev`` repository (``curvelinux/rev``, commit ``7aadf73``,
  ADR 0030): removed the 14 Phase 5 entries (``binutils``, ``bison``, ``flex``,
  ``gcc``, ``gettext``, ``gmp``, ``gperf``, ``libelf``, ``libtool``, ``m4``,
  ``make``, ``mpc``, ``mpfr``, ``ninja``) from ``scripts/phase4/rev/packages.list``
  and ``curvelinux/rev`` (shrinking ``rev`` from 63 to 49 recipes), updated
  ``ncurses`` (``--without-cxx --without-cxx-binding``) and ``zstd`` to drop
  GCC/``libstdc++`` dependencies, regenerated ``index.tsv``, and verified all
  49/49 recipes with ``oksh -n`` and ``repoc-lint --repo rev`` inside
  ``curve/base:phase5``.

``LLVM=1`` kernel build and three-boot VM verification
======================================================

* ``localhost/curve/kernel-build:latest`` (image ID ``6b6fedd89c30``; previous
  Phase 4 image preserved as ``phase4-prev1`` ``b51847df36ba``) is rebuilt on
  top of ``localhost/curve/base:phase5`` (``73eca8fa6fc6``) without network
  access (``containers/Containerfile.kernel-build``,
  ``scripts/phase5/kernel-build/``):

  * Contains zero GCC and zero GNU binutils binaries or libraries, inheriting
    self-hosted Clang/LLD/LLVM 23.1.7, ``byacc``, ``om4``, permissive ``flex``,
    ``samurai`` and ``elftoolchain`` ``libelf`` directly from ``phase5``.
  * Stages only the isolated kernel-build tools under
    ``/opt/curve/kernel-build`` (ADR 0021, ADR 0023, ADR 0024): GNU ``make``
    4.4.1 (``make-4.4.1.tar.gz``, SHA-256 ``dd16fb1d…``, compiled with Clang),
    ``kmod`` 34.2 ``depmod`` (``kmod-34.2.tar.xz``, SHA-256 ``5a5d5073…``,
    compiled with Clang + Meson + ``samurai``), the 0BSD ``bison`` front end
    over ``/usr/bin/byacc``, and the 0BSD single-purpose ``rsync`` script for
    ``make headers_install``.
  * Passes every check in ``scripts/phase5/kernel-build/check-image.sh`` and
    builds Linux 6.16.1 with ``make LLVM=1 LLVM_IAS=1`` (``CONFIG_CC_IS_CLANG=y``,
    ``CONFIG_LD_IS_LLD=y``):

    * ``vmlinux`` banner: ``Linux version 6.16.1 (curve@curve) (clang version
      23.1.7, LLD 23.1.7) # SMP PREEMPT_DYNAMIC Thu Jan  1 00:00:00 UTC 1970``
    * ``bzImage`` SHA-256:
      ``df7a8e6e858f01ef75fa630c49036158aa6ff6822d45104984801f94b4d87be8``
    * ``vmlinux`` SHA-256:
      ``b3ad51707fe773d035ad010c4a7b1f2ee553d367642c32dec8c49cccc2526263``
    * ``tools/objtool/objtool`` ``DT_NEEDED``: ``libelf.so.1`` and ``libc.so.6``
      only
    * 29 uncompressed ``.ko`` modules installed with ``depmod`` indexes and
      1,018 UAPI headers installed via the ADR 0021 ``rsync`` script.

* ``scripts/phase5/vm/make-rootfs.sh`` assembles ``rootfs.ext4`` (1 GiB,
  stripping build-only compiler/SDK trees from ``phase5``, installing all 28
  runtime Curve ``core`` ``.pkg.tar.zst`` packages including ``libunwind`` and
  ``libc++`` via ``repoc``, installing the 29 ``LLVM=1`` Linux 6.16.1 ``.ko``
  modules, and compiling ``plugd-vm-probe`` with Clang/LLD), ``data.ext4`` (32
  MiB, marked dirty) and ``swap.img`` (32 MiB).
* ``scripts/phase4/vm/run-w14.sh`` ran the three-boot QEMU/KVM suite inside
  ``localhost/curve/vm-test:latest`` (``484d3a2698a4``), passing **all 12/12
  checks with 0 failures** (Boot 1 ``init=/sbin/init`` + dirty-ext4 ``fsck``
  repair, stage-1 mounts/swap/sysctl/loopback, ``mdevd-coldplug`` device
  permissions, ``$MODALIAS`` autoloading of 6 ``LLVM=1`` ``.ko`` drivers +
  ``curio`` module commands, 10 active ``runit`` services + ``klogd ->
  syslogd`` + live ``repoc -Qkk`` over all 28 runtime ``core`` packages,
  ``plugd`` subsystem enumeration, live QMP USB hotplug over ``mdevd -O 4``
  netlink, interactive ``tty1`` and ``ttyS0`` ``getty``/login/respawn, QMP
  ``Ctrl-Alt-Del`` reboot into Boot 2, ``/usr/sbin/reboot`` into Boot 3,
  ``/usr/sbin/poweroff`` clean QEMU exit 0, and offline ``e2fsck -fn``
  cleanliness on ``rootfs.ext4`` and ``data.ext4``).
