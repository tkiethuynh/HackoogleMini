# WIP 2026-12-21 session 2 — thread binary downloaded; PID wrap alignment next

## Device state at stop
- Peter `192.168.9.96` is up (`eureka_info` responds, uptime ~11634s).
- Cast receiver app `BA43060D` is running (`GET_STATUS` shows app session).
- **CDP `:9222` is currently closed** (browser process running but not exposing CDP).
  A Cast V2 setup-namespace `reboot` was sent from the receiver app transport ID
  `f05c0fdb-6ea2-4a1c-b492-a5312a7b1fbd`; the device may be rebooting or the browser
  process may need a relaunch. Check `http://192.168.9.96:9222/json` and
  `work/launch_peter.py` first.

## Download manager root cause (worker subagent, verified)
- Chrome stages downloads in `/tmp/.org.chromium.Chromium.XXXXXX`.
- `/tmp` was out of space: 31.8 MB root-owned
  `/tmp/minidump-ampservice-pid-891-started-3-crashed-990.dmp` plus two ~900 KB `.dmp`
  files. The 516-byte write failed with `ENOSPC` (errno 28), then the download was
  canceled/deleted.
- Worker freed ~904 KB by downloading a 0-byte `data:` URL with filename
  `0876b0b8-6e56-4b31-45c53389-0f47515c.dmp` to `/tmp` (Chrome-owned 904 KB minidump
  overwritten). The 31.8 MB root-owned minidump could not be overwritten
  (`FILE_ACCESS_DENIED`, errno 13, sticky `/tmp`).
- Then downloaded the 516-byte static ARM ELF to
  `/data/chrome/;cd data;cp random_seed x` (verified 516 B, hash matches).
  Extra harmless 516-byte file `download` also landed in `/data/chrome`.

## Thread-window payload ready on device
- File: `/data/chrome/;cd data;cp random_seed x` (basename 25 chars, fits the
  30-char `live_crash_reporter` truncation).
- Binary: 516 B static ARM ELF, calls `prctl(PR_SET_DUMPABLE,1)`, creates 500 threads
  with `clone` flags `0x3d0f00` (exact glibc pthread flags), sleeps 1s, then crashes.
- A 1000-thread variant is prepared locally at `/tmp/thread_crash_1000` and
  `work/wip-2026-12-21/thread_crash_1000` (516 B, 16 MB BSS).
- `execveat` exploit for the device path:
  `/tmp/exploit_execveat_thread.js` (also in `work/wip-2026-12-21/`).
- When the inner PID `I` falls inside the renderer's outer TID range `[G, G+500]`
  (or `[G, G+1000]`), outer `/proc/I/exe` resolves to a renderer thread, so
  `live_crash_reporter` builds `minidump-;cd data;cp random_seed x-pid-...` and its
  root `popen` runs `cd data; cp random_seed x-pid-...`, creating `/data/x-pid-*`
  (root-owned directory, chrome cannot create files there).

## PID alignment status
- Last observed: outer PID counter ~3821 (outer `/proc` max), renderer inner PID ~1102.
- Outer PID counter advances ~80 per renderer crash; inner PID advances ~20.
- Need to drive the outer PID counter to wrap at `pid_max` 32768 -> ~300, then let it
  catch up to the inner PID. After wrap the gap shrinks ~60 per crash.
- Scripts prepared:
  - `/tmp/align_and_exploit.py` — crash loop, checks outer PIDs every 10 cycles,
    detects wrap, runs thread exploit when `I` is in `[new_min, new_min+1000]`.
  - `/tmp/fast_crash2.py` — faster crash loop logging outer max/inner PID every 20 cycles.
  - `/tmp/get_outer_pids.mjs` — reliable outer `/proc` PID list via CDP.
- The crash loop was interrupted when CDP `:9222` went down.

## Agy findings (jobs 78, 79, 80, 82)
- `job78`/`job79`: Linux 3.8.13 `%p` is `task_tgid_vnr` (namespace-relative TGID);
  outer PID counter and inner PID counter are coupled; outer-only processes advance the
  outer counter; after wrap, outer counter can catch up. `/proc/<tid>/exe` works for
  any thread TID, so a renderer with M threads spans outer TIDs `[G, G+M]`.
- `job80`: Chromium 92 download cancellation analysis; `CastDownloadManagerDelegate`
  cancels in DEFAULT, `DevToolsDownloadManagerDelegate` behavior reset on CDP session
  disconnect, Mojo DataPipe/`/dev/shm`, and `/tmp` staging. Tracing category
  `download_service` gives exact interrupt reason.
- `job82`: Web APIs (FileSystem/Cache/IndexedDB/WebSQL) do not preserve a page-chosen
  filename on disk; download manager is the only chosen-filename path.

## Next session checklist
1. Check Peter: `curl http://192.168.9.96:8008/setup/eureka_info` and
   `curl http://192.168.9.96:9222/json`. If CDP is down, run
   `work/launch_peter.py`; if the browser process is stuck, trigger a normal reboot
   via the Cast V2 setup namespace or wait for the pending reboot.
2. Verify `/data/chrome/;cd data;cp random_seed x` exists (516 B) and `/tmp` has free
   space (the 31.8 MB ampservice minidump may still be there; if `/tmp` is full again,
   free a Chrome-owned file as the worker did).
3. Run the crash loop to drive the outer PID counter to wrap and align the inner PID
   with the renderer's outer TID window. Use `/tmp/align_and_exploit.py` or
   `/tmp/fast_crash2.py`.
4. When aligned, run `/tmp/exploit_execveat_thread.js`, then list `/data/` for
   `x-pid-*` to prove root command execution.
5. Once root command execution is confirmed, use the same root `popen` technique to
   run a root shell/beacon (e.g. download a script to `/data/chrome` and execute it
   with a payload basename), update `notes/findings.md` (F56+),
   `notes/agent-status.md`, `notes/blockers.md`, and commit.
