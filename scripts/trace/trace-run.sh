#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Run a command with PATH-mode tracing:
#
#   trace-run.sh [-d WRAPDIR] LOG COMMAND [ARG...]
#
# Creates the wrappers in WRAPDIR (default: a new directory under $TMPDIR,
# or /tmp) if it does not exist, puts WRAPDIR first in $PATH, sets
# TRACE_LOG=LOG and CONFIG_SHELL/SHELL to /bin/sh, then runs COMMAND.
# For absolute-path calls use "mkwrappers.sh -i" in a disposable container.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
wrapdir=
while getopts d: opt; do
	case $opt in
	d) wrapdir=$OPTARG ;;
	*) echo "usage: trace-run.sh [-d WRAPDIR] LOG COMMAND [ARG...]" >&2; exit 2 ;;
	esac
done
shift $((OPTIND - 1))
[ $# -ge 2 ] || { echo "usage: trace-run.sh [-d WRAPDIR] LOG COMMAND [ARG...]" >&2; exit 2; }
log=$1
shift
case $log in /*) ;; *) log=$(pwd)/$log ;; esac
[ -n "$wrapdir" ] || wrapdir=$(mktemp -d "${TMPDIR:-/tmp}/trace-wrap.XXXXXX")
[ -x "$wrapdir/sed" ] || "$here/mkwrappers.sh" -l "$log" "$wrapdir"
wrapdir=$(cd "$wrapdir" && pwd -P)

TRACE_LOG=$log
PATH=$wrapdir:$PATH
CONFIG_SHELL=/bin/sh
SHELL=/bin/sh
export TRACE_LOG PATH CONFIG_SHELL SHELL
exec "$@"
