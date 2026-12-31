.. SPDX-License-Identifier: 0BSD

=============================
Workspace and container model
=============================

Rules
=====

* Every build, experiment, and rootfs assembly runs in a rootless Podman
  container.
* The host filesystem is never modified, except for this repository and the
  named Podman volumes.

Image chain
===========

The bootstrap starts from ``docker.io/library/archlinux`` and builds
``curve/lfs-host``. Chapters 5–6 run as the ``lfs`` user in the
``curve-lfs`` volume. Podman imports that tree as ``curve/lfs:ch6`` and
commits chapters 7 and 8 as ``curve/lfs:ch7`` and ``curve/base:phase0``.

Phases 1–5 build pairs of images from the preceding base. The shadow
image retains the original programs for comparison. Phase 6 rebuilds
the base against lovelibc. The ISO builders run in the Phase 6 image
and assemble a separate root filesystem from packages.

* ``scripts/phase0.sh`` builds the phase 0 chain, one stage at a time
  (``host``, ``fetch``, ``ch5-6``, ``ch7``, ``ch8``).
* Podman containers replace the LFS chroot: ``podman run`` provides
  ``/dev``, ``/proc``, ``/sys`` and ``/run``, so the book's
  virtual-filesystem and chroot steps are not run.
* Chapters 7 and 8 run with ``--network=none`` and ``--no-hosts``, so the
  ``/etc/hosts`` the book writes is kept in the image.
* If chapter 7 or 8 fails, the container is committed as
  ``curve/lfs:ch7-wip`` or ``curve/lfs:ch8-wip``. Each finished book page
  leaves a marker in ``/var/lib/curve-build``, so a re-run with
  ``FROM=<wip image>`` continues at the page that failed.
* For phases 1–5, ``scripts/phaseN/build-images.sh`` drives
  ``containers/Containerfile.phaseN``. The ``phaseN-shadow`` tag keeps
  both sets of tools. The ``phaseN`` tag contains the replacements.
* To roll back a phase, remove its tag and rebuild from the previous phase's
  tag.
* Before an image is rebuilt under its tag, the old image is kept under a
  second tag: ``-prev``, and ``-prev2`` for a second rebuild
  (``phase3-prev2``). Tagged images are not removed.

Phase 3 scripts
===============

``scripts/phase3/`` holds the Phase 3 build and verification scripts, in the
layout of ``scripts/phase2/``.

``make-context.sh``, ``build-images.sh``
    Pack the pinned ``curio`` and ``credere`` commits
    (``curio.rev``, ``credere.rev``) with ``git archive`` into a build
    context and build ``phase3-shadow`` and ``phase3``. ``build-tools.sh``,
    ``build-credere.sh`` and ``check-credere.sh`` run in the build stage.
    ``run-credere.sh`` builds and checks the ``credere`` programs alone.

``programs.list``, ``manifests/``, ``gen-manifests.sh``, ``remove-gnu.sh``
    The programs of the seven GNU packages and the source of each
    replacement, the files that the packages install, and the removal stage.

``run-pass.sh``, ``pkg-inner.sh``, ``recipes/``
    Build one package per container in a pass (``baseline``, ``shadow`` or
    ``removal``) and record the digests of the installed files and the calls
    of the traced programs.

``check-image.sh``, ``check-removal.sh``, ``compare-passes.sh``
    Checks inside the images and the comparison of the passes with the
    baseline. ``run-all.sh`` runs the whole verification.

Phase 4 scripts
===============

``scripts/phase4/`` holds the Phase 4 build and verification scripts, in the
layout of ``scripts/phase3/``. Phase 4 replaces bash by oksh as ``/bin/sh``
(ADR 0016, ADR 0036), so that the base stays permissive-first, and builds the
init components (ADR 0037). The images
are built from ``phase3``: ``phase4-shadow`` has oksh as ``/bin/sh`` and
still has bash, and ``phase4`` has bash removed.

``sources.list``, ``make-context.sh``, ``build-images.sh``, ``build-tools.sh``
    The pinned archives (oksh 7.9, runit 2.3.1, skalibs 2.16.0.0 and
    mdevd 0.1.8.2, each with its SHA-256 and license), the build context
    (only the oksh archive goes into the image build), and the two images.
    ``build-tools.sh`` applies ``patches/oksh/`` (ADR 0016), builds oksh in
    two directories (the binaries must be equal) and installs ``oksh``, the
    ``sh`` link, the manual pages and the notices.

``gen-manifests.sh``, ``manifests/``, ``remove-bash.sh``
    The files of the bash package, the files of other packages that go with
    bash (programs that cannot run without it, and the udev rule of
    ``e2scrub``), the known exceptions of the checks, and the removal stage.
    The removal also changes the shebang of ``ldd``, ``tzselect``,
    ``sotruss`` and ``xtrace`` to ``#!/bin/sh`` and the login shell of root
    and the default shell of ``useradd`` to ``/bin/sh``.

``run-pass.sh``, ``pkg-inner.sh``, ``recipes/``, ``run-all.sh``
    The 19-package verification of Phase 3 with the same packages: one
    package per container in a pass. The baseline pass runs on ``phase3``
    (bash is ``/bin/sh``), the shadow pass on ``phase4-shadow`` with a
    tripwire in place of bash, and the removal pass on ``phase4``. Every pass
    sets ``SOURCE_DATE_EPOCH`` to a constant, because some manual pages carry
    the date of the build. ``recipes/p3-autoconf.sh`` sets
    ``TEST_PARALLEL_AUTOTEST``, so that the parallel tests of autoconf run
    with a shell other than bash.

``check-image.sh``, ``check-removal.sh``, ``compare-passes.sh``
    The checks inside the images (oksh as ``sh``, the ``test`` builtin, POSIX
    shell cases, the real and effective ids, line editing on a terminal, the
    interpreters of every script, the glibc scripts) and the comparison of the
    passes with the baseline. The checks of Phase 3 run against both Phase 4
    images as well.

``build-init.sh``, ``run-init.sh``, ``run-w13-checks.sh``
    Build runit, skalibs and mdevd twice and compare the staged files, run
    the upstream test of runit and the smoke tests (services, ``chpst``,
    ``svlogd``, mdevd on netlink in namespaces, and ``runit-init`` as PID 1 of
    a container).

``kernel-build/``, ``vm/``
    Build and verify ``curve/kernel-build``
    (``containers/Containerfile.kernel-build``, ADR 0021, ADR 0023) and
    ``curve/vm-test`` (``containers/Containerfile.vm-test``, ADR 0035), build
    the guest Linux 6.16.1 kernel and uncompressed ``.ko`` modules, assemble
    the guest ext4 and swap disk images, and run the three-boot QEMU/KVM test
    suite (``scripts/phase4/vm/run-w14.sh``).

``tests/``
    ``test-builtin.sh`` and ``shell-posix.sh`` (cases written from POSIX; the
    second also holds the cases of the translated string ``$"..."``),
    ``pty-edit.py`` (emacs and vi line editing), ``glibc-scripts.sh`` (the four
    scripts of glibc run under bash and oksh, and by their own names),
    ``shebang-scan.py``, ``bash-tripwire.c``, and the fixtures of the init
    tests.

The 19-package passes, the image checks and the comparison are started
detached with ``scripts/phase4/run-all.sh WORKDIR DLDIR STRESS_SRC``.

Toolchain and runtime
=====================

``scripts/phase5/build-images.sh`` builds the toolchain images.
``scripts/phase5/run-all.sh`` compares the package builds.
Inside the assembled Phase 6 container, ``scripts/phase6/check-image.sh`` and
``scripts/phase6/check-removal.sh`` check the new runtime and the
removal of bootstrap libraries. See the `Phase 6 report
<../audit/phase6-verification.rst>`_ for the package set and VM tests.

Live images
===========

Both builders expect a local ``localhost/curve/base:phase6`` image with
``mkfs.erofs`` and prebuilt package archives. The boot tests use
``localhost/curve/vm-test:latest`` and run both BIOS and UEFI by default.
Set ``MODES=bios`` or ``MODES=uefi`` to run just one.

By default, the scripts look for ``work/`` and ``curve-bin/`` alongside
the ``curve/`` checkout. Set ``CURVE_WORKSPACE`` to the absolute path of
another directory containing those trees. Individual directory settings
take precedence.

Console image
    ``scripts/phase7/iso/build-iso.sh`` reads ``P7_PKGS``
    (``work/p7-final/pkg``) and optionally ``P6_PKGS``
    (``work/p6/pkg/verified``) and ``P8_PKGS`` (unset by default).
    Run ``scripts/phase7/iso/test-iso-qemu.sh`` to boot the result.
    Both scripts default to ``work/p7-iso`` for the image.

Graphical image
    ``scripts/phase8/livegui/build-livegui-iso.sh`` reads ``BASE_PKGS``
    (``curve-bin/packages/x86_64``). Additional package directories
    under ``work/`` default to ``p9-kestrel/pkg``, ``p9-extra/pkg``,
    ``p9-gui/pkg``, ``p9-yserver/pkg`` and ``p9-livegui/pkg``.
    Run ``scripts/phase8/livegui/test-livegui-qemu.sh`` to boot the result.
    Both scripts default to ``work/p9-livegui`` for the image.

Both builders look for signing keys in ``REPO_KEY_DIR``
(``work/p7-final/repo``). To use a different image directory, set
``OUT_DIR`` for the build and ``ISO_DIR`` for the test. Test logs go
to ``$ISO_DIR/logs`` unless ``LOG_DIR`` is set.

Book scripts
============

``scripts/lfs/extract-book.py``
    Generates ``scripts/lfs/book/chapterNN/*.sh`` from the LFS 12.4 HTML
    book. The commands are LFS computer instructions under the MIT license,
    so the generated files carry ``SPDX-License-Identifier: MIT``.

``scripts/lfs/apply-deviations.sh``
    Applies Curve's changes to the generated scripts.

``scripts/lfs/skip-pages``
    Lists pages the container model replaces.

``scripts/lfs/run-chapter.sh``
    Runs the pages in order. Test suites run only when ``RUN_TESTS=1``.

Resource limits
===============

``scripts/config.sh`` holds the limits that every ``podman run`` and
``podman build`` uses:

* CPU: ``--cpus=$CURVE_CPUS`` (default 8). ``podman build`` has no
  ``--cpus``, so it gets the same limit as a CFS quota.
* Memory: ``--memory=$CURVE_MEM --memory-swap=$CURVE_MEM`` (default 12g).
* Make jobs: ``MAKEFLAGS=-j$JOBS``, where ``JOBS`` defaults to
  ``CURVE_CPUS``.
* Priority: book pages run under ``nice -n $CURVE_NICE`` (default 19).
* Watchdog: if a stage log stops growing for ``CURVE_WATCHDOG_MIN``
  minutes (default 20) while its container is running, the stall is
  reported to stderr and to ``<stage>.log.watchdog``.

Volumes
=======

``curve-sources``
    Source tarballs, verified against the LFS ``md5sums``. Mounted at
    ``$LFS/sources`` (chapters 5–6) or ``/sources`` (chapters 7–8).
    Excluded from the images.

``curve-lfs``
    The ``$LFS`` tree during chapters 5–6.

Locale
======

From Phase 2 on, builds and tests of the stress packages run with
``LC_ALL=C.UTF-8`` (set in ``scripts/phase2/pkg-inner.sh`` and
``scripts/phase3/pkg-inner.sh``, and for the image checks in
``scripts/phase2/run-pass.sh`` and ``scripts/phase3/run-pass.sh``). ``bsdtar`` exits with status 1 in
the C locale for archives that contain UTF-8 file names. ``repoc`` build
containers set the same while the C library is glibc (ADR 0027).

PATH shadowing
==============

Replacement tools are installed under ``/opt/curve/bin``. Each phase image
puts that directory first in ``$PATH``.

A replacement is verified only when both of these hold:

1. The stress-test packages build with the GNU tool shadowed.
2. The stress-test packages still build after the GNU tool has been deleted
   from the image.

Kernel build and VM test containers
===================================

``curve/kernel-build`` (``containers/Containerfile.kernel-build``) is a
separate image that contains the kernel's build-only tools, as listed in
ADR 0021 and ADR 0023. Its only output is kernel, module and UAPI header
artifacts.

``curve/vm-test`` (``containers/Containerfile.vm-test``) is a separate
host-side test image that adds QEMU (``qemu-system-x86_64`` and its tools) on
top of ``curve/base:phase4`` to run real kernel boot, coldplug, console login,
hotplug and shutdown tests (ADR 0035).

Neither image is shipped or used as a parent of a ``curve/base`` image.
