.. SPDX-License-Identifier: 0BSD

========================
Phase 0 baseline build
========================

:Baseline: LFS 12.4, SysV variant (ADR 0008)
:Result: ``localhost/curve/base:phase0`` (image ID ``839f3199cb69``)
:Built: 2025-09-04
:Driver: ``scripts/phase0.sh host fetch ch5-6 ch7 ch8``

Images
======

.. list-table::
   :header-rows: 1
   :widths: 35 15 50

   * - Tag
     - Size
     - Contents
   * - ``localhost/curve/lfs-host``
     - 1.32 GB
     - Throwaway Arch Linux build host (``containers/Containerfile.host``)
   * - ``localhost/curve/lfs:ch6``
     - 3.72 GB
     - ``$LFS`` after chapters 5–6 and the 7.2 ownership change
   * - ``localhost/curve/lfs:ch7``
     - 4.11 GB
     - Temporary system after chapter 7
   * - ``localhost/curve/base:phase0``
     - 7.72 GB
     - Complete chapter 8 system

The image sizes are cumulative layer sizes. The ``phase0`` root filesystem
itself is 1.5 GB (``du -sx /``). Earlier layers still hold ``/tools`` and
files that later stages deleted. Flattening the image would reclaim that
space but would drop the per-chapter rollback snapshots.

``localhost/curve/lfs:ch8-wip`` is an intermediate resume snapshot and can
be removed by its explicit tag.

Verification
============

``localhost/curve/base:phase0`` was checked as follows:

* Completion markers in ``/var/lib/curve-build`` cover every executed page:

  * chapter 5: 5 of 5
  * chapter 6: 17 of 17
  * chapter 7: 9 of 12 (3 pages replaced by the container model)
  * chapter 8: 82 of 83 (1 page skipped)

* ``/tools``, the ``tester`` account, and ``x86_64-lfs-linux-gnu`` paths are
  gone.
* GCC 15.2.0, binutils 2.45, and glibc 2.42 compile and run a test program.
  The program uses ``/lib64/ld-linux-x86-64.so.2`` as its interpreter.
* ``/etc/localtime`` points to ``UTC``, and the ``/etc/hosts`` written by the
  book is kept in the image.

Host
====

Host tool versions, from LFS 2.2 ``version-check.sh``, are recorded in
``audit/host-version-check.txt``. All checks pass. The host's GCC (16.2.1)
is newer than the GCC that LFS 12.4 was tested with (see restart 3).

Resource limits
===============

``scripts/config.sh`` defines the build limits, and every ``podman run`` and
``podman build`` applies them:

.. list-table::
   :header-rows: 1
   :widths: 30 25 45

   * - Limit
     - Default
     - Mechanism
   * - CPU (``CURVE_CPUS``)
     - 8
     - ``--cpus``. ``podman build`` uses the equivalent CFS quota.
   * - Memory (``CURVE_MEM``)
     - 12g
     - ``--memory`` and ``--memory-swap``
   * - Make jobs (``JOBS``)
     - 8
     - ``MAKEFLAGS=-j8`` and ``TESTSUITEFLAGS=-j8``
   * - Priority (``CURVE_NICE``)
     - 19
     - Book pages run under ``nice -n 19``
   * - Watchdog (``CURVE_WATCHDOG_MIN``)
     - 20 min
     - Reports a stage whose log stops growing while its container is
       running

Test suites
===========

Package test suites are not run by default. ``RUN_TESTS=1`` enables them.
The extractor marks as test-only:

* the test commands themselves
* steps that inspect test results (for example ``grep '^FAIL:'``)
* test setup and teardown (for example the ``dummy`` group in coreutils)

Timing
======

.. list-table::
   :header-rows: 1
   :widths: 40 20

   * - Stage
     - Net build time
   * - Chapter 5
     - 7 min 45 s
   * - Chapter 6
     - 11 min 24 s
   * - Chapter 7
     - 5 min 51 s
   * - Chapter 8
     - 35 min 0 s
   * - Total
     - about 60 min

The net times are the sum of the per-page times in the completion markers.

Elapsed time was 2 h 16 min, from building the host image to committing
``phase0``. This includes source downloads, the
restarts below, and a 35-minute hang. The longest pages were:

* GCC: 409 s
* glibc: 194 s
* gettext: 188 s
* Python: 141 s

Deviations from the book
========================

Container model
---------------

* **4.2–4.4:** done inside the host container. The build environment is a
  clean ``env -i`` environment that matches ``~/.bashrc``, with ``set +h``
  applied as ``bash +h``.
* **7.2:** run as root in the host container before the ``$LFS`` tree is
  imported as an image.
* **7.3 and 7.4:** not run. ``podman run`` provides ``/dev``, ``/proc``,
  ``/sys``, and ``/run``, and replaces ``chroot``.
* **7.13:** the backup of the temporary system (unmount, then ``tar``) is
  replaced by the ``curve/lfs:ch7`` snapshot.
* **8.2:** illustrative examples only; not run.
* **Chapters 7–8** run with ``--network=none`` and ``--no-hosts``.
* **Source tarballs** are extracted with ``--no-same-owner``. Build-tree
  ownership does not matter, and uids beyond the rootless user namespace
  cannot be set.

Commands not run
----------------

Interactive or example-only commands are dropped in every chapter. Each one
is recorded as a ``# [curve] ... skipped`` comment:

* ``chroot ... --login``
* ``exec /usr/bin/bash --login`` (twice)
* ``exit``
* ``tzselect``
* ``passwd root``
* ``vim -c ':options'``

Optional procedures inside book notes are also dropped:

* the glibc upgrade-on-a-running-system steps
* ``ABI=32`` for GMP
* the libxcrypt ABI 1 compatibility build
* the ncurses ABI 5 compatibility build

Warnings are kept.

Choices for book placeholders
-----------------------------

* Timezone: ``UTC``.
* groff ``PAGE``: ``A4``.
* No root password is set.

Host compatibility
------------------

* **5.3:** GCC pass 1 is built with ``CXX="g++ -std=gnu++17"``. The host's
  GCC 16 defaults to C++20, where GCC 15.2's ``libcody`` fails to compile.
* **7.6:** ``ln -sfv`` is used for ``/etc/mtab``, because Podman already
  creates that symlink.
* **8.84:** the final strip loop runs without errexit. The book states that
  "file format not recognized" errors from that loop can be ignored.

Sources
-------

* GNU URLs use ``https://mirrors.kernel.org/gnu`` (``CURVE_GNU_MIRROR``)
  instead of the ``ftpmirror.gnu.org`` redirector.
* A file that is missing or fails its checksum is fetched from the LFS
  package mirror (``CURVE_LFS_MIRROR``).
* Every file is checked against the LFS ``md5sums``: all 94 match.
  ``dbus-1.16.2`` is in ``wget-list-sysv`` but not in ``md5sums``, and the
  SysV build does not use it.

Restarts
========

.. list-table::
   :header-rows: 1
   :widths: 6 22 44 28

   * - #
     - Stage
     - Root cause
     - Fix
   * - 1
     - fetch
     - The ``ftpmirror.gnu.org`` redirector chose a mirror with an expired
       TLS certificate.
     - Use a fixed GNU mirror. TLS verification stays on.
   * - 2
     - fetch
     - The upstream URL for the ``ncurses-6.5-20250809`` snapshot returns
       404.
     - Fall back to the LFS package mirror, verified by md5.
   * - 3
     - ch5 GCC pass 1
     - Host GCC 16 defaults to C++20, and ``libcody`` fails to build.
     - ``-std=gnu++17`` for pass 1 only.
   * - 4
     - ch6 ncurses
     - The extractor's page regex rejected ``+``, so 5.6 (libstdc++) was
       never extracted.
     - Allow ``+`` in page names.
   * - 5
     - ch5 libstdc++
     - The title "Libstdc++ from GCC-15.2.0" did not map to a tarball.
     - Generic "X from Y" title mapping.
   * - 6
     - ch7 createfiles
     - Podman pre-creates ``/etc/mtab``.
     - ``ln -sfv``.
   * - 7
     - ch8 binutils
     - The test-result step ``grep '^FAIL:'`` exits 1 when no tests have
       run.
     - Classified as a test step.
   * - 8
     - ch8 GMP
     - Commands inside book notes were extracted, including
       ``ABI=32 ./configure``. The glibc upgrade-note steps had already
       run.
     - Skip commands inside notes. Chapter 8 restarted from the clean
       ``curve/lfs:ch7``.
   * - 9
     - ch8 less
     - The ``less-679`` tarball stores uid 197609, which lies outside the
       rootless user namespace.
     - ``tar --no-same-owner``.
   * - 10
     - ch8 coreutils
     - The test teardown ``groupdel dummy`` failed because the tests had
       not run.
     - Classified as a test step.
   * - 11
     - ch8 vim
     - ``vim -c ':options'`` waited about 35 minutes for terminal input.
     - Interactive-command filter for all chapters, plus the watchdog. The
       hung ``vim`` process was terminated.
   * - 12–13
     - ch8 vim (resume)
     - The run that hung had already installed vim, so re-running
       ``make install`` failed on existing symlinks (``ex``, ``view``, then
       ``rvim``).
     - Removed vim's links from ``curve/lfs:ch8-wip``.
   * - 14
     - ch8 stripping
     - errexit stopped on the expected "file format not recognized"
       errors (see 8.84 above). A watchdog-wrapper bug re-enabled errexit,
       so the failed state was not committed.
     - Strip loop runs without errexit; wrapper fixed. Resumed from the
       pre-vim snapshot, so the libraries were not stripped twice.

Book scripts are regenerated with ``scripts/lfs/extract-book.py`` and
``scripts/lfs/apply-deviations.sh``. Regenerating reproduces the committed
``scripts/lfs/book`` exactly.
