#!/bin/sh
# SPDX-License-Identifier: 0BSD
#
# Run the Phase 4 W14 QEMU boot, device, console login, hotplug and shutdown
# test suite inside localhost/curve/vm-test (ADR 0035).
#
#   run-w14.sh KERNEL_DIR DISKS_DIR OUT_DIR
#
# Passes /dev/kvm into the container when present and accessible on the host;
# otherwise QEMU falls back to TCG automatically.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../../.." && pwd)
# shellcheck source=../../config.sh source-path=SCRIPTDIR
. "$repo/scripts/config.sh"

[ $# -eq 3 ] || { echo "usage: run-w14.sh KERNEL_DIR DISKS_DIR OUT_DIR" >&2; exit 2; }
kdir=$(cd "$1" && pwd)
ddir=$(cd "$2" && pwd)
mkdir -p "$3"
odir=$(cd "$3" && pwd)

img=${CURVE_VMTEST_TAG:-localhost/curve/vm-test:latest}
kvm_arg=
if [ -c /dev/kvm ] && [ -r /dev/kvm ] && [ -w /dev/kvm ]; then
	kvm_arg="--device=/dev/kvm"
fi

renice -n "$CURVE_NICE" "$$" >/dev/null 2>&1 || true
# shellcheck disable=SC2086 # $kvm_arg is empty when KVM is unavailable
curve_podman run --rm --name curve-w14-vm \
	$kvm_arg \
	-v "$repo:/repo:ro" \
	-v "$kdir:/kout:ro" \
	-v "$ddir:/disks:ro" \
	-v "$odir:/out:Z" \
	"$img" \
	nice -n "$CURVE_NICE" python3 /repo/scripts/phase4/vm/run-vm-tests.py /kout /disks /out
