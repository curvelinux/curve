# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/jinja2.html
# title: 8.75. Jinja2-3.1.6
# pkg: jinja2-3.1.6.tar.gz

# >> Build the package:
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD

# >> Install the package:
pip3 install --no-index --find-links dist Jinja2
