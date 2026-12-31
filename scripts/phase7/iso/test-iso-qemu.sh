#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Host driver for running BIOS and UEFI QEMU/KVM boot verification of
# curve-linux-x86_64.iso inside localhost/curve/vm-test:latest (ADR 0035).
set -eu

SCRIPT_DIR=$(CDPATH= cd "$(dirname "$0")" && pwd)
CURVE_WORKSPACE=${CURVE_WORKSPACE:-$(CDPATH= cd "$SCRIPT_DIR/../../../.." && pwd)}
ISO_DIR=${ISO_DIR:-$CURVE_WORKSPACE/work/p7-iso}
ISO_NAME=${ISO_NAME:-curve-linux-x86_64.iso}
LOG_DIR=${LOG_DIR:-$ISO_DIR/logs}
MODES=${MODES:-bios,uefi}
VM_IMG=${VM_IMG:-localhost/curve/vm-test:latest}
CONTAINER_NAME=${CONTAINER_NAME:-curve-sw-iso-qemu}

[ -f "$ISO_DIR/$ISO_NAME" ] || { echo "test-iso-qemu: missing $ISO_DIR/$ISO_NAME" >&2; exit 1; }
mkdir -p "$LOG_DIR"

KVM_ARGS=
if [ -r /dev/kvm ] && [ -w /dev/kvm ]; then
	KVM_ARGS="--device /dev/kvm"
fi

# shellcheck disable=SC2086
exec nice -n 19 podman run --rm \
	--name "$CONTAINER_NAME" \
	--cpus=4 --memory=6g --memory-swap=6g \
	$KVM_ARGS \
	-v "$ISO_DIR:/iso:ro" \
	-v "$LOG_DIR:/logs:rw" \
	-v "$SCRIPT_DIR:/iso-scripts:ro" \
	"$VM_IMG" python3 /iso-scripts/test-iso-qemu.py \
		--iso "/iso/$ISO_NAME" \
		--log-dir /logs \
		--modes "$MODES"
