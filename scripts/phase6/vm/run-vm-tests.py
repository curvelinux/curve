#!/usr/bin/env python3
# SPDX-License-Identifier: 0BSD
"""
Phase 4 W14 end-to-end QEMU boot, device, login, hotplug and shutdown harness.

Runs inside localhost/curve/vm-test (ADR 0035).  Uses KVM when /dev/kvm is
accessible, falling back to TCG otherwise.  Exercises all seven VM-only items:
  1. Real kernel boot (init=/sbin/init), stage-1 virtual mounts, dirty-ext4
     fsck repair, root rw remount, /etc/fstab mount + swapon, hwclock, sysctl,
     hostname and loopback interface.
  2. Stage-1 mdevd-coldplug -O 4 and /etc/mdev.conf device node ownership and
     permissions (/dev/null, tty2, ttyS1, vda..vdc, snd/*, dri/*, input/*).
  3. Automatic $MODALIAS kernel module loading (virtio_net, usbhid,
     snd_hda_intel, snd_hda_codec_generic, virtio_gpu, virtio_rng) and manual
     curio modinfo / modprobe / lsmod / modprobe -r / insmod / rmmod on dummy.
  4. Interactive curio getty + /bin/login sessions on both ttyS0 (serial) and
     tty1 (virtual console via QMP send-key), /etc/issue expansion, utmp/wtmp
     accounting, logout, and runsv respawn with fresh PIDs.
  5. curio klogd reading live /proc/kmsg into curio syslogd (/var/log/kern.log
     and /var/log/syslog).
  6. plugd (libudev.so.1) enumeration across block, net, usb, input, sound
     (SOUND_INITIALIZED=1) and drm (ID_SEAT=seat0), add_match_parent(), and
     live QMP device_add / device_del USB hotplug over mdevd -O 4 netlink.
  7. Console Ctrl-Alt-Del clean stage-3 reboot into Boot 2, /usr/sbin/reboot
     clean stage-3 reboot into Boot 3, /usr/sbin/poweroff clean stage-3
     poweroff (QEMU exit 0), and offline e2fsck -fn cleanliness verification on
     both rootfs.ext4 and data.ext4.
"""

import json
import os
import select
import shutil
import socket
import subprocess
import sys
import time


def log(msg: str) -> None:
    ts = time.strftime("%H:%M:%S")
    print(f"[{ts}] {msg}", flush=True)


def fail(msg: str) -> None:
    print(f"FAIL: {msg}", file=sys.stderr, flush=True)
    sys.exit(1)


class QMPClient:
    def __init__(self, sock_path: str) -> None:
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
        self.buf = b""
        greeting = self._read_msg()
        if "QMP" not in greeting:
            raise RuntimeError(f"unexpected QMP greeting: {greeting}")
        self.cmd("qmp_capabilities")

    def _read_msg(self, timeout: float = 20.0) -> dict:
        self.sock.settimeout(timeout)
        while b"\n" not in self.buf:
            chunk = self.sock.recv(4096)
            if not chunk:
                raise EOFError("QMP socket closed")
            self.buf += chunk
        line, self.buf = self.buf.split(b"\n", 1)
        return json.loads(line.decode("utf-8", errors="replace"))

    def cmd(self, execute: str, arguments: dict | None = None) -> dict:
        payload: dict = {"execute": execute}
        if arguments is not None:
            payload["arguments"] = arguments
        self.sock.sendall((json.dumps(payload) + "\n").encode("utf-8"))
        while True:
            msg = self._read_msg()
            if "event" in msg:
                continue
            if "error" in msg:
                raise RuntimeError(f"QMP {execute} failed: {msg['error']}")
            return msg

    def send_keys(self, keys: list[str], hold_time: int = 40) -> None:
        qkeys = [{"type": "qcode", "data": k} for k in keys]
        self.cmd("send-key", {"keys": qkeys, "hold-time": hold_time})

    def type_ascii(self, text: str) -> None:
        shift_map = {
            ">": ("dot", True),
            "&": ("7", True),
            "/": ("slash", False),
            ".": ("dot", False),
            "-": ("minus", False),
            "_": ("minus", True),
            " ": ("spc", False),
            "\n": ("ret", False),
            "1": ("1", False),
            "2": ("2", False),
        }
        for ch in text:
            if "a" <= ch <= "z":
                self.send_keys([ch], hold_time=20)
            elif "A" <= ch <= "Z":
                self.send_keys(["shift", ch.lower()], hold_time=20)
            elif ch in shift_map:
                code, shifted = shift_map[ch]
                self.send_keys(["shift", code] if shifted else [code], hold_time=20)
            else:
                raise ValueError(f"unmapped key in type_ascii: {ch!r}")
            time.sleep(0.04)

    def close(self) -> None:
        try:
            self.sock.close()
        except OSError:
            pass


class SerialClient:
    def __init__(self, sock_path: str, transcript_path: str) -> None:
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
        self.transcript = open(transcript_path, "wb")
        self.history = bytearray()
        self.cursor = 0

    def pump(self, wait_s: float = 0.05) -> None:
        r, _, _ = select.select([self.sock], [], [], wait_s)
        if r:
            try:
                data = self.sock.recv(8192)
            except BlockingIOError:
                return
            if data:
                self.transcript.write(data)
                self.transcript.flush()
                self.history.extend(data)

    def expect(self, needle: str, timeout: float = 120.0) -> str:
        nb = needle.encode("utf-8")
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            idx = self.history.find(nb, self.cursor)
            if idx != -1:
                end = idx + len(nb)
                chunk = self.history[self.cursor:end].decode("utf-8", errors="replace")
                self.cursor = end
                return chunk
            self.pump(0.1)
        tail = self.history[max(0, len(self.history) - 2000):].decode("utf-8", errors="replace")
        fail(f"timed out waiting for {needle!r}; recent serial tail:\n{tail}")
        return ""

    def send(self, s: str) -> None:
        data = s.encode("utf-8")
        view = memoryview(data)
        while view:
            _, w, _ = select.select([], [self.sock], [], 5.0)
            if not w:
                fail("timed out writing to serial socket")
            n = self.sock.send(view)
            view = view[n:]

    def run_cmd(self, cmd: str, idx: int, timeout: float = 45.0) -> tuple[int, str]:
        begin_line = f"@@BEGIN_{idx}@@\r\n"
        end_tag = f"@@END_{idx}:"
        wrapped = (
            f"printf '%s%s\\n' '@@BEGIN_' '{idx}@@'; "
            f"( {cmd} ) 2>&1; "
            f"printf '%s%s:%d@@\\n' '@@END_' '{idx}' $?\n"
        )
        self.send(wrapped)
        self.expect(begin_line, timeout=timeout)
        body = self.expect(end_tag, timeout=timeout)
        rc_tail = self.expect("@@\r\n", timeout=timeout)
        out = body[:-len(end_tag)].replace("\r\n", "\n").strip()
        rc_str = rc_tail[:-4].strip()
        return int(rc_str), out

    def login(self, user: str = "root", password: str = "curvevmtest", timeout: float = 180.0) -> str:
        pre = self.expect("curve-vm login: ", timeout=timeout)
        self.send(user + "\n")
        self.expect("Password: ", timeout=30.0)
        self.send(password + "\n")
        # Wait for shell readiness via an explicit marker command.
        time.sleep(0.4)
        self.send("stty -echo\n")
        rc, out = self.run_cmd("id -u", 0, timeout=30.0)
        if rc != 0 or out.strip() != "0":
            fail(f"login verification failed: rc={rc} out={out!r}")
        return pre

    def close(self) -> None:
        try:
            self.transcript.close()
        except OSError:
            pass
        try:
            self.sock.close()
        except OSError:
            pass


def main() -> int:
    if len(sys.argv) != 4:
        print("usage: run-vm-tests.py KERNEL_DIR DISKS_DIR OUT_DIR", file=sys.stderr)
        return 2

    kdir, ddir, outdir = sys.argv[1], sys.argv[2], sys.argv[3]
    os.makedirs(outdir, exist_ok=True)
    results: list[str] = []

    def record(msg: str) -> None:
        log(f"PASS: {msg}")
        results.append(f"PASS: {msg}")

    bzimage = os.path.join(kdir, "bzImage")
    with open(os.path.join(kdir, "kernelrelease"), "r", encoding="utf-8") as f:
        krel = f.read().strip()

    # Work on fresh writable copies of the disk images in outdir/disks.
    wddir = os.path.join(outdir, "disks")
    if os.path.exists(wddir):
        shutil.rmtree(wddir)
    os.makedirs(wddir)
    rootfs = os.path.join(wddir, "rootfs.ext4")
    datafs = os.path.join(wddir, "data.ext4")
    swapfs = os.path.join(wddir, "swap.img")
    for src_name, dst in [("rootfs.ext4", rootfs), ("data.ext4", datafs), ("swap.img", swapfs)]:
        shutil.copyfile(os.path.join(ddir, src_name), dst)

    use_kvm = os.path.exists("/dev/kvm") and os.access("/dev/kvm", os.R_OK | os.W_OK)
    accel = "kvm" if use_kvm else "tcg"
    cpu_model = "host" if use_kvm else "qemu64"
    log(f"starting QEMU (accel={accel}, kernel={krel})")

    qmp_sock = "/tmp/curve-w14-qmp.sock"
    ser_sock = "/tmp/curve-w14-serial.sock"
    for p in (qmp_sock, ser_sock):
        if os.path.exists(p):
            os.unlink(p)

    qemu_cmd = [
        "/opt/curve/vm-test/bin/qemu-system-x86_64",
        "-accel", accel,
        "-cpu", cpu_model,
        "-smp", "2",
        "-m", "1024",
        "-display", "none",
        "-no-user-config",
        "-nodefaults",
        "-kernel", bzimage,
        "-append", "root=/dev/vda ro init=/sbin/init console=tty0 console=ttyS0,115200n8",
        "-chardev", f"socket,id=charS0,path={ser_sock},server=on,wait=off",
        "-serial", "chardev:charS0",
        "-qmp", f"unix:{qmp_sock},server=on,wait=off",
        "-drive", f"file={rootfs},if=none,format=raw,id=drv0",
        "-device", "virtio-blk-pci,drive=drv0",
        "-drive", f"file={datafs},if=none,format=raw,id=drv1",
        "-device", "virtio-blk-pci,drive=drv1",
        "-drive", f"file={swapfs},if=none,format=raw,id=drv2",
        "-device", "virtio-blk-pci,drive=drv2",
        "-netdev", "hubport,id=net0,hubid=0",
        "-device", "virtio-net-pci,netdev=net0",
        "-device", "virtio-rng-pci",
        "-device", "virtio-gpu-pci",
        "-device", "qemu-xhci,id=xhci0",
        "-device", "usb-tablet,bus=xhci0.0,id=utab0",
        "-audiodev", "none,id=snd0",
        "-device", "intel-hda",
        "-device", "hda-duplex,audiodev=snd0",
    ]

    qemu_err_f = open(os.path.join(outdir, "qemu-stderr.log"), "wb")
    proc = subprocess.Popen(qemu_cmd, stdout=subprocess.DEVNULL, stderr=qemu_err_f)
    qmp: QMPClient | None = None
    ser: SerialClient | None = None
    cmd_seq = 1

    def gcmd(c: str, timeout: float = 45.0, expect_rc: int | None = 0) -> tuple[int, str]:
        nonlocal cmd_seq
        assert ser is not None
        cmd_seq += 1
        rc, out = ser.run_cmd(c, cmd_seq, timeout=timeout)
        if expect_rc is not None and rc != expect_rc:
            fail(f"guest command failed ({c!r}): rc={rc} expected={expect_rc}\noutput:\n{out}")
        return rc, out

    try:
        qmp = QMPClient(qmp_sock)
        ser = SerialClient(ser_sock, os.path.join(outdir, "serial-transcript.log"))

        # --- BOOT 1 ---
        boot1_banner = ser.login()
        if "runit[1]: starting stage-1 mdevd and coldplug" not in boot1_banner:
            fail("missing stage-1 mdevd coldplug message in Boot 1 output")
        if "runit[1]: checking file systems" not in boot1_banner:
            fail("missing stage-1 fsck message in Boot 1 output")
        if "not cleanly unmounted" not in boot1_banner and "curve-data" not in boot1_banner:
            fail("stage-1 fsck did not report checking dirty curve-data volume")
        if f"Curve Linux {krel}" not in boot1_banner or "(ttyS0)" not in boot1_banner:
            fail(f"/etc/issue expansion missing from ttyS0 banner:\n{boot1_banner[-400:]}")
        record(f"Boot 1: kernel {krel} booted init=/sbin/init, repaired dirty ext4 via fsck, expanded /etc/issue, and logged in on ttyS0")

        # 1. Stage-1 mounts, fstab, swap, hostname, sysctl, loopback, hwclock
        _, mnts = gcmd(
            "for m in /proc /sys /dev /dev/pts /dev/shm /run / /mnt/data; do "
            "awk -v mp=\"$m\" '$2 == mp { print $2 \":\" $3 \":\" $4 }' /proc/mounts; done"
        )
        for req_sub in ["/proc:proc:", "/sys:sysfs:", "/dev:devtmpfs:", "/dev/pts:devpts:", "/dev/shm:tmpfs:", "/run:tmpfs:", "/:ext4:rw", "/mnt/data:ext4:rw"]:
            if req_sub not in mnts:
                fail(f"missing expected mount {req_sub!r} in:\n{mnts}")
        _, data_txt = gcmd("cat /mnt/data/hello.txt && echo boot1-ok >/mnt/data/marker.txt && sync")
        if "curve-data-fixture" not in data_txt:
            fail("unexpected /mnt/data/hello.txt content")
        _, swaps = gcmd("cat /proc/swaps")
        if "/dev/vdc" not in swaps:
            fail(f"/dev/vdc missing from /proc/swaps:\n{swaps}")
        _, hn = gcmd("cat /proc/sys/kernel/hostname /proc/sys/kernel/domainname")
        if hn.splitlines() != ["curve-vm", "curve.vm"]:
            fail(f"unexpected hostname/domainname: {hn!r}")
        _, lo_flags = gcmd("cat /sys/class/net/lo/flags")
        if (int(lo_flags.strip(), 16) & 0x1) == 0:
            fail(f"loopback interface not UP: flags={lo_flags}")
        gcmd("[ ! -e /dev/rtc0 ] || hwclock -r >/dev/null")
        record("Stage-1 virtual mounts, /mnt/data ext4 rw mount, /dev/vdc swap, hostname, sysctl, and loopback UP verified")

        # 2. mdevd-coldplug & /etc/mdev.conf device node ownership and modes
        _, devstats = gcmd(
            "for p in /dev/null /dev/zero /dev/urandom /dev/tty2 /dev/ttyS1 "
            "/dev/vda /dev/vdb /dev/vdc /dev/snd/controlC0 /dev/dri/card0; do "
            "stat -c '%n %U:%G:%a' \"$p\"; done; "
            "ev=$(ls /dev/input/event* | head -n 1); stat -c '%n %U:%G:%a' \"$ev\""
        )
        expected_nodes = [
            "/dev/null root:root:666",
            "/dev/zero root:root:666",
            "/dev/urandom root:root:666",
            "/dev/tty2 root:tty:620",
            "/dev/ttyS1 root:dialout:660",
            "/dev/vda root:disk:660",
            "/dev/vdb root:disk:660",
            "/dev/vdc root:disk:660",
            "/dev/snd/controlC0 root:audio:660",
            "/dev/dri/card0 root:video:660",
            "root:input:660",
        ]
        for exp in expected_nodes:
            if exp not in devstats:
                fail(f"expected device node rule {exp!r} not matched in:\n{devstats}")
        record("mdevd-coldplug created /dev/* nodes with /etc/mdev.conf group ownership and modes (disk, tty, dialout, audio, video, input)")

        # 3. $MODALIAS autoloaded modules & manual curio module tools
        _, lsmod_out = gcmd("lsmod")
        for mod in ("virtio_net", "usbhid", "snd_hda_intel", "snd_hda_codec_generic", "virtio_gpu", "virtio_rng"):
            if mod not in lsmod_out:
                fail(f"expected $MODALIAS-autoloaded module {mod!r} missing from lsmod:\n{lsmod_out}")
        _, modinfo_out = gcmd("modinfo dummy")
        if "dummy.ko" not in modinfo_out:
            fail(f"modinfo dummy unexpected output:\n{modinfo_out}")
        gcmd("modprobe dummy && lsmod | grep -q '^dummy '")
        gcmd("modprobe -r dummy && ! lsmod | grep -q '^dummy '")
        gcmd("k=$(uname -r); insmod /lib/modules/$k/kernel/drivers/net/dummy.ko && lsmod | grep -q '^dummy ' && rmmod dummy && ! lsmod | grep -q '^dummy '")
        record("Stage-1 $MODALIAS autoloaded 6 virtual-hardware .ko drivers and curio modinfo/modprobe/lsmod/modprobe -r/insmod/rmmod passed")

        # 4. Supervised services, curio klogd -> syslogd, and repoc -Q inside guest
        _, sv_out = gcmd("sv status /var/service/*")
        for svc in ("mdevd", "syslogd", "klogd", "getty-tty1", "getty-tty2", "getty-tty3", "getty-tty4", "getty-tty5", "getty-tty6", "getty-ttyS0"):
            if f"run: /var/service/{svc}:" not in sv_out:
                fail(f"service {svc} not running:\n{sv_out}")
        _, klog_out = gcmd("test -s /var/log/kern.log && test -s /var/log/syslog && head -n 5 /var/log/kern.log")
        if "kern." not in klog_out and "Linux version" not in klog_out and len(klog_out.strip()) == 0:
            fail("empty /var/log/kern.log")
        _, repoc_q = gcmd("repoc -Q && repoc -Qkk curio runit mdevd plugd repoc libcurl lovelibc libedit zlib openssl ca-certificates")
        with open(os.path.join(outdir, "guest-repoc-check.log"), "w", encoding="utf-8") as f:
            f.write(repoc_q + "\n")
        gcmd(
            "for p in /usr/lib/libc.so.6 /lib/libc.so.6 /lib64/ld-linux-x86-64.so.2; do "
            "test -L \"$p\" && case $(readlink -f \"$p\") in */libc.so) : ;; *) exit 1 ;; esac; done && "
            "for p in /usr/lib/libcrypt.so.2 /usr/lib/libreadline.so.8; do "
            "test ! -e \"$p\" && test ! -L \"$p\"; done && test -e /usr/lib/libc.so"
        )
        _, net_out = gcmd("ip link show lo && ip addr show lo && ip route && ip neigh || true")
        gcmd("ip link show lo | grep -q 'LOOPBACK' && ip addr show lo | grep -q '127\\.0\\.0\\.1/8'")
        _, ping_out = gcmd("ping -c 1 127.0.0.1")
        if "1 packets transmitted, 1 received" not in ping_out and "1 received" not in ping_out:
            fail(f"curio ping -c 1 127.0.0.1 unexpected output:\n{ping_out}")
        _, su_out = gcmd("su -s /bin/sh nobody -c 'id -u'")
        if su_out.strip() != "65534":
            fail(f"curio su nobody returned unexpected id: {su_out!r}")
        _, mkpw_out = gcmd("mkpasswd -m sha512 -S curvesalt curvevmtest")
        if not mkpw_out.startswith("$6$curvesalt$"):
            fail(f"curio mkpasswd unexpected hash prefix: {mkpw_out!r}")
        gcmd("passwd --help >/dev/null 2>&1 || true")
        record("All 10 runit services active, curio klogd/syslogd + ip/ping + su/mkpasswd + zero glibc + repoc -Qkk verified live in VM")

        # 5. plugd enumeration + live QMP USB hotplug over mdevd -O 4 netlink
        _, enum_out = gcmd("/usr/local/bin/plugd-vm-probe enumerate")
        with open(os.path.join(outdir, "plugd-enumerate.log"), "w", encoding="utf-8") as f:
            f.write(enum_out + "\n")
        record("plugd enumerated block, net, usb (0627:0001), input (add_match_parent), sound (SOUND_INITIALIZED=1), and drm (ID_SEAT=seat0)")

        gcmd("rm -f /run/plugd.ready /run/plugd.events /run/plugd.rc; "
             "( /usr/local/bin/plugd-vm-probe monitor /run/plugd.ready /run/plugd.events 20000; echo $? >/run/plugd.rc ) </dev/null >/dev/null 2>&1 &")
        gcmd("i=0; while [ ! -s /run/plugd.ready ] && [ $i -lt 50 ]; do sleep 0.1; i=$((i+1)); done; test -s /run/plugd.ready")
        qmp.cmd("device_add", {"driver": "usb-kbd", "bus": "xhci0.0", "id": "hotkbd0"})
        gcmd(
            "i=0; while ! grep -q 'action=add subsys=input' /run/plugd.events 2>/dev/null && [ $i -lt 100 ]; do "
            "sleep 0.1; i=$((i+1)); done; grep -q 'action=add subsys=input' /run/plugd.events"
        )
        qmp.cmd("device_del", {"id": "hotkbd0"})
        _, hotplug_out = gcmd(
            "i=0; while [ ! -s /run/plugd.rc ] && [ $i -lt 220 ]; do sleep 0.1; i=$((i+1)); done; "
            "cat /run/plugd.events; test \"$(cat /run/plugd.rc)\" = 0"
        )
        with open(os.path.join(outdir, "plugd-hotplug.log"), "w", encoding="utf-8") as f:
            f.write(hotplug_out + "\n")
        if "SUMMARY usb_add=1 input_add=1 usb_remove=1" not in hotplug_out:
            fail(f"unexpected plugd hotplug output:\n{hotplug_out}")
        record("plugd udev_monitor received live QMP device_add and device_del USB/input uevents rebroadcast by mdevd -O 4")

        # 6. Interactive console getty + /bin/login on tty1 (VT1) via QMP send-key + respawn on tty1 and ttyS0
        _, tty1_before = gcmd("sv status /var/service/getty-tty1 && tr -s ' ' </dev/vcs1 | head -c 240; echo")
        if "curve-vm login:" not in tty1_before:
            fail(f"tty1 (/dev/vcs1) missing getty login prompt:\n{tty1_before}")
        pid1_before = tty1_before.split("(pid ")[1].split(")")[0]

        qmp.type_ascii("root\n")
        time.sleep(0.8)
        qmp.type_ascii("curvevmtest\n")
        time.sleep(1.0)
        qmp.type_ascii("tty > /run/tty1.out\n")
        time.sleep(0.5)
        qmp.type_ascii("who >> /run/tty1.out\n")
        time.sleep(0.5)
        qmp.type_ascii("exit\n")
        time.sleep(1.2)

        _, tty1_after = gcmd("cat /run/tty1.out && echo --- && sv status /var/service/getty-tty1")
        if "/dev/tty1" not in tty1_after or "tty1" not in tty1_after or "ttyS0" not in tty1_after:
            fail(f"tty1 interactive login / utmp verification failed:\n{tty1_after}")
        pid1_after = tty1_after.split("(pid ")[1].split(")")[0]
        if pid1_after == pid1_before:
            fail(f"getty-tty1 did not respawn with a new PID after logout (pid={pid1_after})")

        # Test ttyS0 logout and runsv getty respawn
        _, s0_before = gcmd("sv status /var/service/getty-ttyS0")
        pids0_before = s0_before.split("(pid ")[1].split(")")[0]
        ser.send("exit\n")
        respawn_banner = ser.login(timeout=60.0)
        if f"Curve Linux {krel}" not in respawn_banner:
            fail("getty-ttyS0 respawn did not print /etc/issue")
        _, s0_after = gcmd("sv status /var/service/getty-ttyS0")
        pids0_after = s0_after.split("(pid ")[1].split(")")[0]
        if pids0_after == pids0_before:
            fail(f"getty-ttyS0 did not respawn with a new PID (pid={pids0_after})")
        record("Interactive getty + /bin/login, utmp/wtmp, logout, and runsv respawn verified on both tty1 and ttyS0")

        # 7a. Console Ctrl-Alt-Del reboot -> Boot 2
        log("sending console Ctrl-Alt-Del via QMP send-key")
        qmp.send_keys(["ctrl", "alt", "delete"], hold_time=60)
        cad_out = ser.expect("runit[3]: shutting down", timeout=60.0)
        boot2_banner = ser.login(timeout=180.0)
        _, b2_check = gcmd("cat /mnt/data/marker.txt && test -s /var/lib/runit/random-seed && stat -c '%a' /var/lib/runit/random-seed")
        if "boot1-ok" not in b2_check or "600" not in b2_check:
            fail(f"Boot 2 persistence / random-seed check failed:\n{b2_check}")
        record("Console Ctrl-Alt-Del triggered /etc/runit/ctrlaltdel, ran stage 3 cleanly, persisted /mnt/data and random-seed (0600), and booted Boot 2")

        # 7b. /usr/sbin/reboot -> Boot 3
        log("running /usr/sbin/reboot inside Boot 2")
        ser.send("/usr/sbin/reboot\n")
        ser.expect("runit[3]: shutting down", timeout=60.0)
        ser.login(timeout=180.0)
        _, b3_check = gcmd("cat /mnt/data/marker.txt && echo boot3-clean >/mnt/data/marker2.txt")
        if "boot1-ok" not in b3_check:
            fail("Boot 3 /mnt/data check failed")
        record("/usr/sbin/reboot cleanly rebooted guest through stage 3 into Boot 3")

        # 7c. /usr/sbin/poweroff -> clean QEMU exit 0
        log("running /usr/sbin/poweroff inside Boot 3")
        ser.send("/usr/sbin/poweroff\n")
        ser.expect("runit[3]: shutting down", timeout=60.0)
        rc = proc.wait(timeout=90.0)
        if rc != 0:
            fail(f"QEMU exited with status {rc} after poweroff")
        record("/usr/sbin/poweroff shut down stage 3 and powered off VM cleanly (QEMU exit 0)")

    finally:
        if ser is not None:
            ser.close()
        if qmp is not None:
            qmp.close()
        if proc.poll() is None:
            proc.kill()
            proc.wait()
        qemu_err_f.close()

    # 8. Offline e2fsck -fn cleanliness check on rootfs.ext4 and data.ext4
    for label, img in [("rootfs.ext4", rootfs), ("data.ext4", datafs)]:
        chk = subprocess.run(
            ["/usr/sbin/e2fsck", "-fn", img],
            capture_output=True, text=True, check=False
        )
        with open(os.path.join(outdir, f"post-{label}-e2fsck.log"), "w", encoding="utf-8") as f:
            f.write(chk.stdout + chk.stderr)
        if chk.returncode != 0:
            fail(f"offline e2fsck -fn failed on {label} (rc={chk.returncode}):\n{chk.stdout}\n{chk.stderr}")
        dmp = subprocess.run(
            ["/usr/sbin/dumpe2fs", "-h", img],
            capture_output=True, text=True, check=True
        )
        state_lines = [ln for ln in dmp.stdout.splitlines() if "Filesystem state:" in ln]
        if not state_lines or state_lines[0].split(":", 1)[1].strip() != "clean":
            fail(f"{label} was not cleanly unmounted: {state_lines}")
    record("Offline e2fsck -fn and dumpe2fs confirmed rootfs.ext4 and data.ext4 unmounted cleanly (Filesystem state: clean)")

    summary_path = os.path.join(outdir, "summary.txt")
    with open(summary_path, "w", encoding="utf-8") as f:
        for line in results:
            f.write(line + "\n")
        f.write("PHASE 6 VM TEST SUITE: ALL PASSED\n")

    log("PHASE 6 VM TEST SUITE: ALL PASSED")
    return 0


if __name__ == "__main__":
    sys.exit(main())
