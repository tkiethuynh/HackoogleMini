# Session 10 (2026-12-23) — restored harness, syscall wall, Chromecast lead closed

This directory preserves the probe sources and harness scripts used in session 10
(iterations 6–10 of the root-shell loop). Findings: F168–F171 in `notes/findings.md`;
consolidated result in `HANDOFF.md` §4b.

## Harness (`harness/`)

| file | purpose |
|---|---|
| `mkshell.py <src.s> <out.js> <base_wide.js>` | assemble a probe `.s` and wrap it into a JS file for the wasm-jump hijack |
| `base_wide.js` | CVE-2022-1134 wasm-jump hijack + shellcode loader; readout window is offsets `0x0c..0x34` of the mmap'd page |
| `cdp_eval.mjs '<expr>'` | evaluate JS in the receiver page over CDP (`node cdp_eval.mjs '1+1'` must print `2`) |
| `probe_named2.py <label> <x.js>` | run a probe, poll for renderer death, print `first_bad`/`last_good`/`out` |
| `batch2.sh <n> <js> <label>` | gated batch runner (force-restart + `1+1` liveness gate per run) |
| `list_dir2.mjs 'file:///path/' [ms]` | list a device directory via browser `file://` navigation |
| `dtxt.mjs 'file:///path'` | read a device text file via browser `file://` navigation |
| `dirlist_raw.mjs 'file:///path/'` | raw HTML of a directory listing (shows names, not perms) |
| `browser_cdp.mjs '<expr>'` | try `Runtime.evaluate` on the browser-level CDP target (rejected: `-32601`) |

## Restoring the channel (F168)

The dynamic channel was fully dead at session start. Recovery, all verified live:

1. `ssh root@100.87.139.99` (mido, LAN `192.168.9.72`).
2. Restart the cast HTTPS server: `cd /home/tkiethuynh/cast-srv && nohup python3 server.py`
   (listens `0.0.0.0:443`, serves `receiver.html` + `POST /log`). Copy: `work/exploit/mido_cast_server.py`.
3. mido dnsmasq already resolves `cast.001060.xyz -> 192.168.9.72`.
4. Cast V2 `STOP+LAUNCH BA43060D` from mido: `python3 work/exploit/castctl.py relaunch BA43060D`
   (script copied to `/tmp/castctl.py` on mido). CDP `:9222` comes up in ~2 s.
5. Oracle reaches `:9222` directly (no tunnel). Gate: `node harness/cdp_eval.mjs '1+1'` → `2`.

## Probes (`probes/`)

All `.s` sources and generated `x_*.js` from the session. The ones cited in F168–F171:

| probe | what it does | result |
|---|---|---|
| `p1.s` | store `0x41` at page+0x18, return base | `18=65` — toolchain works |
| `s6.s` | `getuid`/`geteuid`, `open` probes | uid=euid=1000, open=-1 |
| `s9a.s` / `s9b.s` | single `open("/proc/loadavg")` / `open("/data/chrome")` | `18=-1` (EPERM), survive |
| `s7.s` | open×4 + read + `execve("/bin/true")` | renderer dies (execve fatal) |
| `g4.s` | `getgroups(32, buf)` into readout window | 11 groups, matching `init.rc:455` |
| `b28.s` | child owns PI lock, main blocks on it | (PI-inversion probes, F161–F163) |

## Device state after cleanup

- Receiver app `BA43060D` stopped (device idle); mido `server.py` stopped.
- Peter healthy: `setup_state 60`, `wpa_configured true`, build `3.78.540761`, `/data` intact.
