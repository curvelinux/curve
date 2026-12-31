# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/texinfo.html
# title: 8.72. Texinfo-7.2
# pkg: texinfo-7.2.tar.xz

# >> Fix a code pattern that causes Perl-5.42 or later to display a warning:
sed 's/! $output_file eq/$output_file ne/' -i tp/Texinfo/Convert/*.pm

# >> Prepare Texinfo for compilation:
./configure --prefix=/usr

# >> Compile the package:
make

# >> To test the results, issue:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
make check
set -e
fi # TEST

# >> Install the package:
make install

# >> Optionally, install the components belonging in a TeX installation:
make TEXMF=/usr/share/texmf install-tex

# >> The Info documentation system uses a plain text file to hold its list of menu entries. The file is located at /usr/share/info/dir. Unfortunately, due 
pushd /usr/share/info
  rm -v dir
  for f in *
    do install-info $f dir 2>/dev/null
  done
popd
