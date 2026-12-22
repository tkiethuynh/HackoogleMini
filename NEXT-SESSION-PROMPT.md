# Prompt for the next session (opencode)

Copy everything between the `---` markers into the new session as the first message.

---

You are continuing a reverse-engineering investigation in `/home/ubuntu/ws/HackoogleMini`.
Read `CLAUDE.md`, then `HANDOFF.md`, then the last three entries of `notes/findings.md`
(F140, F141, F142) before doing anything else. Do not re-derive what is already recorded.

## Target

Google Home Mini gen 1 ("Peter"), `192.168.9.96`, fw `3.78.540761`, build Chrome 92 /
V8 9.2.230, Linux 3.8.13 ARMv7, Marvell Armada 1500 Mini Plus (88DE3006).

State at handoff (verified): uptime ~500 s, `setup_state` 60, `wpa_configured` true,
CDP `:9222` → 200, `/tmp/watchdog` absent (tmpfs wiped by reboot, nothing armed),
`/data/root_id` absent. **No uid-0 channel exists.**

## Two instructions from the operator

1. **Correct F142 before relying on it.** F142 claims "the requeue-PI handshake IS
   executable" on the strength of `e2` surviving twice. It was then re-run twice more and
   **died at 15.0 s and 13.9 s**. Across 4 runs: 2 survived, 2 died. F142 is **not
   reproducible as written** and must be retracted or narrowed to what the data supports.
   The `e1` control (clone + park, no futex) is solid: **6/6 survived** a 25 s window.
   Write this as a new F-number with an explicit retraction of F142's claim.

2. **Explore and learn `https://github.com/oddsolutions/sabrina-unlock-v2`.**
   A first-pass transferability analysis already exists (see below) — read it first, then go
   deeper. The goal is to *understand the technique properly* and decide whether any part of
   it transfers to this hardware, not to re-summarise the README.

## What is already known about sabrina-unlock-v2

`evidence/20261223-sabrina-unlock-v2-analysis.txt` (+ `-sha256.txt`, `-env-patch-dryrun.txt`).
Clones are still on disk: `/tmp/sabrina-unlock-v2` @ `7570224`, `/tmp/ghostlock-sabrina` @ `74566d8`.

Summary of that analysis:
- **Target mismatch is decisive for the env-patch half.** sabrina = Amlogic S905X3, aarch64,
  kernel 5.15.170, U-Boot with `get_lock_data()` → `getenv("lock")`, lock state in a U-Boot
  **env** partition, `fastboot`, unauthenticated rescue ADB. Peter = Marvell **Berlin**
  bootloader (`BerlinDebug>` in `post-bootloader.joplin-b4`), no U-Boot, no env partition,
  no fastboot, power-only micro-USB, no UART/JTAG.
- `scripts/env-scan.py` (read-only) found **no CRC-valid env copy** in any `work/fw378` image;
  positive control passes on sabrina's `images/env.img.bak`. So there is nothing to patch.
- **Mechanism-level results that DO corroborate our own measurements:**
  (a) "park, do not exit" — their waiter ends in `for(;;) sleep(1)` because tearing the
  waiter down right after `WAIT_REQUEUE_PI` returned "panicked the device in roughly half of
  post-root runs" (their words). Our F141 says the same from the other side: every probe that
  *returned* from the eval with a live cloned task died in 2–16 s; every probe that parked
  forever survived. Two independent kernels, same signature — this is strong.
  (b) "walk before cleanup" — they interrupt the waiter's futex with a thread-directed SIGUSR1
  so the PI walks fire while the waiter's kernel stack still holds the overlaid waiter.
  Not usable here as written: `kill` is SIGSYS-fatal in our renderer (F86).

## The one real lead this suggests

Their persistence works because the bootloader reads a small **unauthenticated key-value store**.
Our bootloader has the same shape of dependency, but the store is **`/dev/fts` (mtd11)**, not a
U-Boot env:
- `post-bootloader.joplin-b4` contains `bootloader.command`, `bootloader.status`,
  `bootloader.recovery`, `crashcounter.android`, `boot-recovery`, `Boot normal GTV image`.
- `recovery-ramdisk/sbin/recovery` reads/writes them via FTS ioctls.
- `initramfs/sbin/flash_recovery.sh` does `grep bootloader.command=boot-recovery /proc/fts`.
- `watchdog` (`0x456c` reboot handler) and `sysmond` also write `/dev/fts`.

So boot-stage control lives in an mtd partition that is (a) read by the bootloader, (b) written
at runtime from Android, and (c) unlikely to be inside the RSA/dm-verity chain because it changes
at runtime. That is the structural analogue of sabrina's `env` patch. **Status: lead, not result.**
No user-controlled content reaches an FTS write today (watchdog's strings are fixed:
`--update_package=/cache/ota.zip`, `--wipe_data`), and whether mtd11 is signature-checked is
**unknown** — it likely needs the NAND dump that U3/U5 gates.

## Environment and tools

- CDP `:9222` is gated: verify `curl -s -o /dev/null -w "%{http_code}" http://192.168.9.96:9222/json`
  returns 200 **before every probe**. If not, run `python3 work/ensure_receiver.py` (STOP+LAUNCH
  `BA43060D`, brings it up in ~2–4 s), then wait 3 s.
- Shellcode harness: write ARM asm in `work/wip-2026-12-22/*.s`, build with
  `python3 /tmp/mkshell.py <in.s> <out.js> /tmp/base_wide.js`, run with
  `python3 scripts/probe_named.py <label> <out.js>` (single-pass readout, per F141).
- **Never use `/tmp/base_poll.js`** — the polling readout itself kills the renderer (F141).
- `file://` reads via `node /tmp/raw.mjs "file:///path/"` (dir listing) and
  `node /tmp/dtxt.mjs "file:///path"` (text). They flap; retry with `ensure_receiver.py`.
- Firmware tree: `work/fw378/` (`squashfs-root/`, `initramfs/`, `recovery-ramdisk/`).
- `scripts/env-scan.py` for the sabrina env-patch comparison.

## Hard constraints (do not violate)

- **Peter `192.168.9.96` only.** Pineapple `192.168.9.95` is off limits — every probe must target `.96`.
- Never factory-reset, never provision, never wipe `/data`. Peter is the operator's working voice device.
- Do **not** touch `/data/wifi` without a tested restore path (F137).
- Never leave an armed config staged (`test-binary = /bin/false` in a watchdog config) — a restart
  would reboot-loop. Verify inert afterwards. Leave no watchers or background loops running.
- Record every result as a new **F-number** in `notes/findings.md`. Retractions must be **explicit**,
  never silent edits. Commit with `git -c user.email=agent@local -c user.name=agent commit`.
- Separate measured facts from assumptions. No success claim without naming the unit, build, and
  evidence file.
- Closed routes — do not re-test without new evidence: coredump/LCR (F82), setuid dumpstate (F84),
  cred-LPE (F86), sysmond (F134/F136), update_engine prefs + OTA payload (F105),
  `/data/watchdog/log` symlink (F101), `localhome.sh` (`/data/lhp` measured non-writable),
  SysV shm (F123), watchdog boot-window race (F140, measured ~23 s miss).

## Honest state of the root hunt

The foothold is a renderer RCE at uid 1000 (`chrome`) with a seccomp filter that makes
`no_new_privs` + inherited filter defeat every setuid/cred route, and `openat` EPERM breaks any
dynamic-loader handoff. The GhostLock kernel defect (`remove_waiter`) is present and confirmed in
the shipped kernel, but every route to a `core_pattern` overwrite is still unanswered after three
downstream blockers: the defect's exact rollback ordering (F96/F99), a spray vehicle (F123 removed
SysV shm), and an observation channel that survives the requeue.

Start by reading, then correct F142, then go deep on sabrina-unlock-v2 as the operator asked.
