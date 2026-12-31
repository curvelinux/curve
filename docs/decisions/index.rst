.. SPDX-License-Identifier: 0BSD

==========================
Architecture decision log
==========================

Each file records one architecture decision: its context, the decision, and its consequences. Decisions that are later superseded remain in the log, with their status set to Superseded and a reference to the decision that replaced them.

.. list-table::
   :header-rows: 1
   :widths: 10 60 30

   * - ADR
     - Title
     - Status
   * - `0001 <0001-repository-name.rst>`_
     - Distribution repository name
     - Accepted
   * - `0002 <0002-implementation-languages.rst>`_
     - Implementation languages
     - Accepted
   * - `0003 <0003-init-system.rst>`_
     - Init system
     - Accepted
   * - `0004 <0004-package-management.rst>`_
     - Package management
     - Accepted
   * - `0005 <0005-kernel-build-tools.rst>`_
     - Kernel build tools
     - Superseded by ADR 0023
   * - `0006 <0006-build-time-exceptions.rst>`_
     - Python, Perl, and pre-generated configure scripts
     - Accepted
   * - `0007 <0007-possibly-permissive-components.rst>`_
     - Components that may already be permissive
     - Accepted
   * - `0008 <0008-bootstrap-baseline.rst>`_
     - Bootstrap baseline
     - Accepted
   * - `0009 <0009-project-license.rst>`_
     - License of Curve's own code
     - Accepted
   * - `0010 <0010-repository-visibility.rst>`_
     - Repository visibility
     - Accepted
   * - `0011 <0011-autotools-generated-scripts.rst>`_
     - Autotools-generated scripts
     - Accepted
   * - `0012 <0012-ncsa-license.rst>`_
     - NCSA license
     - Accepted
   * - `0013 <0013-bzip2-license.rst>`_
     - bzip2 license
     - Accepted
   * - `0014 <0014-lucent-awk-license.rst>`_
     - Lucent awk license
     - Accepted
   * - `0015 <0015-bootloader.rst>`_
     - Bootloader
     - Accepted
   * - `0016 <0016-system-shell.rst>`_
     - System shell
     - Accepted
   * - `0017 <0017-device-manager.rst>`_
     - Device manager
     - Accepted
   * - `0018 <0018-iproute2-replacement.rst>`_
     - iproute2 replacement
     - Accepted
   * - `0019 <0019-opt-in-copyleft-repository.rst>`_
     - Opt-in copyleft repository
     - Accepted
   * - `0020 <0020-package-repository-names.rst>`_
     - Package repository names
     - Accepted
   * - `0021 <0021-kernel-headers-install.rst>`_
     - rsync for kernel header install
     - Accepted
   * - `0022 <0022-rsync-for-users.rst>`_
     - rsync for users
     - Accepted
   * - `0023 <0023-kernel-build-container.rst>`_
     - Kernel build container contents
     - Accepted
   * - `0024 <0024-make-implementation.rst>`_
     - make implementation
     - Accepted
   * - `0025 <0025-libudev-implementation.rst>`_
     - libudev implementation
     - Accepted
   * - `0026 <0026-caldera-and-larry-wall-notices.rst>`_
     - Caldera and Larry Wall notices
     - Accepted
   * - `0027 <0027-archive-and-diff-tools.rst>`_
     - tar, gzip, diff and patch tools
     - Accepted
   * - `0028 <0028-phase3-userland-and-credere.rst>`_
     - Phase 3 userland tools and credere fork
     - Accepted
   * - `0029 <0029-repoc-implementation.rst>`_
     - repoc implementation
     - Accepted
   * - `0030 <0030-transitional-repository.rst>`_
     - Transitional repository
     - Accepted
   * - `0031 <0031-dependency-closure.rst>`_
     - Dependency closure
     - Accepted
   * - `0032 <0032-package-signing.rst>`_
     - Package and database signing
     - Accepted
   * - `0033 <0033-build-sandbox.rst>`_
     - Recipe build sandbox
     - Accepted
   * - `0034 <0034-reproducible-builds.rst>`_
     - Reproducible builds
     - Accepted
   * - `0035 <0035-vm-testing.rst>`_
     - VM and QEMU testing
     - Accepted
   * - `0036 <0036-bash-removal.rst>`_
     - Removal of bash from the base image
     - Accepted
   * - `0037 <0037-init-and-device-manager-versions.rst>`_
     - Init and device manager versions
     - Accepted
   * - `0038 <0038-init-support-programs.rst>`_
     - Programs that runit needs
     - Accepted
   * - `0039 <0039-credere-package-split.rst>`_
     - Packages of credere
     - Accepted
   * - `0040 <0040-libcurl-in-core.rst>`_
     - libcurl in the core repository
     - Accepted
   * - `0041 <0041-c-standard-library.rst>`_
     - C standard library
     - Accepted
   * - `0042 <0042-cmake-in-core.rst>`_
     - CMake in the core repository
     - Accepted
   * - `0043 <0043-phase5-build-tools-and-llvm.rst>`_
     - Phase 5 build tools and LLVM toolchain
     - Accepted
   * - `0044 <0044-phase6-lovelibc-transition.rst>`_
     - Phase 6 lovelibc C runtime transition
     - Accepted
   * - `0045 <0045-desktop-licenses-and-kestrelfs.rst>`_
     - Desktop permissive licenses, KestrelFS, and ABI
     - Accepted
   * - `0046 <0046-wayland-livegui-and-ci.rst>`_
     - Permissive Wayland Live GUI and Cloud CI Farm
     - Accepted
