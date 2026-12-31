# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/cleanup.html
# title: 8.85. Cleaning Up

# >> Finally, clean up some extra files left over from running tests:
rm -rf /tmp/{*,.*}

# >> There are also several files in the /usr/lib and /usr/libexec directories with a file name extension of .la. These are "libtool archive" files. On a m
find /usr/lib /usr/libexec -name \*.la -delete

# >> The compiler built in Chapter 6 and Chapter 7 is still partially installed and not needed anymore. Remove it with:
find /usr -depth -name $(uname -m)-lfs-linux-gnu\* | xargs rm -rf

# >> Finally, remove the temporary 'tester' user account created at the beginning of the previous chapter.
userdel -r tester
