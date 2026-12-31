# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/flit-core.html
# title: 8.52. Flit-Core-3.12.0
# pkg: flit_core-3.12.0.tar.gz

# >> Build the package:
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD

# >> Install the package:
pip3 install --no-index --find-links dist flit_core
