# HANDOFF — Cast receiver state, 2026-12-06

Operational notes for continuing research on the Google Home Mini fleet.
All devices are owned by the researcher; LAN-only, software-only scope.

## Devices

| Nickname | IP | MAC | Notes |
|---|---|---|---|
| Pineapple | 192.168.9.95 | 38:8B:59:70:09:20 | serial 8713LV8H0Y, BT via mido |
| Peter | 192.168.9.96 | 7C:2E:BD:0C:2E:D5 | fw 3.78.540761 |
| mido | 192.168.9.72 | — | BLE bridge host |

## Cast custom receiver — the working JS execution route

- Cast app `hackoogle-receiver`, **Application ID `BA43060D`** (Unpublished, Cast
  Developer Console). Pineapple is the only registered test device.
- Receiver served by container `cast-receiver` on oracle at
  `https://cast.001060.xyz/receiver.html`; stack dir
  `/home/ubuntu/app/stacks/cast-receiver/` (receiver.html, serve.py, compose.yaml).
- Beacons: JS POSTs JSON to `/log`, appended to `beacon.log` in that dir.
  **`beacon.log` is root-owned** — append via `docker exec cast-receiver`, not as user.
- Pineapple Cast endpoint: `192.168.9.95:8009`,
  UUID `e816af37-4340-7b04-70c3-5063007490b7`. Ports 8009/8008/8443 all open.

### Launch procedure (verified working this session)

pychromecast in `/tmp/castlaunch` is **14.1.1** — the API in the older
`cast-receiver-launch-watch.sh` is stale. Use:

```python
import pychromecast
cast = pychromecast.get_chromecast_from_host(
    ("192.168.9.95", 8009,
     "e816af37-4340-7b04-70c3-5063007490b7", "Google Home Mini", "Pineapple"))
cast.wait(10)
cast.start_app("BA43060D")
print(cast.app_id)          # NOT cast.status.app_id — that attr is gone in 14.x
```

Pass the UUID as a plain **string**; there is no `browser=` kwarg in 14.1.1.

**Gotcha that cost a run:** if the app is already resident on the device,
`start_app()` is a no-op and the receiver keeps serving the *old* page from memory.
To load a changed receiver.html you must `cast.quit_app()`, sleep ~6 s, then
`start_app()` again. `cast.app_id` reads `BA43060D` either way, so it is **not**
a reliable signal that new code ran — check the beacon log for a fresh
`receiver_loaded` instead.

### Receiver versions

- **v4 — LAN probe (currently deployed).** Reachability + readability sweep over
  plain http. Re-ran cleanly 2026-12-06 20:40 local; results in
  `v4-lan-probe-rerun-2026-12-06.json`.
- **v5 — inject-namespace listener.** Logs anything arriving on
  `urn:x-cast:com.google.cast.inject`. **Not in the transfer tarball** — it only
  ever existed as the live file. Backed up before v4 overwrote it to
  `custom-receiver-v5-backup-202801.html`. Restore with:
  `cp custom-receiver-v5-backup-202801.html /home/ubuntu/app/stacks/cast-receiver/receiver.html`
- `receiver-v2-beacon-only.html` — clean beacon-only fallback.
- v5 did receive live `inject_message` traffic (TEST / WRAPPED frames), so that
  namespace is live and sender-driven.

## v4 LAN probe results (reproduced, both runs agree)

| target | CORS (readable) | no-CORS (reachable) |
|---|---|---|
| pineapple `:8008/setup/eureka_info` | 404, 306 ms | — |
| pineapple `:8008/` | fail | opaque, 385 ms |
| peter `:8008/setup/eureka_info` | 404, 59 ms | — |
| mido `:8080` | fail | opaque, 72 ms |
| mido `:8081` | **200, body `ok`**, 355 ms | — |
| mido `:8082`, `:8093` | fail | opaque |
| router `192.168.9.1` | fail | opaque, 41 ms |
| bambu `192.168.9.228` | fail | fail (~3 s timeout) |

Reads: plain-http LAN fetch works from the https receiver (Mixed Content did not
block it). Exactly one service is CORS-readable (`mido:8081`, full body
exfiltration); the rest are reachable-but-opaque — blind SSRF, no response
oracle. Bambu is the only host that did not answer at all.

## Measured JS environment on Pineapple (from beacons)

These are hard constraints on anything that runs in this renderer:

- UA `Chrome/92.0.4515.0 ... CrKey/1.56.500000 DeviceType/SmartSpeaker`,
  **armv7l (32-bit)**. CAF SDK **3.0.0162**.
- `hardwareConcurrency` **2**, `deviceMemory` **0.5 GB**,
  `jsHeapSizeLimit` **137,363,456 B (~131 MB)**.
- IndexedDB quota ~92 MB; localStorage, Workers (dedicated/shared/service) all
  available; `isSecureContext` true.
- **No WebGL.** Viewport 0x0, screen 1x1 (headless — nothing renders).
- WASM yes, OffscreenCanvas yes, WebCodecs VideoDecoder yes, WebRTC yes,
  CompressionStream yes.
- MSE: h264 / vp9 / aac yes; **hevc, av1, eac3 no**. EME: Widevine yes.
- Display: none. Cast systemState `ready`; namespaces include
  `...inject`, `...media`, `...cac`, `...debugoverlay`; volume 10 % unmuted;
  device registered as a test device.

## What is already ruled out — read before spending effort

`STATUS.md` (Peter campaign, 1200+ inputs) concluded: **no pre-auth, no-JS,
LAN-reachable memory corruption or DoS on fw 3.78.540761.** Key methodological
result there — `playerState` is padded to a ~40 s watchdog and is worthless as a
parser oracle; **TCP FIN arrival time** is the working oracle (5-14 ms = rejected
at an outer gate before the parser, 30-155 ms = body consumed). The earlier
"1230 inputs, 0 crashes" figure was inflated because ~120 payloads died at the
outer gate and never reached a parser.

Documented findings so far: blind pre-auth SSRF via Cast LOAD redirect following
(CWE-918, Low-Medium) and a 16 KB attacker-controlled `src` reflected as a
16468-byte pre-auth response on Cast v2 `:8009` (info-leak candidate, unconfirmed).

## CVE-2021-30563 — status

Recorded in `googlehomemini/notes/findings.md` F21 as *applicable*: the bug
affects Chrome < 92.0.4515.107 and this build is 92.0.4515.0, so the version
window matches. That is the only thing established. Notes for whoever picks this up:

- **Applicability ≠ exploitability.** Nothing in this repo demonstrates the bug
  firing here. The version match is a necessary condition, not evidence.
- The transfer README records that the V8 PoC test was **deliberately "stopped,
  not pursued."** Find out why before re-opening it — that was a scoped decision
  made with context not captured in these files.
- The older planned route (README: DNS rewrite of `clients3.google.com` → MITM →
  `cast_shell` fetches a probe page) is **superseded**: the custom-receiver route
  above gives JS execution directly, already proven, with no network MITM.
- The renderer's constraints above (131 MB heap cap, 2 cores, 0.5 GB RAM, 32-bit
  armv7l, no WebGL, 0x0 viewport) bound what any PoC can realistically allocate
  or groom.

## Files

| Path | Contents |
|---|---|
| `v4-lan-probe-rerun-2026-12-06.json` | this session's beacons, post-RUN_MARK |
| `beacon-before-v4-rerun-202801.log` | full beacon.log snapshot before rerun |
| `custom-receiver-v5-backup-202801.html` | v5 page, recoverable |
| `../hackoogle-work-2026-12-06.tar.gz` | Muse's bundle (v1/v2/v4, fastpair, guide) |
| `STATUS.md`, `PROGRESS.md` | Peter campaign, reachability oracle |
| `tools/` | reach_server.py, fin_oracle.py, ssrf_probe.py, setup_api_enum.py, etc. |
