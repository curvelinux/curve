#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Host driver for building the bootable BIOS/UEFI Curve Linux Live GUI ISO
# (curve-linux-livegui-x86_64.iso) inside a rootless Podman container on
# localhost/curve/base:phase6.
set -eu

SCRIPT_DIR=$(CDPATH= cd "$(dirname "$0")" && pwd)
CURVE_WORKSPACE=${CURVE_WORKSPACE:-$(CDPATH= cd "$SCRIPT_DIR/../../../.." && pwd)}
P7_ISO_DIR=$(CDPATH= cd "$SCRIPT_DIR/../../phase7/iso" && pwd)

BASE_PKGS=${BASE_PKGS:-$CURVE_WORKSPACE/curve-bin/packages/x86_64}
KESTREL_PKGS=${KESTREL_PKGS:-$CURVE_WORKSPACE/work/p9-kestrel/pkg}
EXTRA_PKGS=${EXTRA_PKGS:-$CURVE_WORKSPACE/work/p9-extra/pkg}
GUI_PKGS=${GUI_PKGS:-$CURVE_WORKSPACE/work/p9-gui/pkg}
YSERVER_PKGS=${YSERVER_PKGS:-$CURVE_WORKSPACE/work/p9-yserver/pkg}
LIVEGUI_PKGS=${LIVEGUI_PKGS:-$CURVE_WORKSPACE/work/p9-livegui/pkg}
REPO_KEY_DIR=${REPO_KEY_DIR:-$CURVE_WORKSPACE/work/p7-final/repo}
OUT_DIR=${OUT_DIR:-$CURVE_WORKSPACE/work/p9-livegui}
IMG=${IMG:-localhost/curve/base:phase6}
SOURCE_DATE_EPOCH=${SOURCE_DATE_EPOCH:-1794828888}
CONTAINER_NAME=${CONTAINER_NAME:-curve-sw-guiiso-mkiso}

[ -d "$BASE_PKGS" ] || { echo "build-livegui-iso: missing BASE_PKGS=$BASE_PKGS" >&2; exit 1; }
mkdir -p "$OUT_DIR"

set -- -v "$BASE_PKGS:/pkgs-base:ro"
for pair in \
	"$EXTRA_PKGS:/pkgs-extra" \
	"$KESTREL_PKGS:/pkgs-kestrel" \
	"$GUI_PKGS:/pkgs-gui" \
	"$YSERVER_PKGS:/pkgs-yserver" \
	"$LIVEGUI_PKGS:/pkgs-livegui" \
	"$REPO_KEY_DIR:/repo-key"
do
	src=${pair%%:*}
	dst=${pair#*:}
	if [ -n "$src" ] && [ -d "$src" ]; then
		set -- "$@" -v "$src:$dst:ro"
	fi
done

exec nice -n 19 podman run --rm \
	--name "$CONTAINER_NAME" \
	--cpus=2 --memory=4g --memory-swap=4g \
	-e "SOURCE_DATE_EPOCH=$SOURCE_DATE_EPOCH" \
	-e "JOBS=2" -e "MAKEFLAGS=-j2" \
	-e "REPO_KEY_PASS=${REPO_KEY_PASS:-}" \
	-e "REQUIRE_YSERVER=${REQUIRE_YSERVER:-1}" \
	"$@" \
	-v "$SCRIPT_DIR:/livegui-scripts:ro" \
	-v "$P7_ISO_DIR:/p7-scripts:ro" \
	-v "$OUT_DIR:/out:rw" \
	"$IMG" /bin/sh /livegui-scripts/make-livegui-inner.sh
