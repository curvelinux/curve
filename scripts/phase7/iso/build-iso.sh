#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Host driver for building the bootable BIOS/UEFI Curve Linux live installer ISO
# inside a rootless Podman container on localhost/curve/base:phase6.
set -eu

SCRIPT_DIR=$(CDPATH= cd "$(dirname "$0")" && pwd)
CURVE_WORKSPACE=${CURVE_WORKSPACE:-$(CDPATH= cd "$SCRIPT_DIR/../../../.." && pwd)}
P6_PKGS=${P6_PKGS:-$CURVE_WORKSPACE/work/p6/pkg/verified}
P7_PKGS=${P7_PKGS:-$CURVE_WORKSPACE/work/p7-final/pkg}
P8_PKGS=${P8_PKGS:-}
REPO_KEY_DIR=${REPO_KEY_DIR:-$CURVE_WORKSPACE/work/p7-final/repo}
OUT_DIR=${OUT_DIR:-$CURVE_WORKSPACE/work/p7-iso}
IMG=${IMG:-localhost/curve/base:phase6}
SOURCE_DATE_EPOCH=${SOURCE_DATE_EPOCH:-1794828888}
CONTAINER_NAME=${CONTAINER_NAME:-curve-sw-iso-mkiso}

[ -d "$P7_PKGS" ] || { echo "build-iso: missing P7_PKGS=$P7_PKGS" >&2; exit 1; }
mkdir -p "$OUT_DIR"

set --
if [ -n "$P6_PKGS" ] && [ -d "$P6_PKGS" ]; then
	set -- "$@" -v "$P6_PKGS:/pkgs-p6:ro"
fi
if [ -n "$P8_PKGS" ] && [ -d "$P8_PKGS" ]; then
	set -- "$@" -v "$P8_PKGS:/pkgs-p8:ro"
fi
if [ -n "$REPO_KEY_DIR" ] && [ -d "$REPO_KEY_DIR" ]; then
	set -- "$@" -v "$REPO_KEY_DIR:/repo-key:ro"
fi

exec nice -n 19 podman run --rm \
	--name "$CONTAINER_NAME" \
	--cpus=4 --memory=6g --memory-swap=6g \
	-e "SOURCE_DATE_EPOCH=$SOURCE_DATE_EPOCH" \
	-e "JOBS=4" -e "MAKEFLAGS=-j4" \
	-e "REPO_KEY_PASS=${REPO_KEY_PASS:-}" \
	"$@" \
	-v "$P7_PKGS:/pkgs-p7:ro" \
	-v "$SCRIPT_DIR:/iso-scripts:ro" \
	-v "$OUT_DIR:/out:rw" \
	"$IMG" /bin/sh /iso-scripts/make-iso-inner.sh
