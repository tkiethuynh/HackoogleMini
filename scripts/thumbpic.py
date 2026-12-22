#!/usr/bin/env python3
"""Resolve Thumb-2 PIC literals: `ldr rX,[pc,#imm]` ... `add rX, pc` / `ldr rX,[pc,#imm]`.

Two idioms handled:
  A) 16-bit `ldr rX,[pc,#imm8*4]` (0x4800..) then 16-bit `add rX, pc` (ADD-reg, Rm=0b1111):
     target = (addr_of_add + 4) + signed(literal)    [NOT word-aligned; verified]
  B) 32-bit `ldr.w rX,[pc,#imm12]` (0xF8DF ...) with U=1: literal = (insn+4 & ~3) + imm12

Usage: thumbpic.py <file> <vaddr_start> <vaddr_end>
Prints every resolved literal as vaddr -> value / string.
"""
import struct
import sys


def load(path):
    return open(path, "rb").read()


def cstr(b, off, maxlen=200):
    if off < 0 or off >= len(b):
        return "<out of range>"
    end = b.find(b"\0", off, off + maxlen)
    if end < 0:
        end = off + maxlen
    raw = b[off:end]
    try:
        return raw.decode("utf-8")
    except UnicodeDecodeError:
        return raw.decode("latin1")


def main(path, start, end):
    b = load(path)
    # identity mapping for this binary: vaddr == file offset (checked via section table)
    pc = start
    out = []
    while pc < end:
        hw = struct.unpack_from("<H", b, pc)[0]
        # A) 16-bit ldr rX,[pc,#imm8*4]
        if (hw & 0xF800) == 0x4800:
            rt = (hw >> 8) & 7
            imm = (hw & 0xFF) * 4
            lit = ((pc + 4) & ~3) + imm
            val = struct.unpack_from("<I", b, lit)[0]
            # look ahead 2 insns for add rX, pc
            nxt = struct.unpack_from("<H", b, pc + 2)[0]
            resolved = None
            if (nxt & 0xFF00) == 0x4400 and ((nxt >> 3) & 0xF) == 0xF and (nxt & 7) == rt:
                # Thumb ADD (register) with Rm=PC reads pc = addr(add)+4, unaligned.
                # Verified empirically: 0x453c->'TAS5720 Fault' (0x3068), 0x4590->
                # 'Platform.Audio.Amp.OverTemperature' (0x1a31), 0x7054->'/bin/ping -I %s -c %d %s'
                # (0x18de), 0x7068->'r' (0x271c, the popen mode string). Word-aligning the
                # base gives wrong answers on all four, so the rule is unaligned (add+4).
                base = pc + 2 + 4
                signed = val - 0x100000000 if val > 0x7FFFFFFF else val
                resolved = (base + signed) & 0xFFFFFFFF
            out.append((pc, rt, lit, val, resolved))
            pc += 2
            continue
        # B) 32-bit ldr.w rX,[pc,#imm12]  (F8DF tttt iiii ii11 ...)
        if hw == 0xF8DF:
            hw2 = struct.unpack_from("<H", b, pc + 2)[0]
            rt = (hw2 >> 12) & 0xF
            imm12 = hw2 & 0xFFF
            lit = ((pc + 4) & ~3) + imm12
            try:
                val = struct.unpack_from("<I", b, lit)[0]
            except struct.error:
                val = None
            out.append((pc, rt, lit, val, None))
            pc += 4
            continue
        pc += 2
    for pc, rt, lit, val, resolved in out:
        line = f"0x{pc:05x}  ldr r{rt},[pc] -> lit@0x{lit:05x} = 0x{val:08x}"
        if resolved is not None:
            line += f"   +pc -> 0x{resolved:05x}  {cstr(b, resolved)!r}"
        print(line)


if __name__ == "__main__":
    main(sys.argv[1], int(sys.argv[2], 0), int(sys.argv[3], 0))
