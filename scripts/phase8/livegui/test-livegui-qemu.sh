#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Host driver for BIOS and UEFI QEMU/KVM graphical verification of
# curve-linux-livegui-x86_64.iso inside localhost/curve/vm-test:latest.
set -eu

SCRIPT_DIR=$(CDPATH= cd "$(dirname "$0")" && pwd)
CURVE_WORKSPACE=${CURVE_WORKSPACE:-$(CDPATH= cd "$SCRIPT_DIR/../../../.." && pwd)}
ISO_DIR=${ISO_DIR:-$CURVE_WORKSPACE/work/p9-livegui}
ISO_NAME=${ISO_NAME:-curve-linux-livegui-x86_64.iso}
LOG_DIR=${LOG_DIR:-$ISO_DIR/logs}
MODES=${MODES:-bios,uefi}
VM_IMG=${VM_IMG:-localhost/curve/vm-test:latest}
CONTAINER_NAME=${CONTAINER_NAME:-curve-sw-guiiso-qemu}

[ -f "$ISO_DIR/$ISO_NAME" ] || { echo "test-livegui-qemu: missing $ISO_DIR/$ISO_NAME" >&2; exit 1; }
mkdir -p "$LOG_DIR"

KVM_ARGS=
if [ -r /dev/kvm ] && [ -w /dev/kvm ]; then
	KVM_ARGS="--device /dev/kvm"
fi

# shellcheck disable=SC2086
exec nice -n 19 podman run --rm \
	--name "$CONTAINER_NAME" \
	--cpus=2 --memory=4g --memory-swap=4g \
	$KVM_ARGS \
	-v "$ISO_DIR:/iso:ro" \
	-v "$LOG_DIR:/logs:rw" \
	-v "$SCRIPT_DIR:/livegui-scripts:ro" \
	"$VM_IMG" python3 /livegui-scripts/test-livegui-qemu.py \
		--iso "/iso/$ISO_NAME" \
		--log-dir /logs \
		--modes "$MODES"
