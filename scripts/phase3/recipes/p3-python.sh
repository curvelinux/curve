#!/bin/sh
# SPDX-License-Identifier: 0BSD
# Python 3.13.7 (LFS options): configure, build, a subset of the test suite that runs subprocesses and file tools.
# shellcheck disable=SC2034 # read by pkg-inner.sh, which sources this file
src=lfs
tarball=Python-3.13.7.tar.xz
dir=Python-3.13.7
phases="configure build check"
check_timeout=2400
configure() { ./configure --prefix=/usr --enable-shared --with-system-expat --enable-optimizations=no; }
build() { make -j"$JOBS"; }
check() { LD_LIBRARY_PATH=$PWD ./python -m test -j"$JOBS" test_subprocess test_shutil test_os test_posix test_glob test_fnmatch test_pathlib test_tarfile test_zipfile test_sysconfig test_site test_tempfile test_pty test_select test_re test_locale test_time; }
