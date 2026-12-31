.. SPDX-License-Identifier: 0BSD

==============================
Phase 6 verification
==============================

:Result: ``localhost/curve/base:phase6`` (image ID ``1b09c15cb3e6``)
:Rollback baseline: ``localhost/curve/base:phase5`` (image ID ``73eca8fa6fc6``;
   ``phase5-shadow`` ``d2ce4138abc0``), ``localhost/curve/kernel-build:phase5-prev1``
   (image ID ``6b6fedd89c30``)
:Bootstrap images: ``localhost/curve/base:phase6-stage1`` (``d822d0c362e0``),
   ``localhost/curve/base:phase6-stage1-perl`` (``bcc830811516``)
:Kernel build image: ``localhost/curve/kernel-build:latest`` on Phase 6 (image
   ID ``5813b5edecf0``)
:Pinned runtime & tool sources:
   ``lovelibc`` ``v2.0.2`` (``5591a2bc``, ``lovelibc-2.0.2-2-x86_64.pkg.tar.zst``,
   SHA-256 ``7ea477df…``), ``curio`` 0.8.15-5 (``259b5ef5``, SHA-256 ``445753a2…``),
   ``credere`` / ``credere-awk`` / ``credere-diff`` 15.1.2.curve-2 (``c1228b0``),
   ``msgc`` 0.1.0-2 (``28dc9c1``, SHA-256 ``317bed6e…``),
   ``repoc`` 0.1.0-4 (SHA-256 ``5a670d86…``), ``filesystem`` 2026.12-2
   (SHA-256 ``37e0fde9…``), ``runit-curve`` 0.1.0-4 (``3758265``, SHA-256 ``f42b3f22…``),
   ``libedit`` 20250104_3.1-1 (SHA-256 ``588283d6…``), ``llvm-project`` 23.1.7-3
   split into ``libunwind``, ``libc++``, ``compiler-rt``, ``lld``, ``clang``
   (SHA-256 ``e8871d52…``), and ``llvm`` (SHA-256 ``5a8285a7…``), ``cmake``
   4.5.1-2 (SHA-256 ``8d7f4920…``)
:Published binaries: ``curvelinux/curve-bin`` (``8db6962``, 49 ``core``
   ``.pkg.tar.zst`` packages)
:Transitional recipes: ``curvelinux/rev`` (``24ef18f``, shrunk from 49 to
   28 recipes)
:Verification scripts: ``scripts/phase6/check-image.sh``,
   ``scripts/phase6/check-removal.sh``, ``scripts/phase6/kernel-build/``,
   ``scripts/phase6/vm/``
:Decisions: ADR 0018, ADR 0021, ADR 0023, ADR 0024, ADR 0028, ADR 0030,
   ADR 0035, ADR 0038, ADR 0041, ADR 0043, ADR 0044

Summary
=======

Phase 6 completes Curve's transition from GNU ``glibc`` to standalone
``lovelibc`` ``v2.0.2`` (``--prefix=/usr --syslibdir=/usr/lib`` with
``install-compat-links``) and rebuilds the entire ``core`` userland and
self-hosted LLVM/Clang/LLD 23.1.7 toolchain with target triple
``x86_64-pc-linux-musl`` (ADR 0041, ADR 0044).

1. **Clean bootstrap and self-hosting:** A clean ``/sysroot`` cross-bootstrap
   from ``localhost/curve/base:phase5`` (kept intact for rollback) built
   ``lovelibc`` ``v2.0.2``, LLVM runtimes, 15 libraries (including ``libedit``
   replacing GNU ``readline``), 22 userland/build tools, and Stage-1
   LLVM/Clang/LLD 23.1.7, producing ``phase6-stage1`` and native self-hosted
   ``perl`` 5.42.0 in ``phase6-stage1-perl`` (with zero GNU ``make`` in the
   build environment).
2. **Removed and replaced components (DP6-3):** ``glibc``, ``libxcrypt``, GNU
   ``readline``, ``iproute2``, ``inetutils``, and ``shadow`` are removed. GNU
   ``readline`` is replaced by ``libedit`` in ``core`` (``curvelinux/libedit``,
   linked by ``bc`` 7.0.3-2). Authentication, account, and networking utilities
   (``login``, ``passwd``, ``su``, ``chsh``, ``sulogin``, ``mkpasswd``,
   ``getty``, ``ip``, ``ping``, ``ping6``, ``kill``, ``dmesg``,
   ``mountpoint``) are provided by ``curio`` 0.8.15-5 against ``lovelibc``
   ``crypt()`` and ``utmpx``. ``util-linux``, ``e2fsprogs``, ``orsync``, and
   Limine/ISO generation remain outside Phase 6.
3. **Repository restructuring and reproducible builds (DP6-4, DP6-5):**
   ``curvelinux/libedit`` was added and 15 recipes (``zlib``, ``bzip2``,
   ``xz``, ``zstd``, ``expat``, ``libffi``, ``openssl``, ``pkgconf``, ``file``,
   ``iana-etc``, ``tzdata``, ``linux-api-headers``, ``libcap``, ``less``,
   ``bc``) were promoted from ``rev`` to individual ``core`` recipe repositories.
   All 49 ``core`` packages (from 44 ``core`` recipe repositories +
   ``ca-certificates``) were built twice inside isolated containers
   (``SOURCE_DATE_EPOCH=1794828888``), verified byte-identical via
   ``repoc-compare`` and ``cmp -s``, linted with ``repoc-lint``, verified to
   contain zero ``glibc``/``libstdc++``/``libcrypt.so.2``/``libreadline``
   ``DT_NEEDED`` entries, tested for clean empty-root installation via both
   ``repoc -Udd`` (49 packages) and full dependency-resolved ``repoc -U``
   (49 ``core`` + ``ncurses`` = 50 packages, ``repoc -Qkk`` clean), and
   published to ``curvelinux/curve-bin`` (``8db6962``). ``curvelinux/rev``
   (``24ef18f``) was shrunk from 49 to 28 entries with remaining dependencies
   retargeted to ``lovelibc libc.so=libc.so-64``.
4. **Upstream fixes landed in Curve tools during verification:**

   * ``curio`` ``52250664`` fixed ``<libgen.h>`` ``#define basename __xpg_basename``
     macro expansion in ``main.c`` and added ``kill``/``dmesg``/``mountpoint``.
   * ``curio`` ``dc2be190`` and ``259b5ef5`` added ``USER_PROCESS`` ``/run/utmp``
     recording in ``login.c`` and per-terminal ``ut_id`` assignment in ``getty.c``
     and ``login.c`` so ``lovelibc`` ``utmpx`` tracks multi-TTY sessions cleanly.
   * ``credere`` ``c1228b0`` updated ELF ABI checks for ``libc.so``.
   * ``msgc`` ``28dc9c1`` updated locale/``iconv`` probes in ``make check`` for
     POSIX/``lovelibc`` ``C.UTF-8`` and ``iconv`` charset coverage; all ``msgc``
     tests pass on ``lovelibc``.
   * ``runit-curve`` ``3758265`` (0.1.0-4) fixed ``/usr/sbin/syslogd``,
     ``/usr/sbin/klogd``, and ``/usr/bin/curio`` paths in service scripts and
     shutdown wrappers.

Image, runtime, and removal checks
==================================

``scripts/phase6/check-image.sh`` and ``scripts/phase6/check-removal.sh``
passed with **0 failed checks** inside ``localhost/curve/base:phase6``
(``1b09c15cb3e6``, ``1.19 GB``):

* **Zero ``glibc`` / replaced libraries:** ``glibc``, ``libxcrypt``,
  ``readline``, ``iproute2``, ``inetutils``, ``shadow``, ``bash``, ``gcc``,
  ``binutils``, ``gmake``, ``bison``, ``gettext``, ``m4``, ``ninja``,
  ``libtool``, and ``gperf`` are absent from ``repoc -Q``. All 412 scanned
  ELF files across ``/usr``, ``/opt``, ``/bin``, and ``/sbin`` have zero
  ``libc.so.6``, ``libm.so.6``, ``ld-linux-x86-64.so.2``, ``libstdc++``,
  ``libatomic``, ``libcrypt.so.2``, or ``libreadline`` ``DT_NEEDED`` entries.
  ``lovelibc`` compat symlinks (``libc.so.6``, ``libm.so.6``,
  ``ld-linux-x86-64.so.2``, ``libcrypt.so.1``) resolve to ``/usr/lib/libc.so``,
  and ``/usr/lib/libreadline.so`` is ``libedit``'s ``INPUT(-ledit)`` linker
  script.
* **Package integrity and licensing:** All 49 ``core`` packages and
  ``/usr/share/licenses/<pkg>/`` notices are present in ``repoc -Q``;
  ``repoc -Qkk`` reports 0 missing files across all 49 packages (and 0 altered
  files across 48 non-``filesystem`` packages, ignoring Podman's runtime-injected
  ``/etc/hostname``, ``/etc/hosts``, and ``/etc/resolv.conf``).
* **Toolchain and runtime smoke checks:** ``clang++ -std=c++20`` exception
  unwinding + ``pthread_cancel()`` with ``libc++``/``libunwind`` passed;
  ``bc`` links ``libedit.so.0`` and evaluates ``6 * 7 = 42``; ``curio``
  ``mkpasswd -m sha512`` produces ``$6$`` hashes matching ``lovelibc``
  ``crypt()``; ``python3`` 3.13.7 (including ``setuptools``, ``packaging``,
  ``mesonbuild``, ``jinja2``), ``perl`` 5.042000, ``mke2fs`` 1.47.3,
  ``e2fsck`` 1.47.3, and ``fsck`` 2.41.1 all verify cleanly.
* **Carried-over Phase 2 and Phase 3 ``lovelibc`` runtime checks:**

  * ``bsdtar`` UTF-8 PAX extraction exits 0 under ``LC_ALL=C.UTF-8`` and
    returns non-zero under ``LC_ALL=C`` (expected POSIX ``C`` locale
    behavior).
  * ``credere`` ``stdbuf -o0`` and ``stdbuf -oL`` preload
    ``/opt/curve/lib/libstdbuf.so`` under ``lovelibc`` without error.
  * ``credere`` ``sort`` produces identical ASCII/code-point ordering under
    both ``LC_ALL=C`` and ``LC_ALL=C.UTF-8``.

``LLVM=1`` kernel build and three-boot QEMU/KVM verification
============================================================

``localhost/curve/kernel-build:latest`` (``5813b5edecf0``) was rebuilt on
``localhost/curve/base:phase6`` with ``make`` 4.4.1 and ``kmod`` 34.2
``depmod`` linked solely against ``lovelibc`` ``libc.so``, passing
``scripts/phase6/kernel-build/check-image.sh``.

Building Linux 6.16.1 with ``LLVM=1 LLVM_IAS=1`` inside this container
produced deterministic ``bzImage`` (SHA-256 ``df7a8e6e…``), 29 uncompressed
``.ko`` modules, and 1,018 UAPI headers (ADR 0021). ``scripts/phase6/vm/make-rootfs.sh``
assembled a ``glibc``-free ``lovelibc`` guest ``rootfs.ext4``, and
``scripts/phase6/vm/run-vm-tests.py`` passed all 12 checks across three KVM
boots:

* Boot 1: kernel 6.16.1 booted ``init=/sbin/init``, repaired dirty ``data.ext4``
  via stage-1 ``fsck``, expanded ``/etc/issue``, and logged in on ``ttyS0``.
* Stage-1 virtual mounts, ``/mnt/data`` ``rw``, ``/dev/vdc`` swap, hostname,
  sysctl (including ``net.ipv4.ping_group_range``), and loopback UP verified.
* ``mdevd-coldplug`` and ``/etc/mdev.conf`` permissions, plus ``$MODALIAS``
  autoloading of 6 virtual-hardware ``.ko`` modules and ``curio`` module tools.
* All 10 supervised ``runit`` services active (``mdevd``, ``syslogd``, ``klogd``,
  ``getty-tty1..6``, ``getty-ttyS0``), ``curio`` ``ip link/addr/route/neigh``,
  ``ping -c 1 127.0.0.1``, ``su -s /bin/sh nobody``, ``mkpasswd``, zero
  ``glibc``, and live ``repoc -Qkk`` verified in guest.
* ``plugd`` enumeration and live QMP USB hotplug (``device_add`` / ``device_del``)
  via ``mdevd -O 4`` netlink rebroadcast.
* Interactive ``getty`` + ``curio`` ``/bin/login``, per-tty ``utmp``/``wtmp``
  (``who`` showing both ``tty1`` and ``ttyS0``), logout, ``utmpset``, and
  ``runsv`` PID respawn on both ``tty1`` and ``ttyS0``.
* Boot 2 (console Ctrl-Alt-Del -> stage 3 -> persisted ``/mnt/data`` and
  ``random-seed`` ``0600``), Boot 3 (``/usr/sbin/reboot`` -> stage 3), clean
  ``/usr/sbin/poweroff`` (QEMU exit 0), and offline ``e2fsck -fn`` /
  ``dumpe2fs`` cleanliness checks passed.
