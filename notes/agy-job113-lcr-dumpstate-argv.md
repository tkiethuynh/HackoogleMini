# Static Analysis of `live_crash_reporter` Dumpstate Invocation

Binary: `/home/ubuntu/ws/HackoogleMini/work/fw378/squashfs-root/chrome/bin/live_crash_reporter` (ELF32 ARM Thumb-2, `.text` at `0x1a4a0` = file offset `0x1a4a0`).

## 1. Call Site for `"failed to execute dumpstate"` (`0x20bf2`)

`"failed to execute dumpstate"` (`0x0bcea`) is loaded at `0x20bf2` inside function `0x20acc` (called at `0x1b094: bl 20acc`). Surrounding instructions (`0x20b6c`–`0x20c04`):

```text
20b6c: a804       add   r0, sp, #16
20b6e: 4631       mov   r1, r6
20b70: 2206       movs  r2, #6
20b72: f000 f88b  bl    20c8c              @ vector<string>(string[6])
20b86: 2000       movs  r0, #0
20b88: 4669       mov   r1, sp             @ output buffer
20b8a: e9cd 0000  strd  r0, r0, [sp]
20b8e: 9002       str   r0, [sp, #8]
20b90: a804       add   r0, sp, #16
20b92: f007 faf5  bl    28180              @ GetProcessOutput
20b96: 4604       mov   r4, r0
20b98: b1f8       cbz   r0, 20bda
...
20bda: 2002       movs  r0, #2
20bdc: f013 fd28  bl    34630
20be0: 2800       cmp   r0, #0
20be2: d0e9       beq.n 20bb8
20be4: 4926       ldr   r1, [pc, #152]     @ (20c80) -> 0xf90c "../../chromecast/crash/linux/crash_util.cc"
20be6: 4630       mov   r0, r6
20be8: 2251       movs  r2, #81
20bea: 2302       movs  r3, #2
20bec: 4479       add   r1, pc
20bee: f013 fd9f  bl    34730
20bf2: 4924       ldr   r1, [pc, #144]     @ (20c84) -> 0xbcea "failed to execute dumpstate"
20bf4: f106 0008  add.w r0, r6, #8
20bf8: 4479       add   r1, pc
20bfa: f7fa fe49  bl    1b890
20bfe: 4630       mov   r0, r6
20c00: f013 ff08  bl    34a14
20c04: e7d8       b.n   20bb8
```

## 2. Program-Starter PLT Stub and Symbol

`0x20b92` calls `0x28180` (`../../chromecast/base/process_utils.cc` at `0xf226`), which invokes `popen@GLIBC_2.4` at `0x281d0`:

```text
281c0: f89d 0014  ldrb.w r0, [sp, #20]
281c4: 07c0       lsls   r0, r0, #31
281c6: 9807       ldr    r0, [sp, #28]
281c8: bf08       it     eq
281ca: 1c70       addeq  r0, r6, #1        @ command c_str()
281cc: 4935       ldr    r1, [pc, #212]    @ (282a4) -> 0x8fca "r"
281ce: 4479       add    r1, pc
281d0: f042 eb5e  blx    6a890             @ popen@GLIBC_2.4
```

PLT verification (`objdump -d -j .plt`, `readelf -r -W`):
- `0x6a870` -> GOT `0x7e6ec`: `pthread_mutex_trylock@GLIBC_2.34`
- `0x6a880` -> GOT `0x7e6f0`: `creat64@GLIBC_2.4`
- `0x6a890` -> GOT `0x7e6f4`: `popen@GLIBC_2.4` (used at `0x281d0`)
- `0x6a8c0` -> GOT `0x7e700`: `pclose@GLIBC_2.4` (`0x28216`)

`system` and `exec*` are absent from `.dynsym` and `.rel.plt` (`fork@GLIBC_2.4` is at `0x69f60`, called at `0x1ad28`).

## 3. Command Construction and String Bytes

No `printf` format string is used. `0x20acc` builds a 6-element `std::string` array (`r6 = sp+28`), copies it into `std::vector<std::string>` (`sp+16`), and `0x28180` joins the elements with `" "` via `0x3ff78` (`JoinString`, `0x281b4`–`0x281bc`).

`.rodata` bytes (vaddr = file offset):
- `0x17a31`: `64 75 6d 70 73 74 61 74 65 2d 70 61 74 68 00` (`"dumpstate-path"`)
- `0x0bcfc`: `64 75 6d 70 73 74 61 74 65 00` (`"dumpstate"`)
- `0x05e33`: `2d 77 00` (`"-w"`)
- `0x06245`: `63 72 61 73 68 2d 72 65 71 75 65 73 74 00` (`"crash-request"`)
- `0x054eb`: `2d 7a 00` (`"-z"`)
- `0x0944e`: `2d 6f 00` (`"-o"`)
- `0x1761c`: `20 00` (`" "` separator)
- `0x08fca`: `72 00` (`"r"`)

## 4. Does the Command Contain the Minidump Path?

**YES.**
1. Caller builds `<minidump-dir>/minidump-<30-char-exe-basename>-pid-<pid>-started-<t>-crashed-<t>.dmp` in `sp+464` (`0x1aeb2`–`0x1afb0`, `FilePath::Append`) and passes it in `r0` (`0x1b090`–`0x1b094: bl 20acc`).
2. `0x20acc` saves `r0` in `r5` (`0x20ad6`) and copies it to element `[5]` (`r6+60`, `0x20b62`–`0x20b68` via `0x69f70`).
3. `0x20b6c`–`0x20b72` builds the 6-element vector (`sp+16`).
4. `0x28180` joins the vector with `" "` (`0x3ff78` at `0x281bc`) into `[sp, #20]` and passes `c_str()` directly to `popen@GLIBC_2.4` (`0x281d0`).

## 5. Exact Final Command Template

```text
%s -w crash-request -z -o %s
```

- First `%s` (`[0]`, `r6+0` at `0x20b2e`–`0x20b32`): `--dumpstate-path` switch value (`0x20af2`–`0x20b06`), or if empty (`0x20b16`–`0x20c5a`), `GetBinPath("dumpstate")` (`0x28152` -> `0x28144` -> `0x28070`).
- Fixed args `[1..4]`: `"-w"`, `"crash-request"`, `"-z"`, `"-o"` (`0x20b36`–`0x20b60`).
- Second `%s` (`[5]`, `r6+60` at `0x20b62`–`0x20b68`): `r5`, the full minidump path (`sp+464` in caller).

## 6. Quoting or Escaping

**None.** Neither `0x20acc`, `0x3ff78`, nor `0x28180` inspects, quotes, or escapes characters. `0x3ff78` (`0x3ffe0`–`0x4002e`) appends each element and `" "` verbatim via `std::string::append` (`0x6a1d0`) before `0x281d0` passes the buffer to `popen@GLIBC_2.4`.
