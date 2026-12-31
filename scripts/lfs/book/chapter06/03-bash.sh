# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter06/bash.html
# title: 6.4. Bash-5.3
# pkg: bash-5.3.tar.gz

# >> Prepare Bash for compilation:
./configure --prefix=/usr                      \
            --build=$(sh support/config.guess) \
            --host=$LFS_TGT                    \
            --without-bash-malloc

# >> Compile the package:
make

# >> Install the package:
make DESTDIR=$LFS install

# >> Make a link for the programs that use sh for a shell:
ln -sv bash $LFS/bin/sh
