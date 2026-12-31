# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/packaging.html
# title: 8.53. Packaging-25.0
# pkg: packaging-25.0.tar.gz

# >> Compile packaging with the following command:
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD

# >> Install packaging with the following command:
pip3 install --no-index --find-links dist packaging
