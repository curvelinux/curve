/* SPDX-License-Identifier: 0BSD */
/*
 * Tripwire for shadowed GNU toolchain and build-system binaries in
 * phase5-shadow.  Installed at /usr/bin/<TOOL_NAME> after moving the original
 * binary to /opt/gnu-orig/<TOOL_NAME>.  Appends one tab-separated record
 * "<TOOL_NAME>\t<cwd>\t<argv...>" to $TRIP_LOG and execs ORIG_PATH with argv
 * unchanged.
 */
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#ifndef TOOL_NAME
#define TOOL_NAME "gnu-tool"
#endif
#ifndef ORIG_PATH
#define ORIG_PATH "/opt/gnu-orig/gnu-tool"
#endif

int main(int argc, char **argv)
{
	const char *log = getenv("TRIP_LOG");
	char cwd[4096];
	char line[8192];
	size_t n;
	int i, fd;

	if (log == NULL || *log == '\0')
		log = "/out/gnu-tripwire.log";
	if (getcwd(cwd, sizeof cwd) == NULL)
		strcpy(cwd, "?");
	n = (size_t)snprintf(line, sizeof line, "%s\t%s\t", TOOL_NAME, cwd);
	for (i = 1; i < argc && n < sizeof line - 2; i++) {
		const char *a = argv[i];

		if (i > 1 && n < sizeof line - 2)
			line[n++] = ' ';
		for (; *a && n < sizeof line - 3; a++)
			line[n++] = *a == '\n' ? ' ' : *a;
	}
	line[n++] = '\n';
	fd = open(log, O_WRONLY | O_APPEND | O_CREAT | O_CLOEXEC, 0644);
	if (fd >= 0) {
		if (write(fd, line, n) < 0)
			;
		close(fd);
	}
	execv(ORIG_PATH, argv);
	perror("phase5-tripwire: " ORIG_PATH);
	return 127;
}
