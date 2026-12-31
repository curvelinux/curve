# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter06/file.html
# title: 6.7. File-5.46
# pkg: file-5.46.tar.gz

# >> The file command on the build host needs to be the same version as the one we are building in order to create the signature file. Run the following co
mkdir build
pushd build
  ../configure --disable-bzlib      \
               --disable-libseccomp \
               --disable-xzlib      \
               --disable-zlib
  make
popd

# >> Prepare File for compilation:
./configure --prefix=/usr --host=$LFS_TGT --build=$(./config.guess)

# >> Compile the package:
make FILE_COMPILE=$(pwd)/build/src/file

# >> Install the package:
make DESTDIR=$LFS install

# >> Remove the libtool archive file because it is harmful for cross compilation:
rm -v $LFS/usr/lib/libmagic.la
