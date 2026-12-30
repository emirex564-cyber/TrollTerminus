#!/usr/bin/env python3
"""Set CS_ADHOC in the CodeDirectory flags of ad-hoc signed Mach-O executables.

iOS 27 (SPTM/TXM) refuses to start a main executable whose CodeDirectory has
neither CS_ADHOC nor a team identifier (AMFI "Unrecoverable CT signature
issue"). ldid writes flags = 0 for plain ad-hoc signatures unless -Cadhoc is
given, so like the Dopamine-iPhone11 fix for Sileo, mark the main binary and
its helper ad hoc. Only the 4-byte flags word of each CodeDirectory changes;
files with a real CMS signature or a team identifier are left untouched.
"""
import struct
import sys

FAT_MAGIC = 0xCAFEBABE
FAT_MAGIC_64 = 0xCAFEBABF
MH_MAGIC_64 = 0xFEEDFACF
MH_EXECUTE = 2
LC_CODE_SIGNATURE = 0x1D
CSMAGIC_SUPERBLOB = 0xFADE0CC0
CSMAGIC_CODEDIR = 0xFADE0C02
CSSLOT_SIGNATURE = 0x10000
CS_ADHOC = 0x2


def be32(b, o):
    return struct.unpack_from(">I", b, o)[0]


def le32(b, o):
    return struct.unpack_from("<I", b, o)[0]


def fix_slice(data, base, size):
    if size < 32 or data[base:base + 4] != struct.pack("<I", MH_MAGIC_64):
        return 0
    if le32(data, base + 12) != MH_EXECUTE:
        return 0
    ncmds = le32(data, base + 16)
    off = base + 32
    sig_off = sig_size = 0
    for _ in range(ncmds):
        if off + 8 > base + size:
            return -1
        cmd = le32(data, off)
        cmdsize = le32(data, off + 4)
        if cmd == LC_CODE_SIGNATURE and cmdsize >= 16:
            sig_off = le32(data, off + 8)
            sig_size = le32(data, off + 12)
        if cmdsize < 8:
            return -1
        off += cmdsize
    if not sig_off or sig_off + 12 > size or sig_size < 12 or sig_off + sig_size > size:
        return 0
    sb = data[base + sig_off: base + sig_off + sig_size]
    if be32(sb, 0) != CSMAGIC_SUPERBLOB:
        return -1
    count = be32(sb, 8)
    if 12 + count * 8 > len(sb):
        return -1
    slots = []
    for i in range(count):
        t = be32(sb, 12 + i * 8)
        o = be32(sb, 16 + i * 8)
        if t == CSSLOT_SIGNATURE:
            if o + 8 > len(sb) or be32(sb, o + 4) > 8:
                return 0  # real CMS signature: leave alone
        elif t == 0 or 0x1000 <= t <= 0x1004:
            slots.append(o)
    for o in slots:
        if o + 52 > len(sb) or be32(sb, o) != CSMAGIC_CODEDIR:
            continue
        version = be32(sb, o + 8)
        if version >= 0x20200 and be32(sb, o + 48) != 0:
            return 0  # has a team identifier
    changed = 0
    for o in slots:
        if o + 16 > len(sb) or be32(sb, o) != CSMAGIC_CODEDIR:
            continue
        flags = be32(sb, o + 12)
        if flags & CS_ADHOC:
            continue
        struct.pack_into(">I", data, base + sig_off + o + 12, flags | CS_ADHOC)
        changed = 1
    return changed


def fix_file(path):
    with open(path, "rb") as f:
        data = bytearray(f.read())
    if len(data) < 32:
        return 0
    magic = be32(data, 0)
    total = 0
    if magic in (FAT_MAGIC, FAT_MAGIC_64):
        n = be32(data, 4)
        entry = 20 if magic == FAT_MAGIC else 32
        for i in range(n):
            e = 8 + i * entry
            if magic == FAT_MAGIC:
                off, size = be32(data, e + 8), be32(data, e + 12)
            else:
                off, size = struct.unpack_from(">Q", data, e + 8)[0], struct.unpack_from(">Q", data, e + 16)[0]
            if off + size > len(data):
                continue
            r = fix_slice(data, off, size)
            if r < 0:
                return -1
            total |= r
    else:
        r = fix_slice(data, 0, len(data))
        if r < 0:
            return -1
        total = r
    if total:
        with open(path, "wb") as f:
            f.write(data)
    return total


def main(argv):
    rc = 0
    for p in argv[1:]:
        try:
            r = fix_file(p)
            print(("patched CS_ADHOC: " if r else "ok (no change): ") + p)
            if r < 0:
                rc = 1
        except Exception as e:
            print("error patching %s: %s" % (p, e))
            rc = 1
    return rc


if __name__ == "__main__":
    sys.exit(main(sys.argv))
