# Session 9 work log — 2026-12-22 (UTC 07:17 start)

Goal `mxydej7z-ijowrg`: verified uid=0 command channel on Peter, on-device only, starting with the
`sysmond` PLT/r9 trace. Kernel/GhostLock route is closed (F131/F132) and is **not** re-attempted.

Turn model target: Peter `192.168.9.96`, fw `3.78.540761`. Pineapple `.95` off limits.

## 1. Preflight baseline (before any probe)

Evidence: `evidence/20261222-session9-preflight-eureka.json`, `evidence/20261222-cdp-probe.txt`

Measured at 2026-12-22T07:17Z:

| field | value |
|---|---|
| `cast_build_revision` | `3.78.540761` |
| `setup_state` | `60` |
| `uptime` | 35573.8 s |
| `connected` / `wpa_configured` / `ssid` | true / true / `Kiet` |
| `has_update` | false |
| CDP `:9222/json/version` | first probe **000 (closed)** |

**Renderer was down at session start.** `timeout 30 python3 /tmp/cast_relaunch.py` relaunched it
(Python TLS path, TLSv1.2) and `:9222/json/version` then returned **200**. Nothing unusual in the
relaunch; no death of ours preceded it in this session, so this is a pre-existing idle-crash/closed
CDP state, not a probe artefact.

**Device-state observation (not a finding yet):** `eureka_info.name` is still
`x;id>/data/chrome/root_id;`, and `/data/chrome/` still holds the previous sessions' injected-name
artefacts (`x;cd data_chrome;id_root_id;#`, the `;cd data;cd watchdog;cd pid_files;cp ampservice.pid …`
set, `;cd data;cd chrome;sh r #`, and 40 `;cd data;cp random_seed <x>` entries). No `root_id` file
exists in the listing — the injection never produced it. Left in place: they are chrome-owned files
in a chrome-writable directory and removing them is unrelated to the goal.
