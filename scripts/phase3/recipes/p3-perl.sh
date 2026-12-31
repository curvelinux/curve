#!/bin/sh
# SPDX-License-Identifier: 0BSD
# perl 5.42.0 (LFS options): Configure, build and the harness test run.
# shellcheck disable=SC2034 # read by pkg-inner.sh, which sources this file
src=lfs
tarball=perl-5.42.0.tar.xz
dir=perl-5.42.0
phases="configure build check"
check_timeout=3600
configure() { ./Configure -des -Dprefix=/usr -Dcc=gcc; }
build() { make -j"$JOBS"; }
# lib/charnames.t tests a random sample of Unicode names unless the seed is
# fixed, which changes the harness's Tests= total from run to run (audit D20).
check() { PERL_TEST_CHARNAMES_SEED=12345 TEST_JOBS=$JOBS make test_harness; }
