# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/coreutils.html
# title: 8.59. Coreutils-9.7
# pkg: coreutils-9.7.tar.xz

# >> First, apply a patch for a security problem identified upstream:
patch -Np1 -i ../coreutils-9.7-upstream_fix-1.patch

# >> POSIX requires that programs from Coreutils recognize character boundaries correctly even in multibyte locales. The following patch fixes this non-com
patch -Np1 -i ../coreutils-9.7-i18n-1.patch

# >> Now prepare Coreutils for compilation:
autoreconf -fv
automake -af
FORCE_UNSAFE_CONFIGURE=1 ./configure \
            --prefix=/usr            \
            --enable-no-install-program=kill,uptime

# >> Compile the package:
make

# >> Now the test suite is ready to be run. First, run the tests that are meant to be run as user root:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
make NON_ROOT_USERNAME=tester check-root
set -e
fi # TEST

# >> We're going to run the remainder of the tests as the tester user. Certain tests require that the user be a member of more than one group. So that thes
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
groupadd -g 102 dummy -U tester
set -e
fi # TEST

# >> Fix some of the permissions so that the non-root user can compile and run the tests:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
chown -R tester . 
set -e
fi # TEST

# >> Now run the tests (using /dev/null for the standard input, or two tests may be broken if building LFS in a graphical terminal or a session in SSH or G
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
su tester -c "PATH=$PATH make -k RUN_EXPENSIVE_TESTS=yes check" \
   < /dev/null
set -e
fi # TEST

# >> Remove the temporary group:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
groupdel dummy
set -e
fi # TEST

# >> Install the package:
make install

# >> Move programs to the locations specified by the FHS:
mv -v /usr/bin/chroot /usr/sbin
mv -v /usr/share/man/man1/chroot.1 /usr/share/man/man8/chroot.8
sed -i 's/"1"/"8"/' /usr/share/man/man8/chroot.8
