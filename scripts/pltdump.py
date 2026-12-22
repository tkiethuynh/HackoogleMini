#!/usr/bin/env python3
"""Correct PLT stub -> symbol mapping for an ARM ELF, by the standard chain:

    stub (add ip,pc,#imm12_rot; add ip,ip,#imm12_rot; ldr pc,[ip,#off]) 
      -> final ip = literal GOT.PLT slot address
      -> .rel.plt REL entry at that offset
      -> symbol name via .dynsym / .dynstr

No section-name labels are trusted (objdump emits no labels for the Thumb-2 .plt
here) and no index arithmetic is used: the GOT address comes from decoding the
stub's own instructions, and the symbol comes from the relocation at that address.
"""
import struct
import sys

from elftools.elf.elffile import ELFFile


def ror32(v, r):
    r &= 31
    return ((v >> r) | (v << (32 - r))) & 0xFFFFFFFF if r else v


def decode_imm12(word):
    """ARM data-processing modified immediate."""
    imm12 = word & 0xFFF
    imm8 = imm12 & 0xFF
    rot = ((imm12 >> 8) & 0xF) * 2
    return ror32(imm8, rot)


def main(path):
    with open(path, "rb") as fh:
        elf = ELFFile(fh)
        plt = elf.get_section_by_name(".plt")
        relplt = elf.get_section_by_name(".rel.plt")
        if plt is None or relplt is None:
            print("no .plt/.rel.plt", file=sys.stderr)
            return 1
        dynsym = elf.get_section_by_name(".dynsym")
        dynstr = elf.get_section_by_name(".dynstr")
        data = plt.data()
        base = plt["sh_addr"]
        got2sym = {}
        for r in relplt.iter_relocations():
            idx = r["r_info_sym"]
            sym = dynstr.get_string(dynsym.get_symbol(idx)["st_name"])
            got2sym[r["r_offset"]] = (sym, r["r_info_type"])

        print(f"# file: {path}")
        print(f"# .plt @0x{base:x} size=0x{plt['sh_size']:x}  .rel.plt entries={len(got2sym)}")
        print(f"{'stub':>10} {'got_slot':>10} {'reloc':>8}  {'type':>16}  symbol")
        n = 0
        for off in range(0, len(data), 16):
            stub = base + off
            w0 = struct.unpack_from("<I", data, off + 0)[0]
            w1 = struct.unpack_from("<I", data, off + 4)[0]
            w2 = struct.unpack_from("<I", data, off + 8)[0]
            # add ip, pc, #imm  (0xE28FC000 | imm12); pc at stub+8
            if (w0 & 0xFFFFF000) != 0xE28FC000:
                print(f"0x{stub:08x}  <not a plt stub: 0x{w0:08x}>")
                continue
            ip = (stub + 8) + decode_imm12(w0)
            # add ip, ip, #imm  (0xE28CC000 | imm12)
            if (w1 & 0xFFFFF000) != 0xE28CC000:
                print(f"0x{stub:08x}  <unexpected 2nd insn: 0x{w1:08x}>")
                continue
            ip = (ip + decode_imm12(w1)) & 0xFFFFFFFF
            # ldr pc, [ip, #off]!  (0xE5BCF000 | imm12), P=1 W=1 U=1
            if (w2 & 0xFFFFF000) != 0xE5BCF000:
                print(f"0x{stub:08x}  <unexpected 3rd insn: 0x{w2:08x}>")
                continue
            slot = (ip + (w2 & 0xFFF)) & 0xFFFFFFFF
            sym, typ = got2sym.get(slot, ("<no .rel.plt entry>", -1))
            print(f"0x{stub:08x} 0x{slot:08x} 0x{slot:08x}  R_ARM_JUMP_SLOT  {sym}")
            n += 1
        print(f"# mapped stubs: {n}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
