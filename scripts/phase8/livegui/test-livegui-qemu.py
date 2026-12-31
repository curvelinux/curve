#!/usr/bin/env python3
# SPDX-License-Identifier: 0BSD
"""End-to-end QEMU/KVM BIOS and UEFI graphical Live GUI ISO verifier.

Runs inside localhost/curve/vm-test:latest (ADR 0035, ADR 0046). Boots
curve-linux-livegui-x86_64.iso with virtio-gpu-pci, virtio-keyboard-pci,
virtio-tablet-pci, virtio-net-pci (DHCP), serial ttyS0, and a QMP socket.
Verifies kernel/KestrelFS, DHCPv4 lease (10.0.2.15), seatd + curvewm + foot
Wayland session, on-ISO signed repo, QMP screendump non-blank graphical
rendering (desktop background, top status bar, and foot window), and clean
poweroff.
"""

import argparse
import json
import os
import select
import shutil
import socket
import struct
import subprocess
import sys
import tempfile
import threading
import time


def log(msg: str) -> None:
    print(f"[{time.strftime('%H:%M:%S')}] {msg}", flush=True)


def fail(msg: str) -> None:
    print(f"FAIL: {msg}", file=sys.stderr, flush=True)
    sys.exit(1)


def _ip_checksum(data: bytes) -> int:
    if len(data) % 2:
        data += b"\x00"
    s = sum(struct.unpack(f"!{len(data)//2}H", data))
    while s >> 16:
        s = (s & 0xFFFF) + (s >> 16)
    return (~s) & 0xFFFF


class MiniDhcpServer(threading.Thread):
    """Minimal DHCPv4 responder over QEMU -netdev stream UNIX socket.

    Provides an automatic 10.0.2.15/24 lease to dhcpcd inside vm-test:latest
    when QEMU is built without libslirp (-nic user).
    """

    def __init__(self, sock_path: str) -> None:
        super().__init__(daemon=True)
        self.sock_path = sock_path
        self.stop_evt = threading.Event()
        self.srv_mac = b"\x52\x54\x00\x12\x34\x02"
        self.srv_ip = b"\x0a\x00\x02\x02"   # 10.0.2.2
        self.cli_ip = b"\x0a\x00\x02\x0f"   # 10.0.2.15

    def _build_dhcp_reply(self, req: bytes, msg_type: int) -> bytes:
        xid = req[4:8]
        chaddr = req[28:44]
        bootp = bytearray(236)
        bootp[0] = 2  # BOOTREPLY
        bootp[1] = 1  # Ethernet
        bootp[2] = 6  # MAC len
        bootp[4:8] = xid
        bootp[16:20] = self.cli_ip  # yiaddr
        bootp[20:24] = self.srv_ip  # siaddr
        bootp[28:44] = chaddr

        opts = bytearray(b"\x63\x82\x53\x63")  # DHCP magic cookie
        opts += bytes([53, 1, msg_type])       # DHCP Message Type (2=OFFER, 5=ACK)
        opts += bytes([54, 4]) + self.srv_ip   # Server Identifier
        opts += bytes([51, 4]) + struct.pack("!I", 86400)  # Lease time
        opts += bytes([1, 4, 255, 255, 255, 0])  # Subnet mask
        opts += bytes([3, 4]) + self.srv_ip    # Router
        opts += bytes([6, 4, 10, 0, 2, 3])     # DNS
        opts += b"\xff"
        payload = bytes(bootp) + bytes(opts)

        # UDP header (67 -> 68)
        udp_len = 8 + len(payload)
        udp_hdr = struct.pack("!HHHH", 67, 68, udp_len, 0)

        # IPv4 header (10.0.2.2 -> 255.255.255.255)
        ip_len = 20 + udp_len
        ip_hdr_no_ck = struct.pack(
            "!BBHHHBBH4s4s",
            0x45, 0, ip_len, 1, 0, 64, 17, 0, self.srv_ip, b"\xff\xff\xff\xff"
        )
        ck = _ip_checksum(ip_hdr_no_ck)
        ip_hdr = struct.pack(
            "!BBHHHBBH4s4s",
            0x45, 0, ip_len, 1, 0, 64, 17, ck, self.srv_ip, b"\xff\xff\xff\xff"
        )

        # Ethernet frame (broadcast dst so dhcpcd accepts before IP assigned)
        eth = b"\xff\xff\xff\xff\xff\xff" + self.srv_mac + b"\x08\x00"
        return eth + ip_hdr + udp_hdr + payload

    def _handle_frame(self, frame: bytes) -> bytes | None:
        if len(frame) < 42 or frame[12:14] != b"\x08\x00":
            return None
        ihl = (frame[14] & 0x0F) * 4
        if frame[23] != 17 or len(frame) < 14 + ihl + 8 + 240:
            return None
        udp_off = 14 + ihl
        sport, dport = struct.unpack("!HH", frame[udp_off : udp_off + 4])
        if dport != 67:
            return None
        bootp = frame[udp_off + 8 :]
        if bootp[0] != 1 or bootp[236:240] != b"\x63\x82\x53\x63":
            return None
        # Parse option 53 (DHCP message type)
        i = 240
        req_type = 0
        while i < len(bootp):
            opt = bootp[i]
            if opt == 255:
                break
            if opt == 0:
                i += 1
                continue
            if i + 1 >= len(bootp):
                break
            olen = bootp[i + 1]
            if opt == 53 and olen == 1 and i + 2 < len(bootp):
                req_type = bootp[i + 2]
            i += 2 + olen
        if req_type == 1:  # DISCOVER -> OFFER
            return self._build_dhcp_reply(bootp, 2)
        if req_type == 3:  # REQUEST -> ACK
            return self._build_dhcp_reply(bootp, 5)
        return None

    def run(self) -> None:
        s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        deadline = time.monotonic() + 20.0
        while not self.stop_evt.is_set():
            try:
                s.connect(self.sock_path)
                break
            except OSError:
                if time.monotonic() > deadline:
                    s.close()
                    return
                time.sleep(0.05)
        s.settimeout(0.5)
        buf = bytearray()
        try:
            while not self.stop_evt.is_set():
                try:
                    chunk = s.recv(4096)
                except socket.timeout:
                    continue
                except OSError:
                    break
                if not chunk:
                    break
                buf.extend(chunk)
                while len(buf) >= 4:
                    flen = struct.unpack("!I", buf[:4])[0]
                    if flen > 65536 or len(buf) < 4 + flen:
                        break
                    frame = bytes(buf[4 : 4 + flen])
                    del buf[: 4 + flen]
                    reply = self._handle_frame(frame)
                    if reply:
                        s.sendall(struct.pack("!I", len(reply)) + reply)
        finally:
            s.close()


class SerialSession:
    def __init__(self, sock_path: str, log_path: str, proc: subprocess.Popen) -> None:
        self.sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        deadline = time.monotonic() + 25.0
        while True:
            if proc.poll() is not None:
                stderr = proc.stderr.read().decode("utf-8", errors="replace") if proc.stderr else ""
                fail(f"QEMU exited early (rc={proc.returncode}): {stderr}")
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

    def expect(self, needle: str, timeout: float = 150.0) -> str:
        nb = needle.encode("utf-8")
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            idx = self.buf.find(nb, self.cursor)
            if idx != -1:
                out = self.buf[self.cursor : idx + len(nb)].decode("utf-8", errors="replace")
                self.cursor = idx + len(nb)
                return out
            self.pump(0.1)
        tail = self.buf[max(0, len(self.buf) - 2500) :].decode("utf-8", errors="replace")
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


def qmp_screendump(qmp_path: str, ppm_out: str) -> None:
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(15.0)
    s.connect(qmp_path)
    fp = s.makefile("rwb", buffering=0)

    def recv_json() -> dict:
        line = fp.readline()
        if not line:
            fail("QMP closed unexpectedly")
        return json.loads(line.decode("utf-8"))

    def send_json(obj: dict) -> None:
        fp.write((json.dumps(obj) + "\n").encode("utf-8"))

    greeting = recv_json()
    if "QMP" not in greeting:
        fail(f"Unexpected QMP greeting: {greeting}")
    send_json({"execute": "qmp_capabilities"})
    resp = recv_json()
    while "event" in resp:
        resp = recv_json()
    if "return" not in resp:
        fail(f"qmp_capabilities failed: {resp}")

    send_json({"execute": "screendump", "arguments": {"filename": ppm_out}})
    resp = recv_json()
    while "event" in resp:
        resp = recv_json()
    if "return" not in resp:
        fail(f"QMP screendump failed: {resp}")
    fp.close()
    s.close()


def inspect_ppm(ppm_path: str) -> dict:
    with open(ppm_path, "rb") as f:
        magic = f.readline().strip()
        if magic != b"P6":
            fail(f"Expected P6 PPM, got {magic!r}")
        dims = b""
        while True:
            line = f.readline().strip()
            if not line or line.startswith(b"#"):
                continue
            dims = line
            break
        w_s, h_s = dims.split()
        w, h = int(w_s), int(h_s)
        maxval = int(f.readline().strip())
        if maxval != 255:
            fail(f"Unexpected PPM maxval: {maxval}")
        raw = f.read(w * h * 3)
        if len(raw) != w * h * 3:
            fail(f"Truncated PPM data: expected {w*h*3}, got {len(raw)}")

    bar_colors = set()
    body_colors = set()
    non_black = 0
    for y in range(0, min(28, h)):
        row_off = y * w * 3
        for x in range(0, w, 4):
            r, g, b = raw[row_off + x * 3 : row_off + x * 3 + 3]
            bar_colors.add((r >> 3, g >> 3, b >> 3))
            if r > 8 or g > 8 or b > 8:
                non_black += 1
    for y in range(30, h, 4):
        row_off = y * w * 3
        for x in range(0, w, 4):
            r, g, b = raw[row_off + x * 3 : row_off + x * 3 + 3]
            body_colors.add((r >> 3, g >> 3, b >> 3))
            if r > 8 or g > 8 or b > 8:
                non_black += 1

    return {
        "width": w,
        "height": h,
        "bar_distinct_colors": len(bar_colors),
        "body_distinct_colors": len(body_colors),
        "sampled_non_black": non_black,
    }


def qemu_has_user_netdev(qemu: str) -> bool:
    res = subprocess.run([qemu, "-netdev", "help"], capture_output=True, text=True)
    return "user" in (res.stdout + res.stderr).splitlines()


def boot_and_verify(
    iso_path: str, mode: str, log_dir: str, ovmf_code: str, ovmf_vars: str, skip_yserver: bool = False
) -> None:
    log(f"=== Starting QEMU Live GUI ISO boot test (mode={mode}) ===")
    tmpdir = tempfile.mkdtemp(prefix=f"curve-livegui-{mode}-")
    serial_sock = os.path.join(tmpdir, "serial.sock")
    qmp_sock = os.path.join(tmpdir, "qmp.sock")
    net_sock = os.path.join(tmpdir, "net.sock")
    log_path = os.path.join(log_dir, f"qemu-livegui-{mode}.log")
    ppm_path = os.path.join(log_dir, f"livegui-screen-{mode}.ppm")

    qemu = shutil.which("qemu-system-x86_64") or "/opt/curve/vm-test/bin/qemu-system-x86_64"
    use_kvm = os.path.exists("/dev/kvm") and os.access("/dev/kvm", os.R_OK | os.W_OK)
    use_user_net = qemu_has_user_netdev(qemu)

    cmd = [
        qemu,
        "-m", "2048",
        "-smp", "2",
        "-display", "none",
        "-vga", "none",
        "-no-reboot",
        "-device", "virtio-gpu-pci",
        "-device", "virtio-keyboard-pci",
        "-device", "virtio-tablet-pci",
        "-chardev", f"socket,id=ser0,path={serial_sock},server=on,wait=off",
        "-serial", "chardev:ser0",
        "-qmp", f"unix:{qmp_sock},server=on,wait=off",
        "-cdrom", iso_path,
        "-boot", "d",
    ]
    if use_user_net:
        cmd += ["-nic", "user,model=virtio-net-pci"]
        log("using QEMU user-mode (slirp) networking")
    else:
        cmd += [
            "-netdev", f"stream,id=net0,server=on,addr.type=unix,addr.path={net_sock}",
            "-device", "virtio-net-pci,netdev=net0",
        ]
        log("using QEMU stream UNIX socket + built-in DHCPv4 responder")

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
    dhcp_srv = None
    if not use_user_net:
        dhcp_srv = MiniDhcpServer(net_sock)
        dhcp_srv.start()

    sess = None
    try:
        sess = SerialSession(serial_sock, log_path, proc)
        log(f"[{mode}] waiting for Linux kernel + initramfs + runit serial login prompt...")
        sess.expect("login:", timeout=150.0)
        sess.send("root\n")
        sess.expect("Password:", timeout=20.0)
        sess.send("curvelive\n")
        sess.expect("# ", timeout=20.0)
        log(f"[{mode}] serial root login succeeded")

        out = sess.run_cmd("uname -r && grep -w kestrel /proc/filesystems", "KFS")
        if "7.3.11-curve" not in out or "kestrel" not in out or "__RC=0_KFS__" not in out:
            fail(f"[{mode}] kernel/KestrelFS check failed: {out!r}")
        log(f"[{mode}] Linux 7.3.11-curve + built-in kestrel filesystem verified")

        # Wait up to 20s for dhcpcd IPv4 lease (10.0.2.15)
        out = sess.run_cmd(
            "i=0; while [ $i -lt 40 ]; do ip -4 addr | grep -q '10\\.0\\.2\\.15' && break; i=$((i+1)); sleep 0.5; done; ip -4 addr | grep '10\\.0\\.2\\.15'",
            "DHCP",
            timeout=30.0,
        )
        if "__RC=0_DHCP__" not in out:
            dbg = sess.run_cmd("sv status /var/service/dhcpcd; ip link; ip addr", "DHDBG", timeout=15.0)
            fail(f"[{mode}] dhcpcd IPv4 lease check failed: {out!r}\nDebug:\n{dbg}")
        log(f"[{mode}] dhcpcd acquired 10.0.2.15 on eth0")

        # Wait up to 25s for seatd + curvewm + foot + wayland-0
        out = sess.run_cmd(
            "i=0; while [ $i -lt 50 ]; do "
            "[ -S /run/seatd.sock ] && [ -S /run/user/0/wayland-0 ] && pidof curvewm >/dev/null && pidof foot >/dev/null && break; "
            "i=$((i+1)); sleep 0.5; done; "
            "ls -la /run/seatd.sock /run/user/0/wayland-0 && pidof seatd curvewm foot",
            "GUI",
            timeout=35.0,
        )
        if "__RC=0_GUI__" not in out:
            dbg = sess.run_cmd("cat /var/log/livegui.log 2>/dev/null || true; sv status /var/service/*; ps -ef", "DBG", timeout=15.0)
            fail(f"[{mode}] Live GUI Wayland stack check failed: {out!r}\nDebug:\n{dbg}")
        log(f"[{mode}] seatd + curvewm + foot running on /run/user/0/wayland-0")

        # Give foot 3 seconds to finish painting its welcome banner before screendump
        time.sleep(3.0)
        qmp_screendump(qmp_sock, ppm_path)
        stats = inspect_ppm(ppm_path)
        log(f"[{mode}] QMP screendump stats: {stats}")
        if stats["sampled_non_black"] < 100 or stats["bar_distinct_colors"] < 2 or stats["body_distinct_colors"] < 2:
            fail(f"[{mode}] framebuffer appears blank or unrendered: {stats}")
        log(f"[{mode}] framebuffer verified non-blank (desktop + top status bar + foot rendered)")

        bins = "curvewm curvewm-x11 startcurve starty foot fuzzel grim slurp wlr-randr st dmenu sudo mg fastfetch appimage-run lsblk cfdisk curve-boot sv-enable useradd mkfs.kestrel fsck.kestrel curvestrap"
        if not skip_yserver:
            bins += " yserver"
        out = sess.run_cmd(f"command -v {bins}", "BINS")
        if "__RC=0_BINS__" not in out:
            fail(f"[{mode}] required GUI/KestrelFS/yserver/installer binaries missing: {out!r}")
        log(f"[{mode}] all GUI, KestrelFS, installer, and desktop utility binaries verified on PATH")

        # Verify Wayland utilities (wlr-randr & grim) against live curvewm
        out = sess.run_cmd(
            "XDG_RUNTIME_DIR=/run/user/0 WAYLAND_DISPLAY=wayland-0 wlr-randr && "
            "XDG_RUNTIME_DIR=/run/user/0 WAYLAND_DISPLAY=wayland-0 grim /tmp/grim-test.png && "
            "test -s /tmp/grim-test.png",
            "WLTOOLS",
        )
        if "__RC=0_WLTOOLS__" not in out:
            fail(f"[{mode}] wlr-randr / grim Wayland client test failed: {out!r}")
        log(f"[{mode}] wlr-randr and grim screenshot verified live against curvewm")

        # Verify yserver headless + curvewm-x11 X11 client connection
        if not skip_yserver:
            out = sess.run_cmd(
                "( YSERVER_ALLOW_SOFTWARE_VULKAN=1 yserver :9 --headless -nolisten tcp >/tmp/ysrv.log 2>&1 & "
                "YP=$!; i=0; while [ $i -lt 50 ]; do [ -S /tmp/.X11-unix/X9 ] && break; i=$((i+1)); sleep 0.1; done; "
                "[ -S /tmp/.X11-unix/X9 ] || exit 1; "
                "DISPLAY=:9 curvewm-x11 >/tmp/cwm-x11.log 2>&1 & WP=$!; sleep 1; "
                "kill -0 $YP && kill -0 $WP; RC=$?; "
                "kill $WP $YP 2>/dev/null || :; wait $WP $YP 2>/dev/null || :; exit $RC )",
                "YSERVER",
                timeout=30.0,
            )
            if "__RC=0_YSERVER__" not in out:
                dbg = sess.run_cmd("cat /tmp/ysrv.log /tmp/cwm-x11.log 2>/dev/null || true", "YDBG", timeout=15.0)
                fail(f"[{mode}] yserver + curvewm-x11 X11 smoke test failed: {out!r}\nDebug:\n{dbg}")
            log(f"[{mode}] yserver --headless (:9) + curvewm-x11 live X11 connection verified")

        out = sess.run_cmd(
            "test -f /media/iso/repo/x86_64/core-iso.db && repoc-key --verify --repo core-iso /media/iso/repo/x86_64/core-iso.db && repoc -Sy && repoc -Si curvewm >/dev/null",
            "REPO",
        )
        if "__RC=0_REPO__" not in out:
            fail(f"[{mode}] on-ISO signed [core-iso] repo check failed: {out!r}")
        log(f"[{mode}] on-ISO signed [core-iso] repository verified")

        out = sess.run_cmd("test -d /sys/firmware/efi && echo EFI_YES || echo EFI_NO", "FW")
        expected_fw = "EFI_YES" if mode == "uefi" else "EFI_NO"
        if expected_fw not in out:
            fail(f"[{mode}] expected {expected_fw}, got: {out!r}")
        log(f"[{mode}] firmware mode verified ({expected_fw})")

        log(f"[{mode}] running poweroff...")
        sess.send("poweroff\n")
        deadline = time.monotonic() + 35.0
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
        log(f"[{mode}] PASS: clean Live GUI boot, DHCP, Wayland desktop, screendump, and poweroff (rc=0)")
    finally:
        if dhcp_srv is not None:
            dhcp_srv.stop_evt.set()
        if sess is not None:
            sess.close()
        if proc.poll() is None:
            proc.kill()
            proc.wait(timeout=5)
        shutil.rmtree(tmpdir, ignore_errors=True)


def main() -> int:
    ap = argparse.ArgumentParser(description="Verify Curve Linux Live GUI ISO under QEMU/KVM")
    ap.add_argument("--iso", required=True, help="Path to curve-linux-livegui-x86_64.iso")
    ap.add_argument("--log-dir", required=True, help="Directory for serial logs and screendumps")
    ap.add_argument("--modes", default="bios,uefi", help="Comma-separated modes: bios,uefi")
    ap.add_argument("--ovmf-code", default="/opt/curve/vm-test/share/qemu/edk2-x86_64-code.fd")
    ap.add_argument("--ovmf-vars", default="/opt/curve/vm-test/share/qemu/edk2-i386-vars.fd")
    ap.add_argument("--skip-yserver-check", action="store_true", help="Skip yserver binary check during dry-run")
    args = ap.parse_args()

    os.makedirs(args.log_dir, exist_ok=True)
    for mode in [m.strip() for m in args.modes.split(",") if m.strip()]:
        if mode not in ("bios", "uefi"):
            fail(f"unknown mode: {mode}")
        boot_and_verify(args.iso, mode, args.log_dir, args.ovmf_code, args.ovmf_vars, args.skip_yserver_check)
    log("=== ALL REQUESTED LIVE GUI QEMU BOOT TESTS PASSED ===")
    return 0


if __name__ == "__main__":
    sys.exit(main())
