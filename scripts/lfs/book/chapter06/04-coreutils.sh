# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter06/coreutils.html
# title: 6.5. Coreutils-9.7
# pkg: coreutils-9.7.tar.xz

# >> Prepare Coreutils for compilation:
./configure --prefix=/usr                     \
            --host=$LFS_TGT                   \
            --build=$(build-aux/config.guess) \
            --enable-install-program=hostname \
            --enable-no-install-program=kill,uptime

# >> Compile the package:
make

# >> Install the package:
make DESTDIR=$LFS install

# >> Move programs to their final expected locations. Although this is not necessary in this temporary environment, we must do so because some programs har
mv -v $LFS/usr/bin/chroot              $LFS/usr/sbin
mkdir -pv $LFS/usr/share/man/man8
mv -v $LFS/usr/share/man/man1/chroot.1 $LFS/usr/share/man/man8/chroot.8
sed -i 's/"1"/"8"/'                    $LFS/usr/share/man/man8/chroot.8
