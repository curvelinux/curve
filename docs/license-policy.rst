.. SPDX-License-Identifier: 0BSD

==============
License policy
==============

Scope
=====

This policy covers Curve's base repository ``core``, the installation ISO,
and Curve's own code. Packages that are not in ``core``, under any public
licence, are offered through the ``extra`` repository, under the rules in
ADR 0019 and ADR 0020.

Components that Curve has not yet replaced are held in a transitional
repository that is not part of ``core`` and is not on the installation ISO
(ADR 0030).

Permitted licenses
==================

* MIT
* BSD-2-Clause
* BSD-3-Clause (including ``BSD-3-Clause-flex``, the UC Regents/LBL notice of
  ``flex``; see section A of ``audit/license-verification.rst`` and ADR 0043)
* ISC
* 0BSD
* Apache-2.0, including Apache-2.0 WITH LLVM-exception
* Zlib
* Public domain and equivalents (for example, Unlicense and CC0-1.0)
* NCSA (University of Illinois/NCSA), for LLVM's legacy code (ADR 0012)
* bzip2-1.0.6 (ADR 0013)
* The Lucent Technologies awk notice (HPND-style; no exact SPDX ID), for
  onetrue-awk (ADR 0014)
* The curl licence (SPDX ``curl``) of libcurl: an MIT-style notice with a
  no-advertising clause, like BSD-3-Clause and the Lucent notice; see section F of
  ``audit/license-verification.rst``
* Permissive desktop, font, X11, Khronos, database, archive, and SSH notices
  added in ADR 0045: ``FTL``, ``Libpng``, ``OFL-1.1``, ``OFL-1.1-RFN``,
  ``OFL-1.1-no-RFN``, ``Bitstream-Vera``, ``HPND``, ``HPND-sell-variant``,
  ``MIT-modern-variant``, ``MIT-open-group``, ``SGI-B-2.0``, ``Khronos``,
  ``ICU``, ``SSH-OpenSSH``, ``SSH-short``, ``blessing``, ``Info-ZIP``,
  ``BSD-2-Clause-Views``, and ``BSD-4-Clause-UC``

Any other license requires an architecture decision and an entry under
`License exceptions`_.

Prohibited licenses
===================

These are prohibited for the base system's userland, libraries, and build
tools, and for Curve's own code:

* GPL (any version)
* LGPL (any version)
* AGPL (any version)
* Any other copyleft license

License exceptions
==================

.. list-table::
   :header-rows: 1
   :widths: 20 20 25 35

   * - Component
     - License
     - Scope
     - Rationale
   * - Linux kernel and UAPI headers
     - GPL-2.0-only (headers: GPL-2.0 WITH Linux-syscall-note)
     - Shipped
     - No viable non-copyleft kernel with the same hardware support.
   * - GNU make, kmod (``depmod``), GCC and GNU binutils (until
       Phase 5), and bash (fallback only)
     - GPL-3.0-or-later; kmod GPL-2.0-or-later
     - Kernel build container only; never shipped in the Curve rootfs
     - The kernel build needs GNU make 4+ and ``depmod``. Other GNU tools
       it used are replaced by permissively licensed ones. See ADR 0023.
   * - Python 3
     - PSF-2.0
     - Build-time only
     - Required to build LLVM and other packages. See ADR 0006.
   * - Perl 5
     - Artistic-1.0-Perl OR GPL-1.0-or-later (used under the Artistic
       license)
     - Build-time only
     - Many upstream build systems need it. See ADR 0006.
   * - Autotools-generated build scripts in upstream tarballs
       (``configure``, ``config.guess``, ``config.sub``, ``ltmain.sh``,
       ``*.m4``)
     - GPL with the Autoconf or Libtool exception (for example
       GPL-3.0-or-later WITH Autoconf-exception-3.0)
     - Build-time only. Never installed or shipped, and never edited by
       Curve.
     - Building from pre-generated ``configure`` (ADR 0006) relies on these
       scripts. See ADR 0011.
   * - FreeBSD ``diff`` engine and ``diff3``: ``diff/diffreg.c`` and
       ``diff3/diff3.c`` of chimerautils
     - Caldera International license (BSD conditions plus an advertising
       acknowledgement; ``diffreg.c`` also has BSD-3-Clause parts)
     - Shipped (``diff``, ``diff3``), these two files only
     - No permissively licensed ``diff`` without this code exists. The
       advertising condition applies to advertising that names features or
       use of the programs. See ADR 0026.
   * - FreeBSD ``patch``: ``patch.c``, ``pch.c``, ``inp.c``, ``util.c``, the
       headers ``common.h``, ``inp.h``, ``pch.h`` and ``util.h``, and
       ``patch.1`` of chimerautils
     - BSD-1-Clause (Larry Wall's one-condition BSD license)
     - Shipped (``patch``), these files only
     - Not on the permitted list only because it has one condition instead
       of two. See ADR 0026. ``xmalloc.[ch]`` and ``backupfile.[ch]``, which
       carry other notices, are replaced by 0BSD files.
   * - QEMU (``qemu-system-x86_64`` and its tools)
     - GPL-2.0, with LGPL and permissively licensed parts
     - VM test container only, on the host side; never shipped in the Curve
       rootfs, a package, a repository or the ISO
     - Booting, mounting, coldplug and device nodes cannot be tested in a
       rootless container. See ADR 0035.
   * - pacman family (``pacman``, ``makepkg``, ``repo-add``, ``repo-remove``,
       ``vercmp``, ``pacman-key``, ``fakeroot``)
     - GPL-2.0-or-later, GPL-3.0-or-later
     - Host-side test container only, as black-box format, database and
       version-comparison oracles for ``repoc``; never shipped in the Curve
       rootfs, a package, a repository or the ISO
     - Validates ``repoc`` package archives, sync/local databases and version
       comparison against the reference implementation. See ADR 0029 and
       ADR 0035.
   * - Limine BIOS first stage
     - Derived from CC-BY-3.0 code, which Limine states it relicensed under
       BSD-2-Clause
     - Shipped (bootloader). Ship Limine's ``3RDPARTY.md`` with it.
     - Lets Curve boot on BIOS machines. See ADR 0015.
   * - Mozilla root certificate list (``certdata.txt`` of the NSS trust store,
       and the PEM bundle derived from it)
     - MPL-2.0 for the list; the certificates are public data
     - Shipped, as the one CA bundle of the base image, under
       ``/etc/ssl/cert.pem``. Data only: no code of the MPL list is shipped.
     - The image needs root certificates for HTTPS (``repoc``, curl). OpenBSD
       ships its bundle derived from the same list. The bundle carries the
       MPL-2.0 notice and the source of the list. See audit section G.

"Build-time only" means the tool runs in a build container to produce Curve
packages and is not installed in the Curve rootfs. A build-time-only tool
that later needs to ship requires a new architecture decision.

"Test-time only" means the tool runs on the host side, in a test container,
to test Curve's images and packages, and is not installed in the Curve rootfs,
a package or the ISO. A GPL test tool is permitted on the host side only, and
only with an entry in the exception table. A test-time-only tool that later
needs to ship requires a new architecture decision.

Clean-room rules
================

* Never open, read, or copy from GNU or other GPL source code while writing
  or extending Curve components.
* Use only POSIX specifications, Linux man-pages, permissively licensed
  documentation, and the black-box behavior of the command-line tool.
* Documentation under a share-alike license (for example CC-BY-SA-4.0) may be
  read but not copied (ADR 0029).
* Permissively licensed code may be borrowed if its license is permitted. The
  borrowed file keeps its notice, and its origin and license are recorded
  (ADR 0029).
* Each new component records which references it used in its design notes.

Verification
============

Before a component is adopted, check its license against the actual source
tree (``LICENSE``/``COPYING`` files and per-file SPDX headers), not just the
license an index reports. Optional parts with different licenses (for
example, ``xz``'s ``xzgrep`` scripts) must be disabled at build time, and the
build must record this.
