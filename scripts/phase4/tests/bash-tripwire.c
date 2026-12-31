/* SPDX-License-Identifier: 0BSD */
/*
 * Tripwire for bash in the shadow pass of the Phase 4 verification.  It is
 * installed as /usr/bin/bash; the real bash is at /opt/gnu-orig/bash.  It
 * appends one line "bash<TAB>cwd<TAB>arguments" to the file named by the
 * environment variable TRIP_LOG (default /out/gnu-tripwire.log), then runs the
 * real bash with the same argument vector, argv[0] included, so that a
 * program that looks at $0 or at the name it started bash with sees nothing
 * different.  (A shell script as tripwire changes argv[0] to the path of the
 * real program: Python's test_specific_shell failed for that reason.)
 *
 *   cc -O2 -o /usr/bin/bash bash-tripwire.c
 */
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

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
	n = (size_t)snprintf(line, sizeof line, "bash\t%s\t", cwd);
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
		/* One write keeps parallel appends from interleaving. */
		if (write(fd, line, n) < 0)
			;
		close(fd);
	}
	execv("/opt/gnu-orig/bash", argv);
	perror("bash-tripwire: /opt/gnu-orig/bash");
	return 127;
}
