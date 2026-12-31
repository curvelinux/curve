# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter07/cleanup.html
# title: 7.13. Cleaning up and Saving the Temporary System

# >> First, remove the currently installed documentation files to prevent them from ending up in the final system, and to save about 35 MB:
rm -rf /usr/share/{info,man,doc}/*

# >> Second, on a modern Linux system, the libtool .la files are only useful for libltdl. No libraries in LFS are loaded by libltdl, and it's known that so
find /usr/{lib,libexec} -name \*.la -delete

# >> The current system size is now about 3 GB, however the /tools directory is no longer needed. It uses about 1 GB of disk space. Delete it now:
rm -rf /tools

# >> If you have decided to make a backup, leave the chroot environment:
# [curve] interactive/example command skipped:
#   exit

# >> Before making a backup, unmount the virtual file systems:
