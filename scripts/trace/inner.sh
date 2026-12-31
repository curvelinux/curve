#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Container side of trace-container.sh.  Runs as root in a throw-away
# container: extracts the tarball (untraced), optionally installs oksh as
# /bin/sh, installs the wrappers in place, then runs the recipe.
#
# Recipe contract: the recipe is a POSIX sh file that sets "tarball" (file
# name inside /src) and "dir" (top-level directory of the tarball) and
# defines functions named in "phases" (space separated).  Each phase runs in
# /work/$dir with its own log, /out/$TRACE_NAME.$phase.log.  Recipes get
# $JOBS and $WORK.
set -eu

: "${TRACE_NAME:?}" "${JOBS:?}"
WORK=/work
export WORK JOBS
mkdir -p "$WORK"
# shellcheck source=/dev/null
. /recipe.sh
: "${tarball:?}" "${dir:?}" "${phases:?}"

tar -xf "/src/$tarball" -C "$WORK"

if [ -n "${TRACE_ALTSH:-}" ]; then
	mkdir -p /tmp/oksh
	tar -xf /shsrc/oksh-*.tar.gz -C /tmp/oksh --strip-components=1
	(cd /tmp/oksh && ./configure --enable-small >/dev/null && make -j"$JOBS" >/dev/null)
	rm -f /usr/bin/sh
	cp /tmp/oksh/oksh /usr/bin/sh
fi

dirs=
for d in /usr/x86_64-pc-linux-gnu/bin /usr/lib/gcc /usr/libexec/gcc; do
	[ -d "$d" ] && dirs="$dirs $d"
done
# shellcheck disable=SC2086 # -a is deliberately unquoted
/trace/mkwrappers.sh -S /usr/bin/bash -i ${TRACE_DISCOVER:+-a} -x "$dirs" -l "/out/$TRACE_NAME.default.log" /opt/trace
/trace/mkwrappers.sh -s /opt/trace/shell -t /trace/compilers.list \
	-l "/out/$TRACE_NAME.default.log" /opt/trace-cc
PATH=/opt/trace-cc:$PATH
export PATH

cd "$WORK/$dir"
for phase in $phases; do
	TRACE_LOG=/out/$TRACE_NAME.$phase.log
	export TRACE_LOG
	: >"$TRACE_LOG"
	echo "== phase $phase" >&2
	rc=0
	"$phase" >"/out/$TRACE_NAME.$phase.out" 2>&1 || rc=$?
	echo "== phase $phase exit $rc" >&2
	echo "$rc" >"/out/$TRACE_NAME.$phase.rc"
	[ "$rc" -eq 0 ] || exit "$rc"
done
