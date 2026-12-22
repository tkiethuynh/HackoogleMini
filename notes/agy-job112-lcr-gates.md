# Static Analysis of `live_crash_reporter`

Target: `/home/ubuntu/ws/HackoogleMini/work/fw378/squashfs-root/chrome/bin/live_crash_reporter` (disassembly: `/tmp/lcr.asm`).

## 1. OPT-OUT GATE

- **Config file path:** Built at `0x1aa50`–`0x1aa58` by appending `".eureka.conf"` (`.rodata` `0x1779f`) to the `--home-dir` argument (`sp+0x2a4`), then read via `ReadFileToString` (`0x1aa62: bl 0x31320`).
- **Config entry:** After parsing JSON (`0x1aa96: bl 0x317bc`) and checking top-level dictionary type (`0x1aaa8: cmp r0, #6`), it looks up `"opt-in"` (`.rodata` `0x09d0a`, `0x1aaae`–`0x1aab6`), verifies dictionary type (`0x1aac2: cmp r1, #6`), and looks up boolean `"stats"` (`.rodata` `0x06d3a`, `0x1aac8`–`0x1aad0`).
- **Early return vs. log-only:** A `false` setting causes an **early return** with exit status `0` before any minidump or helper work, unless the `ro.retail.demo.build` property (`0x22c58` -> `0x179d7`) is `"true"` (`0x22c6c` -> `0x179ec`). If `.eureka.conf` is missing, unreadable (`0x1aa70: beq.w 0x1ac18`), invalid JSON, or omits `"opt-in"`/`"stats"` (`0x1aaa0`/`0x1aabc`/`0x1aad6: beq.w 0x1ac12`), it proceeds.
- **Deciding branches:**
  ```text
  1aaf2: cmp r4, #0                 @ r4 = opt-in.stats bool
  1aaf4: bne.w 1ac20                @ stats == true -> continue
  1aaf8: bl 22c48                   @ IsRetailDemoBuild()
  1aafc: cmp r0, #0
  1aafe: bne.w 1ac20                @ demo build -> continue
  ...
  1ab20: ldr r1, [pc, #408]         @ 0x1699d "Opted out of crash collection, minidump generation disabled."
  1ab32: b.n 1ab70                  @ jump to cleanup & return r4 (0) at 1aba6..1abb0
  ```

## 2. ORDER OF OPERATIONS

The program opens `/proc/<pid>/stat` and `/proc/<pid>/exe` **before** reading the crash image from standard input (`fd 0`), and opens `/proc/<pid>/mem`, `/proc/<pid>/status`, `/proc/<pid>/maps`, `/proc/<pid>/auxv`, and `/proc/<pid>/stat` (for minidump metadata) **after** reading standard input:

1. `0x1ad5a` (`bl 0x1b8dc`): Reads `/proc/<pid>/stat` for target start time (falls back to `0` on failure).
2. `0x1adea`–`0x1ae46` (`bl 0x46984` -> `readlink`): Reads `/proc/<pid>/exe` symlink (falls back to `""` on failure).
3. `0x1aeae`–`0x1afb0`: Assembles the minidump path.
4. `0x1afea` (`bl 0x20a1c`): Enforces rate limit (`23` dumps).
5. `0x1b046` (`bl 0x1e6b4` `crashpad_handler.cc`) -> `0x1e6ea` (`bl 0x1edc0` `live_crash_connection.cc`) -> `0x1edf0` (`bl 0x1f380` -> `0x1f3fe: blx __read_chk` on `fd 0`): Reads ELF header, program headers, and notes from standard input. Empty stdin fails here (`0x1e6ee: beq.n 0x1e772`) before reaching step 7.
6. `0x1f302` (`bl 0x1f634` -> `0x510a0`): Opens `/proc/<pid>/mem` at the end of `0x1edc0`.
7. `0x1e708` (`bl 0x1fe6c`) -> `0x1fece` (`bl 0x608a8`): Opens `/proc/<pid>/status` (`0x608b4`) and `/proc/<pid>/maps` (`0x608c0`).
8. `0x1ff08` (`bl 0x1ff9c`) -> `0x60b7c`: Opens `/proc/<pid>/auxv` (`0x60bb0`).
9. `0x1ea94` (`bl 0x5994c`) -> `0x599bc` (`bl 0x5c88c`): Reads `/proc/<pid>/stat` via `0x5c92e` and `0x5c948` while building the minidump.

## 3. `--pid` LOOKUPS

1. `/proc/<pid>/stat` (`0x1ad5a` -> `0x1b8dc`, path built at `0x1b8f8`–`0x1b926`):
   - Test: `0x1b946: cmp r0, #0; beq.n 0x1ba26` and `0x1ad5e: cbnz r0, 0x1ad8a`. Failure logs an info message and **continues** with default `0`.
2. `/proc/<pid>/exe` (`0x1adea`–`0x1ae46`, `readlink` at `0x46984`):
   - Test: `0x1ae4a: cmp r0, #0` / `0x1ae52: beq.n 0x1ae78`. Failure clears the binary name (`0x1ae78: bl 0x201ca`) and **continues**.
3. `/proc/<pid>/mem` (`0x1f302` -> `0x510a0`, formatted at `0x511b6`, opened via `__open64_2` at `0x5111e`):
   - Test: `0x5113e: ldr.w r0, [fp, #36]`, `0x51142: adds r0, #1`, `0x51144: beq.n 0x5117e`. Failure logs `open` error (`0x5118e`) and **continues** with `fd = -1`.
4. `/proc/<pid>/status` (`0x608b4` -> `0x50014`, formatted at `0x50066`):
   - Test: `0x500a0: cmp r4, #0; beq.w 0x502e4` (returns `0` at `0x50354`); `0x608b8: cbz r0, 0x608d4` -> `0x1fed2: cmp r0, #0; beq.n 0x1feb6` -> **early return (`0`)**, aborting at `0x1e70c`.
5. `/proc/<pid>/maps` (`0x608c0` -> `0x616f8`, formatted at `0x61e32`):
   - Test: `0x6178c: cmp r5, #0; beq.w 0x61a00` (returns `0` at `0x61bca`); `0x608c4: cbz r0, 0x608d4` -> `0x1fed2`/`0x1fed4` -> **early return (`0`)**, aborting at `0x1e70c`.
6. `/proc/<pid>/auxv` (`0x60bb0` -> `0x628d0` -> `0x62b68`, formatted at `0x62b76`):
   - Test: `0x60bb4: cmp r0, #0; beq.w 0x60fbe`. Failure jumps to `0x60fbe` (empty module list) and **continues**.
7. `/proc/<pid>/stat` (`0x5c92e` -> `0x505b0` and `0x5c948` -> `0x608e0` -> `0x50c98`, formatted at `0x50da4`):
   - Test: `0x50cee: cbz r5, 0x50d54` (returns `0`); caller `0x5c922`–`0x5c950` ignores return values and **continues** with `-1` defaults.

## 4. MINIDUMP FILENAME

Assembled in `main` at `0x1aeae`–`0x1afb0` inside `--minidump-dir` (`sp+0x280`) using `.rodata` fragments `0x16a08` (`"minidump-"`), `0x16a12` (`"-pid-"`), `0x16a18` (`"-started-"`), `0x16a22` (`"-crashed-"`), and `0x091b3` (`".dmp"`):

`minidump-<exe_basename>-pid-<pid>-started-<start_s>-crashed-<crash_s>.dmp`

It names the file after the **basename of `/proc/<pid>/exe`** (truncated to `30` chars at `0x1aeaa`/`0x1bac0`, empty if `readlink` fails) and the **`--pid` argument** (plus start/crash timestamps in seconds) — not the crash image's mappings and not a config entry.

## 5. VERDICT

- **Write a minidump:** **No.**
- **Start the dumpstate helper:** **No.**

Provided `/data/chrome/.eureka.conf` contains `"opt-in": { "stats": false }` and `ro.retail.demo.build` is not `"true"`, the branch at `0x1aaf2: cmp r4, #0` / `0x1aaf4: bne.w 0x1ac20` and `0x1aafc: cmp r0, #0` / `0x1aafe: bne.w 0x1ac20` routes to `0x1ab32: b.n 0x1ab70`, returning `0` from `main` before `0x1b046` (minidump generation) or `0x1b24e` / `0x1b3b0` (dumpstate helper) can run.
