# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/setuptools.html
# title: 8.55. Setuptools-80.9.0
# pkg: setuptools-80.9.0.tar.gz

# >> Build the package:
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD

# >> Install the package:
pip3 install --no-index --find-links dist setuptools
