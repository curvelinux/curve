# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/gcc.html
# title: 8.29. GCC-15.2.0
# pkg: gcc-15.2.0.tar.xz

# >> If building on x86_64, change the default directory name for 64-bit libraries to “lib”:
case $(uname -m) in
  x86_64)
    sed -e '/m64=/s/lib64/lib/' \
        -i.orig gcc/config/i386/t-linux64
  ;;
esac

# >> The GCC documentation recommends building GCC in a dedicated build directory:
mkdir -v build
cd       build

# >> Prepare GCC for compilation:
../configure --prefix=/usr            \
             LD=ld                    \
             --enable-languages=c,c++ \
             --enable-default-pie     \
             --enable-default-ssp     \
             --enable-host-pie        \
             --disable-multilib       \
             --disable-bootstrap      \
             --disable-fixincludes    \
             --with-system-zlib

# >> Compile the package:
make

# >> GCC may need more stack space compiling some extremely complex code patterns. As a precaution for the host distros with a tight stack limit, explicitl
ulimit -s -H unlimited

# >> Now remove several known test failures:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
sed -e '/cpython/d' -i ../gcc/testsuite/gcc.dg/plugin/plugin.exp
set -e
fi # TEST

# >> Test the results as a non-privileged user, but do not stop at errors:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
chown -R tester .
su tester -c "PATH=$PATH make -k check"
set -e
fi # TEST

# >> To extract a summary of the test suite results, run:
if [ "${RUN_TESTS:-0}" = 1 ]; then
set +e
../contrib/test_summary
set -e
fi # TEST

# >> Install the package:
make install

# >> The GCC build directory is owned by tester now, and the ownership of the installed header directory (and its content) is incorrect. Change the ownersh
chown -v -R root:root \
    /usr/lib/gcc/$(gcc -dumpmachine)/15.2.0/include{,-fixed}

# >> Create a symlink required by the FHS for "historical" reasons.
ln -svr /usr/bin/cpp /usr/lib

# >> Many packages use the name cc to call the C compiler. We've already created cc as a symlink in gcc-pass2, create its man page as a symlink as well:
ln -sv gcc.1 /usr/share/man/man1/cc.1

# >> Add a compatibility symlink to enable building programs with Link Time Optimization (LTO):
ln -sfv ../../libexec/gcc/$(gcc -dumpmachine)/15.2.0/liblto_plugin.so \
        /usr/lib/bfd-plugins/

# >> Now that our final toolchain is in place, it is important to again ensure that compiling and linking will work as expected. We do this by performing s
echo 'int main(){}' | cc -x c - -v -Wl,--verbose &> dummy.log
readelf -l a.out | grep ': /lib'

# >> Now make sure that we're set up to use the correct start files:
grep -E -o '/usr/lib.*/S?crt[1in].*succeeded' dummy.log

# >> Verify that the compiler is searching for the correct header files:
grep -B4 '^ /usr/include' dummy.log

# >> Next, verify that the new linker is being used with the correct search paths:
grep 'SEARCH.*/usr/lib' dummy.log |sed 's|; |\n|g'

# >> Next make sure that we're using the correct libc:
grep "/lib.*/libc.so.6 " dummy.log

# >> Make sure GCC is using the correct dynamic linker:
grep found dummy.log

# >> Once everything is working correctly, clean up the test files:
rm -v a.out dummy.log

# >> Finally, move a misplaced file:
mkdir -pv /usr/share/gdb/auto-load/usr/lib
mv -v /usr/lib/*gdb.py /usr/share/gdb/auto-load/usr/lib
