#!/usr/bin/env python3
"""env-scan.py - READ ONLY. Look for Amlogic-style U-Boot environment copies
inside an arbitrary blob (firmware image, partition dump, NAND image).

Env-copy layout (as documented by oddsolutions/sabrina-unlock-v2 and verified
against its env.img.bak sample, see evidence/20261223-sabrina-env-parse.txt):

    0x0000  u32 LE   CRC32 of bytes [0x0004 .. 0x10000)
    0x0004  ...      NUL-separated "key=value" entries, list ends at an empty
                     entry, remainder zero padded to 64 KiB

The interesting variable in that scheme is `lock` (Amlogic LockData_t), but this
script only reports; it never writes, and it deliberately does not import the
patcher.

Usage:
  env-scan.py DESTRUCTIVE-READ-ONLY <file> [<file> ...] [--chunk 0x10000]
  env-scan.py ... --loose     also report loose "key=value\\0" signature hits

Exit status: 0 if no valid env copy was found, 1 if at least one was.
"""

import argparse
import binascii
import os
import struct
import sys

CHUNK = 0x10000
# Signatures that only appear in a bootloader environment (U-Boot or Amlogic
# BSP), used by --loose to find unaligned / partially damaged copies.
SIGS = (b"bootcmd=", b"bootdelay=", b"bootargs=", b"upgrade_step=", b"lock=")


def parse_entries(region):
    """Ordered (key, value) pairs of a CRC region; stops at the empty entry."""
    out, i = [], 0
    while i < len(region):
        j = region.find(b"\x00", i)
        if j <= i:          # no terminator / empty entry == end of list
            break
        k, sep, v = region[i:j].partition(b"=")
        if not sep:
            break           # not a key=value entry: not an env region
        out.append((k, v))
        i = j + 1
    return out


def looks_like_env(entries):
    keys = {k for k, _ in entries}
    return len(entries) >= 8 and bool(keys & {b"bootcmd", b"bootargs", b"bootdelay"})


def scan_copies(data, chunk=CHUNK):
    """Report every chunk-aligned position holding a CRC-valid env copy."""
    hits = []
    for base in range(0, len(data) - chunk + 1, chunk):
        stored = struct.unpack("<I", data[base:base + 4])[0]
        calc = binascii.crc32(data[base + 4:base + chunk]) & 0xFFFFFFFF
        if stored != calc:
            continue
        entries = parse_entries(data[base + 4:base + chunk])
        if not looks_like_env(entries):
            continue
        hits.append((base, stored, entries))
    return hits


def scan_loose(data, chunk=CHUNK):
    """Find 'key=value' signatures anywhere and try to anchor a copy there."""
    hits, seen = [], set()
    for sig in SIGS:
        start = 0
        while True:
            at = data.find(sig, start)
            if at < 0:
                break
            start = at + 1
            base = (at - 4) // chunk * chunk          # candidate copy start
            for cand in (base, base - chunk, base + chunk):
                if cand < 0 or cand + chunk > len(data) or cand in seen:
                    continue
                stored = struct.unpack("<I", data[cand:cand + 4])[0]
                calc = binascii.crc32(data[cand + 4:cand + chunk]) & 0xFFFFFFFF
                entries = parse_entries(data[cand + 4:cand + chunk])
                if stored == calc and looks_like_env(entries):
                    continue                          # already reported
                if looks_like_env(entries):
                    seen.add(cand)
                    hits.append((cand, stored, entries, stored == calc))
    return hits


def report(path, args):
    if os.path.isdir(path):
        print(f"== {path}  (directory, skipped; pass image files)")
        return False
    with open(path, "rb") as f:
        data = f.read()
    print(f"== {path}  ({len(data):,} bytes, {len(data)//CHUNK} x {CHUNK:#x} chunks)")
    copies = scan_copies(data, args.chunk)
    for base, crc, entries in copies:
        print(f"   env copy @ {base:#08x}  CRC32 {crc:08X} VALID  "
              f"{len(entries)} vars")
        for k, v in entries:
            mark = " <-- lock" if k == b"lock" else ""
            print(f"       {k.decode('latin1')[:24]:24} = {v.decode('latin1')[:70]}{mark}")
    if args.loose:
        for base, stored, entries, ok in scan_loose(data, args.chunk):
            print(f"   LOOSE env-shaped data @ {base:#08x}  {len(entries)} vars, "
                  f"CRC {'valid' if ok else 'INVALID/mismatch'}")
            for k, v in entries[:8]:
                print(f"       {k.decode('latin1')[:24]:24} = {v.decode('latin1')[:70]}")
    if not copies:
        print("   no CRC-valid env copy")
    return bool(copies)


def main():
    ap = argparse.ArgumentParser(add_help=True)
    ap.add_argument("files", nargs="+")
    ap.add_argument("--chunk", type=lambda s: int(s, 0), default=CHUNK)
    ap.add_argument("--loose", action="store_true",
                    help="also print env-shaped data with a broken/missing CRC")
    args = ap.parse_args(sys.argv[1:])
    found = False
    for p in args.files:
        found |= report(p, args)
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
