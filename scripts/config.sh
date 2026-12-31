#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Shared build resource limits, sourced by every Curve build script.
# Builds never use all host CPU or RAM.
#
#   CURVE_CPUS  CPUs a build container may use        (default 8)
#   CURVE_MEM   memory (and memory+swap) per container (default 12g)
#   JOBS        parallel make jobs                     (default $CURVE_CPUS)
#   CURVE_NICE  niceness of build jobs in containers   (default 19)

CURVE_CPUS=${CURVE_CPUS:-8}
CURVE_MEM=${CURVE_MEM:-12g}
JOBS=${JOBS:-$CURVE_CPUS}
CURVE_NICE=${CURVE_NICE:-19}

# curve_podman run|build ARGS...: podman with the limits applied.
# "podman build" has no --cpus, so the same limit is expressed as a CFS
# quota of CURVE_CPUS x 100ms per 100ms period.
curve_podman() {
	sub=$1; shift
	case $sub in
	build) cpu="--cpu-period=100000 --cpu-quota=$((CURVE_CPUS * 100000))" ;;
	*) cpu="--cpus=$CURVE_CPUS" ;;
	esac
	# shellcheck disable=SC2086 # $cpu is deliberately word-split
	podman "$sub" $cpu --memory="$CURVE_MEM" --memory-swap="$CURVE_MEM" "$@"
}
