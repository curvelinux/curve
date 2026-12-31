# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/vim.html
# title: 8.73. Vim-9.1.1629
# pkg: vim-9.1.1629.tar.gz

# >> First, change the default location of the vimrc configuration file to /etc:
echo '#define SYS_VIMRC_FILE "/etc/vimrc"' >> src/feature.h

# >> Prepare Vim for compilation:
./configure --prefix=/usr

# >> Compile the package:
make

# >> To prepare the tests, ensure that user tester can write to the source tree and exclude one file containing tests requiring curl or wget:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
chown -R tester .
sed '/test_plugin_glvs/d' -i src/testdir/Make_all.mak
set -e
fi # TEST

# >> Now run the tests as user tester:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
su tester -c "TERM=xterm-256color LANG=en_US.UTF-8 make -j1 test" \
   &> vim-test.log
set -e
fi # TEST

# >> Install the package:
make install

# >> Many users reflexively type vi instead of vim. To allow execution of vim when users habitually enter vi, create a symlink for both the binary and the 
ln -sv vim /usr/bin/vi
for L in  /usr/share/man/{,*/}man1/vim.1; do
    ln -sv vim.1 $(dirname $L)/vi.1
done

# >> By default, Vim's documentation is installed in /usr/share/vim. The following symlink allows the documentation to be accessed via /usr/share/doc/vim-9
ln -sv ../vim/vim91/doc /usr/share/doc/vim-9.1.1629

# >> By default, vim runs in vi-incompatible mode. This may be new to users who have used other editors in the past. The “nocompatible” setting is included
cat > /etc/vimrc << "EOF"
" Begin /etc/vimrc

" Ensure defaults are set before customizing settings, not after
source $VIMRUNTIME/defaults.vim
let skip_defaults_vim=1

set nocompatible
set backspace=2
set mouse=
syntax on
if (&term == "xterm") || (&term == "putty")
  set background=dark
endif

" End /etc/vimrc
EOF

# >> Documentation for other available options can be obtained by running the following command:
# [curve] interactive/example command skipped:
#   vim -c ':options'
