# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/util-linux.html
# title: 8.79. Util-linux-2.41.1
# pkg: util-linux-2.41.1.tar.xz

# >> Prepare Util-linux for compilation:
./configure --bindir=/usr/bin     \
            --libdir=/usr/lib     \
            --runstatedir=/run    \
            --sbindir=/usr/sbin   \
            --disable-chfn-chsh   \
            --disable-login       \
            --disable-nologin     \
            --disable-su          \
            --disable-setpriv     \
            --disable-runuser     \
            --disable-pylibmount  \
            --disable-liblastlog2 \
            --disable-static      \
            --without-python      \
            --without-systemd     \
            --without-systemdsystemunitdir        \
            ADJTIME_PATH=/var/lib/hwclock/adjtime \
            --docdir=/usr/share/doc/util-linux-2.41.1

# >> Compile the package:
make

# >> Running the test suite as the root user can be harmful to your system. To run it, the CONFIG_SCSI_DEBUG option for the kernel must be available in the
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
bash tests/run.sh --srcdir=$PWD --builddir=$PWD
set -e
fi # TEST

# >> Running the test suite as the root user can be harmful to your system. To run it, the CONFIG_SCSI_DEBUG option for the kernel must be available in the
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
touch /etc/fstab
chown -R tester .
su tester -c "make -k check"
set -e
fi # TEST

# >> Install the package:
make install
