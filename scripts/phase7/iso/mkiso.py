#!/usr/bin/env python3
# SPDX-License-Identifier: 0BSD
"""Clean-room deterministic ISO 9660 + Rock Ridge + El Torito (BIOS & UEFI)
hybrid image generator for Curve Linux.

Implements ECMA-119 (ISO 9660), SUSP/RRIP 1.12 (Rock Ridge), El Torito 1.0
(BIOS no-emulation with Boot Info Table + UEFI EFI System Partition boot
catalog entry), and an MBR EFI System Partition table so `limine bios-install`
produces a dual BIOS/UEFI hybrid bootable ISO without any GPL tooling.
"""

import argparse
import os
import re
import stat
import struct
import sys
import time
from collections import deque

SECTOR = 2048


def both16(v: int) -> bytes:
    return struct.pack("<H", v) + struct.pack(">H", v)


def both32(v: int) -> bytes:
    return struct.pack("<I", v) + struct.pack(">I", v)


def iso_dt17(epoch: int) -> bytes:
    t = time.gmtime(epoch)
    s = f"{t.tm_year:04d}{t.tm_mon:02d}{t.tm_mday:02d}{t.tm_hour:02d}{t.tm_min:02d}{t.tm_sec:02d}00"
    return s.encode("ascii") + b"\x00"


def iso_dt7(epoch: int) -> bytes:
    t = time.gmtime(epoch)
    return struct.pack(
        "BBBBBBb",
        max(0, t.tm_year - 1900),
        t.tm_mon,
        t.tm_mday,
        t.tm_hour,
        t.tm_min,
        t.tm_sec,
        0,
    )


def sanitize_dchars(s: str, max_len: int) -> str:
    out = re.sub(r"[^A-Z0-9_]", "_", s.upper())
    return out[:max_len] or "FILE"


def make_iso_name(name: str, is_dir: bool, used: set) -> bytes:
    if is_dir:
        base = sanitize_dchars(name, 28)
        cand = base
        idx = 1
        while cand in used:
            suffix = f"_{idx}"
            cand = base[: 28 - len(suffix)] + suffix
            idx += 1
        used.add(cand)
        return cand.encode("ascii")

    if "." in name:
        stem, ext = name.rsplit(".", 1)
        b_stem = sanitize_dchars(stem, 20)
        b_ext = sanitize_dchars(ext, 6)
    else:
        b_stem = sanitize_dchars(name, 26)
        b_ext = ""

    idx = 0
    while True:
        if idx == 0:
            s = b_stem
        else:
            suf = f"_{idx}"
            s = b_stem[: 20 - len(suf)] + suf
        cand = f"{s}.{b_ext};1" if b_ext else f"{s};1"
        if cand not in used:
            used.add(cand)
            return cand.encode("ascii")
        idx += 1


def susp_sp() -> bytes:
    return struct.pack("<2sBBBBB", b"SP", 7, 1, 0xBE, 0xEF, 0)


def susp_er() -> bytes:
    eid = b"RRIP_1991A"
    edesc = b"ROCK RIDGE INTERCHANGE PROTOCOL"
    esrc = b"IEEE P1282"
    body = eid + edesc + esrc
    return struct.pack("<2sBBBBBB", b"ER", 8 + len(body), 1, len(eid), len(edesc), len(esrc), 1) + body


def susp_rr(flags: int) -> bytes:
    return struct.pack("<2sBBB", b"RR", 5, 1, flags)


def susp_px(mode: int, nlinks: int, ino: int) -> bytes:
    return (
        struct.pack("<2sBB", b"PX", 44, 1)
        + both32(mode)
        + both32(nlinks)
        + both32(0)
        + both32(0)
        + both32(ino)
    )


def susp_nm(name: str) -> bytes:
    raw = name.encode("utf-8")
    out = bytearray()
    chunk_max = 120
    pos = 0
    while pos < len(raw):
        chunk = raw[pos : pos + chunk_max]
        pos += len(chunk)
        flags = 0x01 if pos < len(raw) else 0x00
        out += struct.pack("<2sBBB", b"NM", 5 + len(chunk), 1, flags) + chunk
    return bytes(out)


def susp_tf(dt7: bytes) -> bytes:
    return struct.pack("<2sBBB", b"TF", 12, 1, 0x02) + dt7


def build_dir_record(
    iso_ident: bytes,
    lba: int,
    size: int,
    is_dir: bool,
    dt7: bytes,
    su: bytes,
) -> bytes:
    flags = 0x02 if is_dir else 0x00
    pad = b"\x00" if (len(iso_ident) % 2 == 0) else b""
    rec_len = 33 + len(iso_ident) + len(pad) + len(su)
    if rec_len % 2 == 1:
        su = su + b"\x00"
        rec_len += 1
    if rec_len > 255:
        raise ValueError(f"Directory record exceeds 255 bytes for {iso_ident!r}: {rec_len}")
    return (
        struct.pack("<BB", rec_len, 0)
        + both32(lba)
        + both32(size)
        + dt7
        + struct.pack("<BBB", flags, 0, 0)
        + both16(1)
        + struct.pack("<B", len(iso_ident))
        + iso_ident
        + pad
        + su
    )


class Node:
    def __init__(self, name: str, relpath: str, is_dir: bool, host_path: str, ino: int):
        self.name = name
        self.relpath = relpath
        self.is_dir = is_dir
        self.host_path = host_path
        self.ino = ino
        self.iso_ident = b"\x00"
        self.children: list["Node"] = []
        self.parent: "Node | None" = None
        self.lba = 0
        self.size = 0
        self.data = b""
        self.path_idx = 0


def scan_tree(root_dir: str) -> Node:
    ino = 1

    def walk(cur_dir: str, rel: str, name: str) -> Node:
        nonlocal ino
        node = Node(name, rel, True, cur_dir, ino)
        ino += 1
        used: set[str] = set()
        entries = sorted(os.listdir(cur_dir))
        for entry in entries:
            full = os.path.join(cur_dir, entry)
            st = os.lstat(full)
            child_rel = f"{rel}/{entry}" if rel else entry
            if stat.S_ISDIR(st.st_mode):
                child = walk(full, child_rel, entry)
                child.iso_ident = make_iso_name(entry, True, used)
            elif stat.S_ISREG(st.st_mode):
                child = Node(entry, child_rel, False, full, ino)
                ino += 1
                child.iso_ident = make_iso_name(entry, False, used)
                child.size = st.st_size
            else:
                raise ValueError(f"Unsupported non-regular file in ISO tree: {full}")
            child.parent = node
            node.children.append(child)
        # ECMA-119 requires directory entries sorted by ISO identifier.
        node.children.sort(key=lambda c: c.iso_ident)
        return node

    root = walk(root_dir, "", "")
    root.parent = root
    root.iso_ident = b"\x00"
    return root


def pack_dir_sectors(node: Node, dt7: bytes, is_root: bool) -> bytes:
    nlinks = 2 + sum(1 for c in node.children if c.is_dir)
    p_nlinks = 2 + sum(1 for c in node.parent.children if c.is_dir)

    dot_su = b""
    if is_root:
        dot_su += susp_sp() + susp_er()
    dot_su += susp_rr(0x81) + susp_px(0o040755, nlinks, node.ino) + susp_tf(dt7)
    dot_rec = build_dir_record(b"\x00", node.lba, node.size, True, dt7, dot_su)

    dotdot_su = susp_rr(0x81) + susp_px(0o040755, p_nlinks, node.parent.ino) + susp_tf(dt7)
    dotdot_rec = build_dir_record(b"\x01", node.parent.lba, node.parent.size, True, dt7, dotdot_su)

    recs = [dot_rec, dotdot_rec]
    for child in node.children:
        if child.is_dir:
            cnlinks = 2 + sum(1 for g in child.children if g.is_dir)
            mode = 0o040755
        else:
            cnlinks = 1
            mode = 0o100644
        su = susp_rr(0x89) + susp_px(mode, cnlinks, child.ino) + susp_nm(child.name) + susp_tf(dt7)
        recs.append(build_dir_record(child.iso_ident, child.lba, child.size, child.is_dir, dt7, su))

    buf = bytearray()
    cur_sec = bytearray()
    for r in recs:
        if len(cur_sec) + len(r) > SECTOR:
            buf += cur_sec.ljust(SECTOR, b"\x00")
            cur_sec = bytearray()
        cur_sec += r
    if cur_sec or not buf:
        buf += cur_sec.ljust(SECTOR, b"\x00")
    return bytes(buf)


def build_path_tables(dirs_bfs: list[Node]) -> tuple[bytes, bytes]:
    l_tbl = bytearray()
    m_tbl = bytearray()
    for idx, d in enumerate(dirs_bfs, start=1):
        d.path_idx = idx
    for d in dirs_bfs:
        ident = d.iso_ident
        p_idx = 1 if d.parent is d else d.parent.path_idx
        pad = b"\x00" if (len(ident) % 2 == 1) else b""
        l_tbl += struct.pack("<BBIH", len(ident), 0, d.lba, p_idx) + ident + pad
        m_tbl += struct.pack(">BBIH", len(ident), 0, d.lba, p_idx) + ident + pad
    return bytes(l_tbl), bytes(m_tbl)


def patch_boot_info_table(data: bytes, pvd_lba: int, file_lba: int) -> bytes:
    if len(data) < 64:
        raise ValueError("BIOS boot image smaller than 64 bytes")
    buf = bytearray(data)
    file_len = len(buf)
    # 32-bit little-endian sum from offset 64 to end, zero-padded to 4 bytes
    tail = bytes(buf[64:])
    if len(tail) % 4:
        tail += b"\x00" * (4 - (len(tail) % 4))
    checksum = 0
    for i in range(0, len(tail), 4):
        checksum = (checksum + struct.unpack_from("<I", tail, i)[0]) & 0xFFFFFFFF
    struct.pack_into("<IIII", buf, 8, pvd_lba, file_lba, file_len, checksum)
    buf[24:64] = b"\x00" * 40
    return bytes(buf)


def build_el_torito_catalog(bios_lba: int, uefi_lba: int, uefi_size: int) -> bytes:
    # Validation Entry (32 bytes)
    val = bytearray(32)
    val[0] = 0x01  # Header ID
    val[1] = 0x00  # Platform ID: 80x86
    ident = b"Curve Linux"
    val[4 : 4 + len(ident)] = ident
    val[30] = 0x55
    val[31] = 0xAA
    words = struct.unpack("<16H", val)
    csum = (-sum(words)) & 0xFFFF
    struct.pack_into("<H", val, 28, csum)

    # Initial/Default Entry (BIOS CD, no emulation, 4 x 512B sectors)
    bios_ent = bytearray(32)
    bios_ent[0] = 0x88  # Bootable
    bios_ent[1] = 0x00  # No emulation
    struct.pack_into("<H", bios_ent, 2, 0x0000)  # Load segment
    bios_ent[4] = 0x00  # System type
    struct.pack_into("<H", bios_ent, 6, 4)  # Sector count (4 * 512 = 2048)
    struct.pack_into("<I", bios_ent, 8, bios_lba)

    # Section Header Entry (UEFI, final section)
    sec_hdr = bytearray(32)
    sec_hdr[0] = 0x91  # Final Section Header
    sec_hdr[1] = 0xEF  # Platform ID: EFI
    struct.pack_into("<H", sec_hdr, 2, 1)  # 1 entry in this section
    sec_hdr[4:8] = b"UEFI"

    # Section Entry (UEFI ESP FAT image)
    uefi_sectors_512 = (uefi_size + 511) // 512
    if uefi_sectors_512 > 0xFFFF:
        uefi_sectors_512 = 0
    uefi_ent = bytearray(32)
    uefi_ent[0] = 0x88  # Bootable
    uefi_ent[1] = 0x00  # No emulation
    struct.pack_into("<H", uefi_ent, 2, 0x0000)
    uefi_ent[4] = 0x00
    struct.pack_into("<H", uefi_ent, 6, uefi_sectors_512)
    struct.pack_into("<I", uefi_ent, 8, uefi_lba)

    cat = bytes(val) + bytes(bios_ent) + bytes(sec_hdr) + bytes(uefi_ent)
    return cat.ljust(SECTOR, b"\x00")


def build_pvd(
    volid: str,
    total_sectors: int,
    pt_size: int,
    l_pt_lba: int,
    m_pt_lba: int,
    root_node: Node,
    dt17: bytes,
    dt7: bytes,
) -> bytes:
    pvd = bytearray(SECTOR)
    pvd[0] = 0x01
    pvd[1:6] = b"CD001"
    pvd[6] = 0x01
    pvd[8:40] = b"CURVE LINUX".ljust(32, b" ")
    pvd[40:72] = sanitize_dchars(volid, 32).encode("ascii").ljust(32, b" ")
    pvd[80:88] = both32(total_sectors)
    pvd[120:124] = both16(1)  # Volume Set Size
    pvd[124:128] = both16(1)  # Volume Sequence Number
    pvd[128:132] = both16(SECTOR)  # Logical Block Size
    pvd[132:140] = both32(pt_size)
    struct.pack_into("<I", pvd, 140, l_pt_lba)
    struct.pack_into(">I", pvd, 148, m_pt_lba)

    root_rec = build_dir_record(b"\x00", root_node.lba, root_node.size, True, dt7, b"")
    assert len(root_rec) == 34
    pvd[156:190] = root_rec

    pvd[190:318] = b"CURVE LINUX".ljust(128, b" ")
    pvd[318:446] = b"CURVE LINUX".ljust(128, b" ")
    pvd[446:574] = b"CURVE LINUX ISO BUILDER".ljust(128, b" ")
    pvd[574:702] = b"CURVE LINUX".ljust(128, b" ")
    pvd[702:739] = b" " * 37
    pvd[739:776] = b" " * 37
    pvd[776:813] = b" " * 37
    pvd[813:830] = dt17
    pvd[830:847] = dt17
    pvd[847:864] = b"0" * 16 + b"\x00"
    pvd[864:881] = dt17
    pvd[881] = 0x01
    return bytes(pvd)


def build_brvd(catalog_lba: int) -> bytes:
    brvd = bytearray(SECTOR)
    brvd[0] = 0x00
    brvd[1:6] = b"CD001"
    brvd[6] = 0x01
    brvd[7:39] = b"EL TORITO SPECIFICATION".ljust(32, b"\x00")
    struct.pack_into("<I", brvd, 71, catalog_lba)
    return bytes(brvd)


def build_vdst() -> bytes:
    vdst = bytearray(SECTOR)
    vdst[0] = 0xFF
    vdst[1:6] = b"CD001"
    vdst[6] = 0x01
    return bytes(vdst)


def build_mbr(uefi_lba_2048: int, uefi_size: int, epoch: int) -> bytes:
    mbr = bytearray(512)
    disk_id = (epoch ^ 0x43555256) & 0xFFFFFFFF
    if disk_id == 0:
        disk_id = 1
    struct.pack_into("<I", mbr, 0x1B8, disk_id)
    # Partition 1: EFI System Partition (0xEF) pointing at limine-uefi-cd.bin
    start_lba512 = uefi_lba_2048 * 4
    count_lba512 = (uefi_size + 511) // 512
    ent = bytearray(16)
    ent[0] = 0x00  # Not BIOS-active (Limine bios-install installs MBR stage 1)
    ent[1:4] = b"\xFE\xFF\xFF"
    ent[4] = 0xEF  # EFI System Partition
    ent[5:8] = b"\xFE\xFF\xFF"
    struct.pack_into("<II", ent, 8, start_lba512, count_lba512)
    mbr[0x1BE:0x1CE] = ent
    mbr[510] = 0x55
    mbr[511] = 0xAA
    return bytes(mbr)


def sectors_for(nbytes: int) -> int:
    return max(1, (nbytes + SECTOR - 1) // SECTOR) if nbytes > 0 else 0


def main() -> int:
    ap = argparse.ArgumentParser(description="Build deterministic BIOS/UEFI hybrid ISO 9660 image")
    ap.add_argument("--root", required=True, help="Input directory tree")
    ap.add_argument("--output", required=True, help="Output .iso path")
    ap.add_argument("--volid", default="CURVE_LINUX", help="ISO 9660 Volume ID")
    ap.add_argument("--bios-boot", required=True, help="Relative path to limine-bios-cd.bin")
    ap.add_argument("--uefi-boot", required=True, help="Relative path to limine-uefi-cd.bin")
    ap.add_argument("--epoch", type=int, default=int(os.environ.get("SOURCE_DATE_EPOCH", "1794828888")))
    args = ap.parse_args()

    dt17 = iso_dt17(args.epoch)
    dt7 = iso_dt7(args.epoch)

    root = scan_tree(args.root)

    # BFS order for directories and collect all files
    dirs_bfs: list[Node] = []
    files: list[Node] = []
    by_rel: dict[str, Node] = {}
    q = deque([root])
    while q:
        cur = q.popleft()
        dirs_bfs.append(cur)
        by_rel[cur.relpath] = cur
        for ch in cur.children:
            if ch.is_dir:
                q.append(ch)
            else:
                files.append(ch)
                by_rel[ch.relpath] = ch

    bios_rel = args.bios_boot.lstrip("/")
    uefi_rel = args.uefi_boot.lstrip("/")
    if bios_rel not in by_rel or by_rel[bios_rel].is_dir:
        raise SystemExit(f"mkiso: missing BIOS boot image: {bios_rel}")
    if uefi_rel not in by_rel or by_rel[uefi_rel].is_dir:
        raise SystemExit(f"mkiso: missing UEFI boot image: {uefi_rel}")
    bios_node = by_rel[bios_rel]
    uefi_node = by_rel[uefi_rel]

    # Preliminary sizing pass for directories and path tables
    for d in dirs_bfs:
        raw = pack_dir_sectors(d, dt7, d is root)
        d.size = len(raw)

    l_pt_dummy, _ = build_path_tables(dirs_bfs)
    pt_size = len(l_pt_dummy)
    pt_secs = sectors_for(pt_size)

    # Layout:
    #   0..15: System Area (MBR + Limine BIOS gap)
    #   16: PVD
    #   17: El Torito BRVD
    #   18: VDST
    #   19: El Torito Boot Catalog
    #   20..: L-Path Table
    #   ..: M-Path Table
    #   ..: Directories (BFS)
    #   ..: Files (sorted)
    catalog_lba = 19
    l_pt_lba = 20
    m_pt_lba = l_pt_lba + pt_secs
    cur_lba = m_pt_lba + pt_secs

    for d in dirs_bfs:
        d.lba = cur_lba
        cur_lba += d.size // SECTOR

    for f in files:
        if f.size > 0:
            f.lba = cur_lba
            cur_lba += sectors_for(f.size)
        else:
            f.lba = 0

    # Add trailing 16 zero sectors (32 KiB) for read-ahead safety
    pad_tail_secs = 16
    total_sectors = cur_lba + pad_tail_secs

    # Finalize path tables & directory extents with real LBAs
    l_pt, m_pt = build_path_tables(dirs_bfs)
    assert len(l_pt) == pt_size
    for d in dirs_bfs:
        d.data = pack_dir_sectors(d, dt7, d is root)
        assert len(d.data) == d.size

    pvd = build_pvd(args.volid, total_sectors, pt_size, l_pt_lba, m_pt_lba, root, dt17, dt7)
    brvd = build_brvd(catalog_lba)
    vdst = build_vdst()
    catalog = build_el_torito_catalog(bios_node.lba, uefi_node.lba, uefi_node.size)
    mbr = build_mbr(uefi_node.lba, uefi_node.size, args.epoch)

    with open(args.output, "wb") as out:
        # System area: 16 sectors (32768 bytes)
        out.write(mbr.ljust(16 * SECTOR, b"\x00"))
        out.write(pvd)
        out.write(brvd)
        out.write(vdst)
        out.write(catalog)
        out.write(l_pt.ljust(pt_secs * SECTOR, b"\x00"))
        out.write(m_pt.ljust(pt_secs * SECTOR, b"\x00"))

        for d in dirs_bfs:
            assert out.tell() == d.lba * SECTOR
            out.write(d.data)

        for f in files:
            if f.size == 0:
                continue
            assert out.tell() == f.lba * SECTOR
            if f is bios_node:
                with open(f.host_path, "rb") as fp:
                    raw = fp.read()
                patched = patch_boot_info_table(raw, 16, f.lba)
                out.write(patched)
                rem = len(patched) % SECTOR
                if rem:
                    out.write(b"\x00" * (SECTOR - rem))
            else:
                written = 0
                with open(f.host_path, "rb") as fp:
                    while True:
                        chunk = fp.read(1024 * 1024)
                        if not chunk:
                            break
                        out.write(chunk)
                        written += len(chunk)
                assert written == f.size
                rem = written % SECTOR
                if rem:
                    out.write(b"\x00" * (SECTOR - rem))

        out.write(b"\x00" * (pad_tail_secs * SECTOR))
        assert out.tell() == total_sectors * SECTOR

    print(
        f"mkiso: wrote {args.output} ({total_sectors * SECTOR} bytes, "
        f"{total_sectors} sectors, BIOS LBA={bios_node.lba}, UEFI LBA={uefi_node.lba})"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
