# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/lz4.html
# title: 8.9. Lz4-1.10.0
# pkg: lz4-1.10.0.tar.gz

# >> Compile the package:
make BUILD_STATIC=no PREFIX=/usr

# >> To test the results, issue:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
make -j1 check
set -e
fi # TEST

# >> Install the package:
make BUILD_STATIC=no PREFIX=/usr install
