#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Build the LFS 12.4 (SysV) baseline image localhost/curve/base:phase0 with
# rootless Podman.  Nothing on the host outside this repository, Podman
# volumes/images, and $CURVE_LOG_DIR is touched.
#
#   scripts/phase0.sh STAGE...
#
# Stages, in order (each may be re-run on its own):
#   host     build localhost/curve/lfs-host, write audit/host-version-check.txt
#   fetch    download sources into volume curve-sources and verify md5sums
#   ch5-6    cross toolchain + temporary tools into volume curve-lfs (user lfs),
#            then LFS 7.2 ownership change; import as localhost/curve/lfs:ch6
#   ch7      chapter 7 in a container from curve/lfs:ch6 -> curve/lfs:ch7
#   ch8      chapter 8 from curve/lfs:ch7 (or $FROM)   -> curve/base:phase0
#            on failure the container is saved as curve/lfs:ch8-wip;
#            resume with FROM=localhost/curve/lfs:ch8-wip scripts/phase0.sh ch8
#   all      every stage above
#
# Environment: RUN_TESTS (default 0), CURVE_LOG_DIR (default ./build-logs),
#              FROM (ch7/ch8 base image), CURVE_GNU_MIRROR (GNU mirror used
#              instead of the ftpmirror.gnu.org redirector; default
#              https://mirrors.kernel.org/gnu).  Resource limits (CURVE_CPUS,
#              CURVE_MEM, JOBS, CURVE_NICE) come from scripts/config.sh.
set -eu

repo=$(cd "$(dirname "$0")/.." && pwd)
lfsdir=$repo/scripts/lfs
# shellcheck source=config.sh source-path=SCRIPTDIR
. "$repo/scripts/config.sh"
logs=${CURVE_LOG_DIR:-$repo/build-logs}
tests=${RUN_TESTS:-0}
host_img=localhost/curve/lfs-host
mkdir -p "$logs"

log() { printf '%s [phase0] %s\n' "$(date -u +%FT%TZ)" "$*" >&2; }

# watchdog LOG CONTAINER: while CONTAINER runs, warn once whenever LOG has
# not grown for CURVE_WATCHDOG_MIN minutes (default 20).  Warnings go to
# stderr and to LOG.watchdog so a stalled build (for example a command
# waiting for terminal input) is reported instead of waited on silently.
watchdog() {
	wlog=$1 wname=$2
	limit=$(( ${CURVE_WATCHDOG_MIN:-20} * 60 ))
	warned=0
	while :; do
		sleep 60
		state=$(podman inspect -f '{{.State.Running}}' "$wname" 2>/dev/null) || continue
		[ "$state" = true ] || continue
		[ -e "$wlog" ] || continue
		age=$(( $(date +%s) - $(stat -c %Y "$wlog") ))
		if [ "$age" -ge "$limit" ]; then
			if [ "$warned" = 0 ]; then
				msg="WATCHDOG: $wlog unchanged for $((age / 60)) min while $wname is running; $(grep '^=== start' "$wlog" | tail -n 1)"
				log "$msg"
				echo "$(date -u +%FT%TZ) $msg" >>"$wlog.watchdog"
				warned=1
			fi
		else
			warned=0
		fi
	done
}

# with_watchdog STAGE CONTAINER CMD...: run CMD with a watchdog on the log.
with_watchdog() {
	wstage=$1 wcontainer=$2; shift 2
	watchdog "$logs/$wstage.log" "$wcontainer" &
	wd=$!
	# Do not touch errexit here: callers run this under "set +e" and
	# must see the exit status.
	wrc=0
	"$@" || wrc=$?
	kill "$wd" 2>/dev/null || true
	wait "$wd" 2>/dev/null || true
	return "$wrc"
}

# Run "$@", appending all output to $logs/$stage.log.
logged() {
	lstage=$1; shift
	log "stage $lstage: log in $logs/$lstage.log"
	"$@" >>"$logs/$lstage.log" 2>&1
}

prepare_book() {
	if [ ! -d "$lfsdir/book" ]; then
		echo "scripts/lfs/book missing; regenerate with extract-book.py" >&2
		exit 1
	fi
}

stage_host() {
	logged host curve_podman build -t "$host_img" -f "$repo/containers/Containerfile.host" "$repo/containers"
	curve_podman run --rm -v "$lfsdir:/curve:ro" "$host_img" \
		bash /curve/version-check.sh >"$repo/audit/host-version-check.txt" 2>&1
	if grep -q '^ERROR' "$repo/audit/host-version-check.txt"; then
		log "host requirements failed; see audit/host-version-check.txt"
		exit 1
	fi
}

stage_fetch() {
	podman volume exists curve-sources || podman volume create curve-sources >/dev/null
	# shellcheck disable=SC2016 # expanded by the container shell
	logged fetch curve_podman run --rm -v curve-sources:/sources -v "$lfsdir:/curve:ro" \
		-e CURVE_GNU_MIRROR="${CURVE_GNU_MIRROR:-https://mirrors.kernel.org/gnu}" \
		-e CURVE_LFS_MIRROR="${CURVE_LFS_MIRROR:-https://ftp.osuosl.org/pub/lfs/lfs-packages/12.4}" \
		"$host_img" sh -c '
			set -eu
			cd /sources
			# The redirector can pick mirrors with broken TLS; use a fixed
			# mirror instead.  TLS verification stays on, and md5sums below
			# still verify every file.
			sed "s|^https://ftpmirror.gnu.org|$CURVE_GNU_MIRROR|" \
				/curve/wget-list-sysv >/tmp/wget-list
			wget --no-verbose --continue --input-file=/tmp/wget-list || true
			cp /curve/md5sums .
			# Upstream URLs that have moved or rotted (for example ncurses
			# snapshots): fetch the same file from the LFS package mirror.
			while read -r sum file; do
				if [ -e "$file" ] && echo "$sum  $file" | md5sum -c --quiet - >/dev/null 2>&1; then
					continue
				fi
				echo "fallback: $file from $CURVE_LFS_MIRROR"
				rm -f "$file"
				wget --no-verbose "$CURVE_LFS_MIRROR/$file"
			done <md5sums
			md5sum -c md5sums
			chmod a+wt /sources'
}

stage_ch5_6() {
	prepare_book
	podman volume exists curve-lfs || podman volume create curve-lfs >/dev/null
	# shellcheck disable=SC2016 # expanded by the container's bash
	with_watchdog ch5-6 curve-ch5-6 \
		logged ch5-6 curve_podman run --rm --name curve-ch5-6 \
		-v curve-lfs:/mnt/lfs -v curve-sources:/mnt/lfs/sources \
		-v "$lfsdir:/curve:ro" -e JOBS="$JOBS" -e CURVE_NICE="$CURVE_NICE" -e RUN_TESTS="$tests" \
		"$host_img" bash -euc '
			LFS=/mnt/lfs
			# LFS 4.2: limited directory layout.
			mkdir -pv $LFS/{etc,var} $LFS/usr/{bin,lib,sbin} $LFS/lib64 $LFS/tools
			for i in bin lib sbin; do ln -sfnv usr/$i $LFS/$i; done
			# LFS 4.3: ownership for the lfs user.
			chown -v lfs $LFS/{usr{,/*},var,etc,tools} $LFS/lib64
			chmod -v a+wt $LFS/sources
			# LFS 4.4 environment, as a clean env instead of ~/.bashrc.
			su lfs -s /bin/sh -c "exec env -i HOME=/home/lfs TERM=dumb \
				LFS=$LFS LC_ALL=POSIX LFS_TGT=$(uname -m)-lfs-linux-gnu \
				PATH=$LFS/tools/bin:/usr/bin \
				CONFIG_SITE=$LFS/usr/share/config.site \
				MAKEFLAGS=-j$JOBS RUN_TESTS=$RUN_TESTS CURVE_NICE=$CURVE_NICE \
				CURVE_SOURCES=$LFS/sources CURVE_STATE=$LFS/var/lib/curve-build \
				sh -c \"umask 022; exec sh /curve/run-chapter.sh chapter05 chapter06\""
			# LFS 7.2: hand the tree to root (we are root in the host container).
			LFS=$LFS bash -e /curve/book/chapter07/01-changingowner.sh
			chown -R root:root $LFS/var/lib/curve-build'
	log "importing curve-lfs volume as localhost/curve/lfs:ch6"
	curve_podman run --rm -v curve-lfs:/mnt/lfs:ro "$host_img" \
		tar --numeric-owner -C /mnt/lfs --exclude=./sources -cf - . |
		podman import \
			--change 'ENV PATH=/usr/bin:/usr/sbin' \
			--change 'CMD ["/bin/bash", "--login"]' \
			- localhost/curve/lfs:ch6 >/dev/null
}

# run_in_image STAGE FROM-IMAGE TARGET-TAG WIP-TAG CHAPTER
run_in_image() {
	stage=$1 from=$2 target=$3 wip=$4 chapter=$5
	name=curve-$stage
	# Only the container this stage itself names and starts.
	podman rm -f "$name" >/dev/null 2>&1 || true
	set +e
	with_watchdog "$stage" "$name" \
		logged "$stage" curve_podman run --name "$name" --network=none --no-hosts \
		-v curve-sources:/sources -v "$lfsdir:/curve:ro" "$from" \
		/usr/bin/env -i HOME=/root TERM=dumb PATH=/usr/bin:/usr/sbin \
		MAKEFLAGS="-j$JOBS" TESTSUITEFLAGS="-j$JOBS" RUN_TESTS="$tests" \
		CURVE_NICE="$CURVE_NICE" \
		/bin/sh /curve/run-chapter.sh "$chapter"
	rc=$?
	set -e
	if [ "$rc" -ne 0 ]; then
		podman commit -q "$name" "$wip" >/dev/null
		podman rm "$name" >/dev/null
		log "stage $stage failed (rc=$rc); state saved as $wip"
		exit "$rc"
	fi
	podman commit -q \
		--change 'ENV PATH=/usr/bin:/usr/sbin' \
		--change 'CMD ["/bin/bash", "--login"]' \
		"$name" "$target" >/dev/null
	podman rm "$name" >/dev/null
	log "stage $stage complete: $target"
}

stage_ch7() {
	prepare_book
	run_in_image ch7 "${FROM:-localhost/curve/lfs:ch6}" \
		localhost/curve/lfs:ch7 localhost/curve/lfs:ch7-wip chapter07
}

stage_ch8() {
	prepare_book
	run_in_image ch8 "${FROM:-localhost/curve/lfs:ch7}" \
		localhost/curve/base:phase0 localhost/curve/lfs:ch8-wip chapter08
}

[ $# -gt 0 ] || { sed -n '4,22p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }
for stage in "$@"; do
	case $stage in
	host) stage_host ;;
	fetch) stage_fetch ;;
	ch5-6) stage_ch5_6 ;;
	ch7) stage_ch7 ;;
	ch8) stage_ch8 ;;
	all) stage_host; stage_fetch; stage_ch5_6; stage_ch7; stage_ch8 ;;
	*) echo "unknown stage: $stage" >&2; exit 2 ;;
	esac
done
