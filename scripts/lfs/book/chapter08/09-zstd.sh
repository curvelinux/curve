# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/zstd.html
# title: 8.10. Zstd-1.5.7
# pkg: zstd-1.5.7.tar.gz

# >> Compile the package:
make prefix=/usr

# >> To test the results, issue:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
make check
set -e
fi # TEST

# >> Install the package:
make prefix=/usr install

# >> Remove the static library:
rm -v /usr/lib/libzstd.a
