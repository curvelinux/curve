#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Build the credere programs in a throw-away container of the Phase 2 image
# and leave the result in a directory of the host.  No built program runs on
# the host.
#
#   run-credere.sh CREDERE REV DLDIR OUTDIR [IMAGE]
#
# CREDERE is a git checkout of credere (its working tree is not read: the
# source is made with git archive) and REV the commit to build (a commit id,
# tag or branch).  DLDIR holds byacc-20260126.tgz.  OUTDIR receives the tree
# installed under OUTDIR/opt/curve and build.log.  IMAGE defaults to
# localhost/curve/base:phase2-shadow.  The container is named
# curve-credere-build and removed when it ends.  Resource limits come
# from scripts/config.sh.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
# shellcheck source=../config.sh source-path=SCRIPTDIR
. "$repo/scripts/config.sh"

[ $# -ge 4 ] || { echo "usage: run-credere.sh CREDERE REV DLDIR OUTDIR [IMAGE]" >&2; exit 2; }
credere=$1
rev=$(git -C "$credere" rev-parse --verify "$2^{commit}")
dl=$(cd "$3" && pwd)
mkdir -p "$4"
out=$(cd "$4" && pwd)
image=${5:-localhost/curve/base:phase2-shadow}

src=$(mktemp -d)
trap 'rm -rf "$src"' EXIT INT TERM
git -C "$credere" archive --prefix=credere/ --format=tar.gz -o "$src/credere.tar.gz" "$rev"
cp "$dl/byacc-20260126.tgz" "$src/"

# tee would hide the exit status of podman, so it is kept in a file.
rc="$src/rc"
{
	st=0
	curve_podman run --rm --name curve-credere-build --network=none \
		-v "$src:/src:ro,Z" -v "$here:/phase3:ro,Z" -v "$out:/stage:rw,Z" \
		-e "JOBS=$JOBS" -e "CREDERE_REV=$rev" "$image" \
		nice -n "$CURVE_NICE" sh /phase3/build-credere.sh || st=$?
	echo "$st" >"$rc"
} 2>&1 | tee "$out/build.log"
exit "$(cat "$rc")"
