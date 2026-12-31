# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter07/chroot.html
# title: 7.4. Entering the Chroot Environment

# >> Now that all the packages which are required to build the rest of the needed tools are on the system, it is time to enter the chroot environment and f
# [curve] interactive/example command skipped:
#   chroot "$LFS" /usr/bin/env -i   \
#       HOME=/root                  \
#       TERM="$TERM"                \
#       PS1='(lfs chroot) \u:\w\$ ' \
#       PATH=/usr/bin:/usr/sbin     \
#       MAKEFLAGS="-j$(nproc)"      \
#       TESTSUITEFLAGS="-j$(nproc)" \
#       /bin/bash --login
