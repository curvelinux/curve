# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/xml-parser.html
# title: 8.44. XML::Parser-2.47
# pkg: XML-Parser-2.47.tar.gz

# >> Prepare XML::Parser for compilation:
perl Makefile.PL

# >> Compile the package:
make

# >> To test the results, issue:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
make test
set -e
fi # TEST

# >> Install the package:
make install
