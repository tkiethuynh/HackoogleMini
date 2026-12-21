# CDP-free receiver crash loop (2026-12-21)

## Deliverables
- `work/wip-2026-12-21/receiver_loop.html` — self-contained receiver page (CAF SDK + inlined
  `exploit_pidtid`, `exploit_crash_udf`, `exploit_execveat_thread`; no CDP).
- `work/wip-2026-12-21/cast_crash_loop.py` — Cast V2 STOP+LAUNCH loop + mido access.log beacon
  reader; supports `--mode crash|thread|none|pid`.
- Not deployed to mido or Peter yet.

## Receiver page behavior
- Loads CAF SDK, calls `CastReceiverContext.getInstance().start()` (errors logged, exploit still runs).
- Reads mode from `?mode=...` or `GET /mode` on the serving host (mido); defaults to `crash`.
- Runs `exploit_pidtid`, extracts inner PID/TID from the shellcode return
  `(pid<<16)|tid` using `ret>>>0` (handles signed i32), POSTs `pid` JSON to `/log` with
  `keepalive` (sendBeacon fallback), waits for the POST, then:
  - `crash`: runs `exploit_crash_udf` (UDF at WASM jump table) to kill the renderer.
  - `thread`: POSTs `thread_start`, runs `exploit_execveat_thread` (execveat of
    `/data/chrome/;cd data;cp random_seed x`), then falls back to crash if execveat returns.
  - `none`/`pid`: leaves the page alive for inspection.
- Beacons: `page_loaded`, `pid` (`pid`, `tid`, `ret`, `err`, `mode`), `thread_start`,
  `thread_ret`, plus 10 s `hb`.

## Loop script behavior
- `cast_stop_and_launch`: Cast V2 CONNECT, GET_STATUS, STOP all current app sessions, wait for
  no-app status, record mido access.log line count, LAUNCH `BA43060D`, wait for app status.
- Polls mido's `~/cast-srv/access.log` via `ssh mido` from the recorded line, parses
  `POST /log {...}` JSON, logs `page_loaded`/`pid`/`thread_start`/`thread_ret`.
- Writes `~/cast-srv/mode` on mido before cycles (`--no-set-mode` to skip).
- `--mode thread` also listens on mido TCP port 4444 (`timeout N nc -l -p 4444`) and watches
  access.log for `GET|POST /root` / `ROOT_BEACON` (configurable `--root-beacon-regex`).
- Usage: `python3 work/wip-2026-12-21/cast_crash_loop.py --cycles 10`
  and `--cycles 0 --mode thread`.

## Download to /data/chrome/r without CDP (task 4)
- All prior `/tmp/cdp_dl_*.mjs` and `work/wip-2026-12-21/cdp_dl_*.mjs` scripts call
  `Page.setDownloadBehavior` / `Browser.setDownloadBehavior` with
  `downloadPath:'/data/chrome'` (or `/tmp`) before clicking `<a download>` with a `data:` URL.
  `/data/chrome` was therefore supplied by CDP, not by the page.
- `job80` binary analysis: `CastBrowserContext` attaches `CastDownloadManagerDelegate`, whose
  `DetermineDownloadTarget` always returns an empty path + `USER_CANCELED` (40).
  `Page.setDownloadBehavior` installs `DevToolsDownloadManagerDelegate`; `allow`/`allowAndName`
  bypasses the cast delegate and uses the given `downloadPath`. On CDP disconnect,
  `BrowserHandler::Disable` resets behavior to DEFAULT, falling back to the cancelling delegate.
- Conclusion: a page-only `<a download>`/data: URL with no CDP is canceled and does **not** save
  to `/data/chrome` (default download dir is not `/data/chrome`). To write `/data/chrome/r`,
  keep a CDP session open with `Page.setDownloadBehavior({behavior:'allow',
  downloadPath:'/data/chrome'})` until `state: completed` (or `allowAndName`, but that names by
  GUID). Chrome stages in `/tmp/.org.chromium.Chromium.XXXXXX`, so `/tmp` must have free space.
  Other web APIs cannot preserve a chosen filename (`job82`).

## Risks / notes
- **Mode route:** mido `server.py` currently returns 404 for `/mode`; the page then defaults to
  crash. Add a `/mode` route serving `~/cast-srv/mode` (or set `?mode=thread` in the app URL) to
  enable thread mode remotely. The loop script writes the mode file but does not edit server.py.
- **Reload timing:** STOP must complete before LAUNCH; the script waits for no-app status and
  records the log line before LAUNCH to ignore old heartbeats. If STOP/LAUNCH is ignored, no new
  `pid` beacon appears and the cycle warns.
- **Background vs foreground:** `--enable-background-apps=true` and
  `--block-background-apps-when-running=true`; another foreground app (Assistant) can throttle
  BA43060D. STOP+LAUNCH should foreground it; the script stops all current app sessions.
- **/tmp free space:** `/tmp` is a 32 MB tmpfs; Chrome downloads and minidumps can fill it.
  Repeated crashes may also accumulate `/data/chrome/minidumps` (process_monitor aborts at >=10).
  Check `/tmp` and minidump count before long runs.
- **Beacon loss:** the page awaits fetch with keepalive and sendBeacon fallback, but a renderer
  crash can still lose the PID beacon; the loop logs missing `pid` and continues.
- **Payload prerequisites:** `execveat` requires `/data/chrome/;cd data;cp random_seed x` to be
  present and executable; if execveat fails, the page falls back to crash. The thread payload
  creates 500/1000 threads and crashes, which may create minidumps.
- **Root beacon:** the current on-device payload only creates `/data/x-pid-*` (not visible in
  mido's access.log). The loop watches mido `/root` HTTP requests and TCP 4444; a root payload
  that actually beacons (e.g. via `/data/chrome/r` or a static binary) is still needed.
- **gstatic SDK:** if `cast_receiver_framework.js` fails to load, `ctx.start()` fails (logged)
  but the exploit still runs; Cast may not consider the app ready.
- **No CDP verification:** without CDP, `/data/x-pid-*` cannot be listed; use a root beacon or
  re-open CDP for final verification.
