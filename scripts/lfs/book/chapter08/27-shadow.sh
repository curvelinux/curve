# SPDX-License-Identifier: MIT
# Generated from the LFS 12.4 book (Appendix F: MIT License, Copyright Gerard Beekmans).
# page: chapter08/shadow.html
# title: 8.28. Shadow-4.18.0
# pkg: shadow-4.18.0.tar.xz

# >> Disable the installation of the groups program and its man pages, as Coreutils provides a better version. Also, prevent the installation of manual pag
sed -i 's/groups$(EXEEXT) //' src/Makefile.in
find man -name Makefile.in -exec sed -i 's/groups\.1 / /'   {} \;
find man -name Makefile.in -exec sed -i 's/getspnam\.3 / /' {} \;
find man -name Makefile.in -exec sed -i 's/passwd\.5 / /'   {} \;

# >> Including /bin and/or /sbin in the PATH variable may cause some BLFS packages fail to build, so don't do that in the .bashrc file or anywhere else.
sed -e 's:#ENCRYPT_METHOD DES:ENCRYPT_METHOD YESCRYPT:' \
    -e 's:/var/spool/mail:/var/mail:'                   \
    -e '/PATH=/{s@/sbin:@@;s@/bin:@@}'                  \
    -i etc/login.defs

# >> Prepare Shadow for compilation:
touch /usr/bin/passwd
./configure --sysconfdir=/etc   \
            --disable-static    \
            --with-{b,yes}crypt \
            --without-libbsd    \
            --with-group-name-max-length=32

# >> Compile the package:
make

# >> Install the package:
make exec_prefix=/usr install
make -C man install-man

# >> To enable shadowed passwords, run the following command:
pwconv

# >> To enable shadowed group passwords, run:
grpconv

# >> Second, to change the default parameters, the file /etc/default/useradd must be created and tailored to suit your particular needs. Create it with:
mkdir -p /etc/default
useradd -D --gid 999

# >> This parameter causes useradd to create a mailbox file for each new user. useradd will assign the group ownership of this file to the mail group with 
sed -i '/MAIL/s/yes/no/' /etc/default/useradd

# >> Choose a password for user root and set it by running:
# [curve] interactive/example command skipped:
#   passwd root
