#!/usr/bin/env python3
"""Resolve position-independent string/data addresses in a Thumb-2 ARM binary.

Walks each function with capstone (proper instruction boundaries), tracking
registers that were loaded from a PC-relative literal and then had `pc` added:

    ldr  rX, [pc, #imm]        -> literal = ((addr(ldr)+4) & ~3) + imm
    add  rX, pc                -> value  = value + (addr(add)+4)     [unaligned]

and reports every register that ends up holding a resolved address, together
with the C string at that address (if it is inside .rodata).

The base rule was verified against known-good targets rather than assumed:
  0x0453c `add r1,pc` -> 0x3068 "TAS5720 Fault"
  0x07054 `add r3,pc` -> 0x18de "/bin/ping -I %s -c %d %s"
  0x07068 `add r1,pc` -> 0x271c "r"     (popen mode)
Word-aligning the add-base produces wrong answers on all three.

Usage: pctrace.py <file> <vaddr_start> <vaddr_end>
"""
import struct
import sys

import capstone

ELF_IDENTITY_MAP = True  # .text/.rodata have vaddr == file offset in this binary


def cstr(b, off, maxlen=160):
    if off <= 0 or off >= len(b):
        return None
    end = b.find(b"\0", off, off + maxlen)
    if end < 0:
        return None
    raw = b[off:end]
    try:
        txt = raw.decode("utf-8")
    except UnicodeDecodeError:
        return None
    if not txt or not all(32 <= ord(c) < 127 or c in "\n\t" for c in txt):
        return None
    return txt


def main(path, start, end):
    b = open(path, "rb").read()
    md = capstone.Cs(capstone.CS_ARCH_ARM, capstone.CS_MODE_THUMB)
    md.detail = True
    md.skipdata = True
    regs = {}          # regname -> ("lit", value) or ("resolved", addr)
    for insn in md.disasm(b[start:end], start):
        ops = insn.op_str
        m = insn.mnemonic
        if m == "ldr" and "[pc" in ops:
            dst = ops.split(",")[0].strip()
            try:
                imm = int(ops.split("#")[1].rstrip("]"), 0)
            except (IndexError, ValueError):
                continue
            lit = ((insn.address + 4) & ~3) + imm
            try:
                val = struct.unpack_from("<I", b, lit)[0]
            except struct.error:
                continue
            regs[dst] = ("lit", val, lit)
        elif m == "add" and ops.endswith("pc") and "sp" not in ops:
            dst = ops.split(",")[0].strip()
            src = regs.get(dst)
            if not src or src[0] != "lit":
                continue
            val = src[1]
            signed = val - 0x100000000 if val > 0x7FFFFFFF else val
            addr = (insn.address + 4 + signed) & 0xFFFFFFFF
            regs[dst] = ("resolved", addr, src[2])
            s = cstr(b, addr)
            print(f"0x{insn.address:05x}  {dst} <- 0x{addr:05x}"
                  f"  lit@0x{src[2]:05x}=0x{val:08x}  {s!r}")
        elif m in ("mov", "movs", "mov.w") or m.startswith("ldr"):
            dst = ops.split(",")[0].strip()
            if dst in regs:
                del regs[dst]


if __name__ == "__main__":
    main(sys.argv[1], int(sys.argv[2], 0), int(sys.argv[3], 0))
