# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/e2fsprogs.html
# title: 8.80. E2fsprogs-1.47.3
# pkg: e2fsprogs-1.47.3.tar.gz

# >> The E2fsprogs documentation recommends that the package be built in a subdirectory of the source tree:
mkdir -v build
cd       build

# >> Prepare E2fsprogs for compilation:
../configure --prefix=/usr       \
             --sysconfdir=/etc   \
             --enable-elf-shlibs \
             --disable-libblkid  \
             --disable-libuuid   \
             --disable-uuidd     \
             --disable-fsck

# >> Compile the package:
make

# >> To run the tests, issue:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
make check
set -e
fi # TEST

# >> Install the package:
make install

# >> Remove useless static libraries:
rm -fv /usr/lib/{libcom_err,libe2p,libext2fs,libss}.a

# >> This package installs a gzipped .info file but doesn't update the system-wide dir file. Unzip this file and then update the system dir file using the 
gunzip -v /usr/share/info/libext2fs.info.gz
install-info --dir-file=/usr/share/info/dir /usr/share/info/libext2fs.info

# >> If desired, create and install some additional documentation by issuing the following commands:
makeinfo -o      doc/com_err.info ../lib/et/com_err.texinfo
install -v -m644 doc/com_err.info /usr/share/info
install-info --dir-file=/usr/share/info/dir /usr/share/info/com_err.info

# >> /etc/mke2fs.conf contains the default value of various command line options of mke2fs. You may edit the file to make the default values suitable for y
sed 's/metadata_csum_seed,//' -i /etc/mke2fs.conf
