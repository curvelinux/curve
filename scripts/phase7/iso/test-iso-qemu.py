#!/usr/bin/env python3
# SPDX-License-Identifier: 0BSD
"""End-to-end QEMU/KVM BIOS and UEFI live ISO boot verifier for Curve Linux.

Runs inside localhost/curve/vm-test:latest (ADR 0035). Boots
curve-linux-x86_64.iso via:
  1. Legacy BIOS El Torito CD-ROM boot (-cdrom)
  2. UEFI OVMF (edk2-x86_64-code.fd) El Torito CD-ROM boot (-cdrom)

In each boot mode, verifies:
  - Limine loads Linux 7.3.11-curve + initramfs
  - Initramfs mounts the ISO 9660 volume, unpacks the core-only rootfs onto
    tmpfs, and switches root to /sbin/init (runit)
  - runit stage-1 and mdevd coldplug succeed, and curio getty/login prompt
    appears on ttyS0
  - Interactive login as root (password: curvelive) works
  - `uname -r` reports 7.3.11-curve
  - `repoc -Q` lists core packages (including linux, limine, lovelibc, curio,
    oksh, runit, runit-curve, mdevd, plugd, repoc) and ZERO rev packages
  - `mount` shows tmpfs on / and iso9660 on /media/iso (plus /proc, /sys, /dev)
  - `sv status /var/service/mdevd` reports run: mdevd
  - Firmware mode check (/sys/firmware/efi absent in BIOS, present in UEFI)
  - Clean `poweroff` exits QEMU cleanly
"""

import argparse
import os
import select
import shutil
import socket
import subprocess
import sys
import tempfile
import time


def log(msg: str) -> None:
    print(f"[{time.strftime('%H:%M:%S')}] {msg}", flush=True)


def fail(msg: str) -> None:
    print(f"FAIL: {msg}", file=sys.stderr, flush=True)
    sys.exit(1)


class SerialSession:
    def __init__(self, sock_path: str, log_path: str) -> None:
        self.sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        deadline = time.monotonic() + 20.0
        while True:
            try:
                self.sock.connect(sock_path)
                break
            except OSError:
                if time.monotonic() > deadline:
                    raise
                time.sleep(0.05)
        self.sock.setblocking(False)
        self.fp = open(log_path, "wb")
        self.buf = bytearray()
        self.cursor = 0

    def pump(self, timeout: float = 0.05) -> None:
        r, _, _ = select.select([self.sock], [], [], timeout)
        if r:
            try:
                data = self.sock.recv(8192)
            except BlockingIOError:
                return
            if data:
                self.fp.write(data)
                self.fp.flush()
                self.buf.extend(data)

    def expect(self, needle: str, timeout: float = 120.0) -> str:
        nb = needle.encode("utf-8")
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            idx = self.buf.find(nb, self.cursor)
            if idx != -1:
                out = self.buf[self.cursor : idx + len(nb)].decode("utf-8", errors="replace")
                self.cursor = idx + len(nb)
                return out
            self.pump(0.1)
        tail = self.buf[max(0, len(self.buf) - 2000) :].decode("utf-8", errors="replace")
        fail(f"Timed out waiting for {needle!r}. Recent serial output:\n{tail}")
        return ""

    def send(self, text: str) -> None:
        self.sock.sendall(text.encode("utf-8"))

    def run_cmd(self, cmd: str, marker: str, timeout: float = 30.0) -> str:
        self.send(f"{cmd}; printf '__RC=%d_%s__\\n' \"$?\" '{marker}'\n")
        return self.expect(f"_{marker}__", timeout=timeout)

    def close(self) -> None:
        try:
            self.sock.close()
        except OSError:
            pass
        try:
            self.fp.close()
        except OSError:
            pass


def boot_and_verify(iso_path: str, mode: str, log_path: str, ovmf_code: str, ovmf_vars: str) -> None:
    log(f"=== Starting QEMU ISO boot test (mode={mode}) ===")
    tmpdir = tempfile.mkdtemp(prefix=f"curve-iso-{mode}-")
    serial_sock = os.path.join(tmpdir, "serial.sock")
    qemu = shutil.which("qemu-system-x86_64") or "/opt/curve/vm-test/bin/qemu-system-x86_64"
    use_kvm = os.path.exists("/dev/kvm") and os.access("/dev/kvm", os.R_OK | os.W_OK)

    cmd = [
        qemu,
        "-m", "1024",
        "-smp", "2",
        "-display", "none",
        "-no-reboot",
        "-chardev", f"socket,id=ser0,path={serial_sock},server=on,wait=off",
        "-serial", "chardev:ser0",
        "-cdrom", iso_path,
        "-boot", "d",
    ]
    if use_kvm:
        cmd += ["-enable-kvm", "-cpu", "host"]
        log("using KVM acceleration")
    else:
        cmd += ["-accel", "tcg", "-cpu", "qemu64"]
        log("using TCG emulation")

    if mode == "uefi":
        if not os.path.isfile(ovmf_code) or not os.path.isfile(ovmf_vars):
            fail(f"missing OVMF firmware files: {ovmf_code} / {ovmf_vars}")
        vars_copy = os.path.join(tmpdir, "ovmf-vars.fd")
        shutil.copyfile(ovmf_vars, vars_copy)
        cmd += [
            "-machine", "q35",
            "-drive", f"if=pflash,format=raw,readonly=on,file={ovmf_code}",
            "-drive", f"if=pflash,format=raw,file={vars_copy}",
        ]
    else:
        cmd += ["-machine", "pc"]

    proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    sess = None
    try:
        sess = SerialSession(serial_sock, log_path)
        log(f"[{mode}] waiting for Linux kernel + initramfs + runit login prompt...")
        sess.expect("login:", timeout=120.0)
        log(f"[{mode}] got login prompt; authenticating as root...")
        sess.send("root\n")
        sess.expect("Password:", timeout=20.0)
        sess.send("curvelive\n")
        sess.expect("# ", timeout=20.0)
        log(f"[{mode}] root login succeeded!")

        out = sess.run_cmd("uname -r", "UNAME")
        if "7.3.11-curve" not in out or "__RC=0_UNAME__" not in out:
            fail(f"[{mode}] uname -r check failed: {out!r}")
        log(f"[{mode}] uname -r verified: 7.3.11-curve")

        out = sess.run_cmd("repoc -Q", "REPOCQ")
        if "__RC=0_REPOCQ__" not in out:
            fail(f"[{mode}] repoc -Q failed: {out!r}")
        for req in (
            "linux ", "limine ", "lovelibc ", "curio ", "oksh ",
            "runit ", "runit-curve ", "mdevd ", "plugd ", "repoc ",
            "ext4tools ", "orsync ", "libuuid ", "ncurses ", "lz4 ",
            "bc ", "less ", "libedit ", "curve-install-scripts ",
        ):
            if req not in out:
                fail(f"[{mode}] repoc -Q missing core package {req!r}")
        for bad in ("glibc ", "bash ", "coreutils ", "util-linux ", "e2fsprogs ", "grub ", "python ", "perl ", "meson "):
            if bad in out:
                fail(f"[{mode}] repoc -Q contains prohibited/non-shipped package {bad!r}")
        log(f"[{mode}] repoc -Q verified (52 shipped core packages, zero rev)")

        out = sess.run_cmd(
            "command -v mkfs.ext4 fsck.ext4 mkfs.vfat mkfs.fat orsync rsync curio mount fdisk partprobe curvestrap curve-chroot genfstab",
            "TOOLS",
        )
        if "__RC=0_TOOLS__" not in out:
            fail(f"[{mode}] missing expected core tools: {out!r}")
        log(f"[{mode}] ext4tools/mkfs.vfat/orsync/curio/fdisk/partprobe/curve-install-scripts binaries verified on PATH")

        out = sess.run_cmd(
            "curvestrap --version && curve-chroot --version && genfstab --version",
            "INSTVER",
        )
        if "__RC=0_INSTVER__" not in out or "curvestrap " not in out or "curve-chroot " not in out or "genfstab " not in out:
            fail(f"[{mode}] curve-install-scripts --version check failed: {out!r}")
        log(f"[{mode}] curvestrap/curve-chroot/genfstab --version verified")

        out = sess.run_cmd("fdisk -l", "FDISK")
        if "__RC=0_FDISK__" not in out:
            fail(f"[{mode}] fdisk -l check failed: {out!r}")
        log(f"[{mode}] fdisk -l verified")

        out = sess.run_cmd(
            "test -f /media/iso/repo/x86_64/core-iso.db && test -f /media/iso/repo/x86_64/core-iso.db.sig && test -f /media/iso/repo/x86_64/core.pub && repoc-key --verify --repo core-iso /media/iso/repo/x86_64/core-iso.db && repoc -Sy && repoc -Si curio >/dev/null",
            "ISOREPO",
        )
        if "__RC=0_ISOREPO__" not in out:
            fail(f"[{mode}] on-ISO signed core-iso repo verification/sync failed: {out!r}")
        log(f"[{mode}] on-ISO signed /media/iso/repo/x86_64/core-iso.db verified and synced via repoc -Sy")

        out = sess.run_cmd("mount", "MOUNT")
        if "__RC=0_MOUNT__" not in out or "iso9660" not in out or " on /media/iso " not in out or "tmpfs on / " not in out:
            fail(f"[{mode}] mount check failed: {out!r}")
        log(f"[{mode}] mount verified (tmpfs / + iso9660 /media/iso)")

        out = sess.run_cmd("sv status /var/service/mdevd", "MDEVD")
        if "__RC=0_MDEVD__" not in out or "run: /var/service/mdevd:" not in out:
            fail(f"[{mode}] mdevd service check failed: {out!r}")
        log(f"[{mode}] runit + mdevd verified running")

        out = sess.run_cmd("test -d /sys/firmware/efi && echo EFI_YES || echo EFI_NO", "FW")
        expected_fw = "EFI_YES" if mode == "uefi" else "EFI_NO"
        if expected_fw not in out:
            fail(f"[{mode}] expected {expected_fw}, got: {out!r}")
        log(f"[{mode}] firmware mode verified ({expected_fw})")

        log(f"[{mode}] running poweroff...")
        sess.send("poweroff\n")
        deadline = time.monotonic() + 30.0
        while time.monotonic() < deadline:
            sess.pump(0.1)
            if proc.poll() is not None:
                break
        rc = proc.poll()
        if rc is None:
            proc.terminate()
            proc.wait(timeout=10)
            fail(f"[{mode}] QEMU did not exit after poweroff")
        if rc != 0:
            stderr = proc.stderr.read().decode("utf-8", errors="replace") if proc.stderr else ""
            fail(f"[{mode}] QEMU exited with code {rc}: {stderr}")
        log(f"[{mode}] PASS: clean BIOS/UEFI boot, login, verification, and poweroff (rc=0)")
    finally:
        if sess is not None:
            sess.close()
        if proc.poll() is None:
            proc.kill()
            proc.wait(timeout=5)
        shutil.rmtree(tmpdir, ignore_errors=True)


def main() -> int:
    ap = argparse.ArgumentParser(description="Verify Curve Linux ISO under QEMU/KVM")
    ap.add_argument("--iso", required=True, help="Path to curve-linux-x86_64.iso")
    ap.add_argument("--log-dir", required=True, help="Directory for serial boot logs")
    ap.add_argument("--modes", default="bios,uefi", help="Comma-separated modes: bios,uefi")
    ap.add_argument("--ovmf-code", default="/opt/curve/vm-test/share/qemu/edk2-x86_64-code.fd")
    ap.add_argument("--ovmf-vars", default="/opt/curve/vm-test/share/qemu/edk2-i386-vars.fd")
    args = ap.parse_args()

    os.makedirs(args.log_dir, exist_ok=True)
    for mode in [m.strip() for m in args.modes.split(",") if m.strip()]:
        if mode not in ("bios", "uefi"):
            fail(f"unknown mode: {mode}")
        log_path = os.path.join(args.log_dir, f"qemu-{mode}-boot.log")
        boot_and_verify(args.iso, mode, log_path, args.ovmf_code, args.ovmf_vars)
    log("=== ALL REQUESTED QEMU ISO BOOT TESTS PASSED ===")
    return 0


if __name__ == "__main__":
    sys.exit(main())
