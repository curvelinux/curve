/* SPDX-License-Identifier: 0BSD */
/*
 * Print the kernel-style uevents that arrive on a netlink group.  Used by
 * run-init.sh to see what mdevd -O re-broadcasts.
 *
 *   ueventmon GROUP SECONDS
 *
 * Opens a NETLINK_KOBJECT_UEVENT socket bound to the group mask GROUP (1: the
 * kernel's events, 4: the group that mdevd -O 4 writes to), prints "ready" and
 * then, for SECONDS seconds, one line "ACTION DEVPATH" for each event.
 */
#include <linux/netlink.h>
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <time.h>
#include <unistd.h>

int main(int argc, char **argv)
{
	struct sockaddr_nl sa;
	struct pollfd p;
	char buf[8192];
	time_t end;
	int fd;

	if (argc != 3) {
		fprintf(stderr, "usage: ueventmon GROUP SECONDS\n");
		return 2;
	}
	fd = socket(AF_NETLINK, SOCK_DGRAM | SOCK_CLOEXEC, NETLINK_KOBJECT_UEVENT);
	if (fd < 0) {
		perror("socket");
		return 1;
	}
	memset(&sa, 0, sizeof sa);
	sa.nl_family = AF_NETLINK;
	sa.nl_groups = (unsigned)atoi(argv[1]);
	if (bind(fd, (struct sockaddr *)&sa, sizeof sa) < 0) {
		perror("bind");
		return 1;
	}
	puts("ready");
	fflush(stdout);
	end = time(NULL) + atoi(argv[2]);
	p.fd = fd;
	p.events = POLLIN;
	while (time(NULL) < end) {
		ssize_t n;
		const char *action, *devpath, *q;

		if (poll(&p, 1, 200) <= 0)
			continue;
		n = recv(fd, buf, sizeof buf - 1, 0);
		if (n <= 0)
			continue;
		buf[n] = 0;
		/* "ACTION@DEVPATH" header, then NUL-separated KEY=VALUE pairs. */
		action = devpath = NULL;
		for (q = buf + strlen(buf) + 1; q < buf + n; q += strlen(q) + 1) {
			if (!strncmp(q, "ACTION=", 7))
				action = q + 7;
			else if (!strncmp(q, "DEVPATH=", 8))
				devpath = q + 8;
		}
		printf("%s %s\n", action ? action : "?", devpath ? devpath : "?");
		fflush(stdout);
	}
	return 0;
}
