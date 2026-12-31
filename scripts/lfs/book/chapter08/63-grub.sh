# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/grub.html
# title: 8.64. GRUB-2.12
# pkg: grub-2.12.tar.xz

# >> Unset any environment variables which may affect the build:
unset {C,CPP,CXX,LD}FLAGS

# >> Add a file missing from the release tarball:
echo depends bli part_gpt > grub-core/extra_deps.lst

# >> Prepare GRUB for compilation:
./configure --prefix=/usr     \
            --sysconfdir=/etc \
            --disable-efiemu  \
            --disable-werror

# >> Compile the package:
make

# >> Install the package, and move the Bash completion support file to the location recommended by the Bash completion maintainers:
make install
mv -v /etc/bash_completion.d/grub /usr/share/bash-completion/completions
