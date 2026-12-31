# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/wheel.html
# title: 8.54. Wheel-0.46.1
# pkg: wheel-0.46.1.tar.gz

# >> Compile Wheel with the following command:
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD

# >> Install Wheel with the following command:
pip3 install --no-index --find-links dist wheel
