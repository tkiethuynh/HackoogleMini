# Verification & Recheck Report

Audit of claims across `README.md`, `CLAUDE.md`, `notes/findings.md`, `notes/agent-status.md`, `notes/architecture.md`, `notes/firmware-plan.md`, `notes/ondevice-plan.md`, and `googlehomemini/notes/findings.md` against the actual `evidence/`, `scripts/`, `reconstruction/`, `target/`, and the current execution environment.

---

## 1. Confirmed Claims (Verified Against Files & Tool Output)

| Claim / Reference | Verified Against | Result |
| --- | --- | --- |
| Target identity: `mushroom`, `Google Home Mini`, `Google Inc.`, MAC `44:07:0B:D2:6F:36`, `hotspot_bssid: FA:8F:CA:35:5C:46`, `cloud_device_id: 009CCF5F2B42B8E54BD50F2BB713692D`, `ssdp_udn: ad8442f8-f004-f4f4-44cb-ac11eb2d26f6`, locale `FR`/`fr` | [20261026-133839-eureka-192.168.255.249-8443.json](../evidence/20261026-133839-eureka-192.168.255.249-8443.json), [20261026-133839-setup-api.json](../evidence/20261026-133839-setup-api.json) | **Confirmed.** Exact values match. |
| Unprovisioned factory/initial build `3.75.468362` (`build_version: 468362`), `wpa_configured: false`, `setup_state: 10`, `wpa_state: 3`, `weave_device_id: ""` | [20261026-133839-eureka-192.168.255.249-8443.json](../evidence/20261026-133839-eureka-192.168.255.249-8443.json), [20261026-133839-setup-api.json](../evidence/20261026-133839-setup-api.json) | **Confirmed** as the unprovisioned state captured on 2026-10-26. |
| BLE GATT tree: 3 services (`0x1800`, `0x1801`, `0xfea0`), 34 characteristics under `0xfea0`, 38 total (`3 + 1 + 34`) | [20261026-103458-gatt-dump.json](../evidence/20261026-103458-gatt-dump.json) | **Confirmed.** Counted programmatically: `0x1800` has 3, `0x1801` has 1, `0xfea0` has 34 (38 total). |
| `scripts/decode_gatt.py` partial-inflates truncated 512-byte gzip BLE payloads and reproduces `gatt-decoded.txt` | Ran `python3 scripts/decode_gatt.py evidence/20261026-104934-ble-setup-dump.json` | **Confirmed.** Byte-for-byte identical to [20261026-111855-gatt-decoded.txt](../evidence/20261026-111855-gatt-decoded.txt). |
| Unauthenticated BLE Wi-Fi scan leak (`157c6160`) listing surrounding SSIDs, BSSIDs, frequencies, RSSI, `wpa_auth`/`wpa_cipher` | [20261026-111855-gatt-decoded.txt](../evidence/20261026-111855-gatt-decoded.txt), [20261026-104934-ble-setup-dump.json](../evidence/20261026-104934-ble-setup-dump.json) | **Confirmed.** Complete 1303 B JSON payload decompressed from 359 B gzip. |
| Setup API GET enumeration status codes and payload sizes (`E2`) | [20261026-133839-setup-api.json](../evidence/20261026-133839-setup-api.json), [20261026-133839-setup-ap.txt](../evidence/20261026-133839-setup-ap.txt) | **Confirmed** for endpoints and HTTP status codes (`200`, `404`, `405`, `500`); byte counts in `E2` match the saved `192.168.255.249-8008/8443` / `setup-ap.txt` logs (`1137 B`, `1346 B`, `1904 B`, `1192 B`, `15984 B`). |
| Early LAN Cast scan (`F1`) found only the Samsung TV `65" Neo QLED` (`QN80D`) at `192.168.1.12` | [20261026-103338-nmap-cast.txt](../evidence/20261026-103338-nmap-cast.txt), [20261026-103338-cast-scan.json](../evidence/20261026-103338-cast-scan.json) | **Confirmed.** |
| `scripts/nand-decode.py selftest` passes on synthetic image | Ran `python3 scripts/nand-decode.py selftest` | **Confirmed.** Geometry detection, 2080-byte nibble swap, SquashFS magic, and `Linux version 3.8.13` string match passed. |
| All Python and shell scripts in `scripts/`, `reconstruction/`, `googlehomemini/scripts/`, and `googlehomemini/reconstruction/` are syntactically valid | Ran `python3 -m py_compile` and `bash -n` across all `.py` and `.sh` files | **Confirmed.** Zero syntax errors. |
| Firmware image / NAND dump absent from `target/` (`U3`) | Inspected `target/` and `googlehomemini/target/` | **Confirmed.** Only `.gitkeep` and `README.md` are present. |

---

## 2. Corrections & Discrepancies Found

### 2.1 Critical Technical & Timeline Errors

1. **False premise in `F7` and `F16`: `3.75.468362` and `3.78.540761` are 2025–2026 firmware builds, NOT 2018 factory firmware.**
   - **Claim (`notes/findings.md` F7, F16):** `new_version: "0.0.0.0"` and `has_update: false` prove the device "has never taken an OTA, so the factory kernel is what runs today" and therefore runs pre-December-2018 code matching its `2018-09-05` TLS certificate.
   - **Evidence against claim:**
     1. [20261026-133839-eureka-192.168.255.249-8443.json](../evidence/20261026-133839-eureka-192.168.255.249-8443.json) explicitly reports `"setup_stats": {"historically_succeeded": true, ...}` — showing the device **was previously provisioned in its lifetime** and later factory-reset. `new_version: "0.0.0.0"` / `has_update: false` only indicate no pending OTA has been checked since factory reset (while `wpa_configured: false`).
     2. Public Google Home/Cast firmware records show `3.75.x` (e.g., `3.75.468362`) dates to **2025**, and `3.78.540761` rolled out in **July 2026** ("Improves network traffic").
   - **Impact:** Both `F16`'s Magellan revision and `F7`'s assumption that the kernel was frozen in 2018 are invalid.

2. **Magellan (`CVE-2018-20346`) version inequality & applicability are wrong in `README.md`, `notes/findings.md` (`F16`, `Piste 9`), and `notes/agent-status.md`.**
   - **Claim (`README.md` line 112, line 75):** "Magellan vulnerability affects SQLite ≤ 3.26.0" and "Mfg date 2018-09-05 → SQLite 3.26.0 not patched". `googlehomemini/notes/findings.md` (`F16`) and `notes/findings.md` (`F16` body) claim Magellan IS applicable. Meanwhile `notes/findings.md` (`F16` heading vs body, and `Piste 9` line 685) contradicts itself.
   - **Correction:** `CVE-2018-20346` affected SQLite **prior to 3.26.0** (`< 3.26.0`); **SQLite 3.26.0** (December 2018, shipped in **Chrome 71.0.3578.80**) **fixed** Magellan. Furthermore, both `3.75.468362` (2025) and `3.78.540761` (2026) — and `Chrome/92.0.4515.0` (2021, which embeds SQLite ~3.35.x) — postdate the Chrome 71 fix by years. Magellan is almost certainly patched on this unit.

3. **`README.md` omits the `F26` TLS blocker and describes an outdated/wrong MITM architecture.**
   - **Claim (`README.md` lines 74, 80, 82, 88–108):** Chain A is "active — DNS injection chain ready to execute" using "DNS rewrite on AdGuard" and a "Cloudflare/Serveo tunnel" so `cast_shell` loads `probe.html`.
   - **Actual state (`googlehomemini/notes/findings.md` F20, F22, F26; `googlehomemini/README.md`):**
     - The implemented stack used `arpspoof` + `dnsmasq` (`:5354`) + `iptables PREROUTING REDIRECT`, not AdGuard.
     - `mitm_https_server.py` was already executed across **two power cycles** and **failed (`BLOCKED`)**: `cast_shell` validates TLS certificates against Chrome's CA bundle and aborts the handshake on the self-signed cert before sending any HTTP request (`mitm_hits.log` remained empty).
     - `mitm_https_server.py` already replaced the dead tunnel URL with `http://192.168.1.24:8080` (though `googlehomemini/scripts/mitm-attack.sh` line 39 still defaults `TUNNEL` to an expired `serveousercontent.com` URL).

4. **`CVE-2021-30563` branch/fix version nuance.**
   - **Claim (`README.md`, `googlehomemini/notes/findings.md` F21):** `Chrome/92.0.4515.0` is a pre-release build that never received the `CVE-2021-30563` patch (claiming patch landed in `92.0.4515.107`).
   - **Nuance/Correction:** `CVE-2021-30563` was first patched in **Chrome 91.0.4472.164** (July 15, 2021) and included in the initial Chrome 92 stable release **92.0.4515.107** (July 20, 2021). More importantly, embedded Cast builds frequently keep a `.0` branch-point string in their User-Agent while backporting security fixes onto the Cast fork, and **no `cast_shell` binary or runtime UA from the device is archived** to confirm whether patches were backported.

---

### 2.2 Unarchived / Mis-cited Evidence

1. **No archived evidence for `3.78.540761` or `Chrome/92.0.4515.0` on the device.**
   - All archived `eureka_info` files in `evidence/` and `googlehomemini/evidence/` report `3.75.468362`.
   - The only `User-Agent` logged in `googlehomemini/evidence/magellan-exfil-20261029-141504.json` is `"Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/155.0.0.0 Safari/537.36"` (a desktop Linux test browser, not the Mini's ARMv7 `cast_shell`).
   - `F19` (`googlehomemini/notes/findings.md`) references `evidence/ — eureka_info captured via port 8008` without a filename; no post-provisioning `eureka_info` JSON was saved.

2. **Mis-cited certificate `notBefore: 2018-09-05T05:06:08Z` (`F16` line 586).**
   - `F16` cites `evidence/20261026-133839-setup-api.json → sign.certificate → notBefore: 2018-09-05T05:06:08Z`.
   - **Verified:** [20261026-133839-setup-api.json](../evidence/20261026-133839-setup-api.json) contains **no** `sign` or `certificate` field (its queries did not include `params=sign`). The only certificate bytes archived in the repo are the truncated 512-byte gzip prefix in `1a7c6160` ([20261026-111855-gatt-decoded.txt](../evidence/20261026-111855-gatt-decoded.txt)), which truncates at `O=Goog` *before* the `notBefore` field. Thus `2018-09-05T05:06:08Z` is unarchived (presumably observed live).

3. **Certificate serial number misread (`E3` line 159).**
   - `E3` states `serial TDM59IRU-ish`.
   - **Verified:** In the DER prefix from `1a7c6160`, base64 `TDM5SVJV` decodes to ASCII **`L39IRU`** (`4c 33 39 49 52 55`), which matches `CN=L39IRU` observed on port 9000 in `F25`.

4. **Non-existent / mismatched evidence file citations in `notes/findings.md`:**
   - Line 219 cites `evidence/20261026-112044-ble-notify-probe.log`; the actual file is [20261026-112044-ble-notify-probe.json](../evidence/20261026-112044-ble-notify-probe.json), and its `"streams"` object is empty (`{}`) — the `Operation is not supported` message is only printed to stderr by `scripts/ble_notify.py`, not captured in the JSON file.
   - Line 66 cites `evidence/20261026-133605-eureka-192.168.255.249-8443.json` alongside `20261026-133839-setup-api.json` (both exist, though `20261026-133605-setup-api.json` does not exist because `--api` was only passed on the `133839` run).
   - Line 164 cites service data `03fa8fca355c466f2020209e43` from `evidence/20261026-103338-ble-scan.json`; that JSON actually contains `03fa8fca355c466f2020209e42` (ending `42`), while `43` appears in [20261026-103338-ble-info.txt](../evidence/20261026-103338-ble-info.txt).
   - Line 134 writes `"multiuser_supported": true`; the actual JSON key in both `197c6160` and `setup-api.json` is `"multi_user_supported"`.
   - `E3` prints `"secure_setup_enforcement_supported": false` and `"fdr_supported": false` and `"capabilities"` from the BLE `197c6160` dump, whereas `setup-api.json` (`device_info.capabilities`) additionally has `"content_filters_supported"`, `"night_mode_supported"`, `"night_mode_supported_v2"`, `"sleep_mode_supported"` and omits `"secure_setup_enforcement_supported"`.

---

### 2.3 Repository Split & Missing Root Script References

The repository has drifted between the root directory and `googlehomemini/`:
- `README.md` at the repo root references files that **do not exist** at the root paths and exist only under `googlehomemini/`:
  - `scripts/mitm-attack.sh` (only in `googlehomemini/scripts/mitm-attack.sh`)
  - `scripts/mitm-setup-root.sh` (only in `googlehomemini/scripts/mitm-setup-root.sh`)
  - `scripts/full-attack.sh` (only in `googlehomemini/scripts/full-attack.sh`)
  - `reconstruction/exploit/magellan/mitm_https_server.py` (only in `googlehomemini/reconstruction/exploit/magellan/mitm_https_server.py`)
- Similarly, `googlehomemini/notes/findings.md` contains `F19`–`F27`, `googlehomemini/evidence/` contains 7 `magellan-exfil-20261029-*.json` files, and `googlehomemini/scripts/` / `googlehomemini/reconstruction/exploit/magellan/` contain newer files (`dash_media_fuzz.py`, `launch_unknown_appid.py`, `cast_load.py`, `cast_status.py`, `mini_recon.py`, `ua-probe.html`, etc.) absent from root.

---

### 2.4 Script Verification & Bugs Identified

1. **`scripts/nand-decode.py` vs `notes/ondevice-plan.md` (lines 49–52):**
   - `notes/ondevice-plan.md` claims `scripts/nand-decode.py` handles `BCH poly 0x8003, strength 48, 90 B OOB per page, and the first 2080 bytes of each page are nibble-swapped`.
   - **Actual script:** `scripts/nand-decode.py` implements OOB stripping, the 2080-byte per-page nibble swap (`swap_len=2080`), magic scanning, partition extraction, and regex string hunting. It does **not** implement BCH ECC (`0x8003`) parity checking or error correction.
2. **`scripts/get-build-info.sh` argument bug:**
   - Usage comment documents `bash scripts/get-build-info.sh --host 10.42.0.100`, but line 10 reads `HOST="${1:-192.168.255.249}"`, so passing `--host` sets `BASE="https://--host:8443"`.
3. **`reconstruction/agent/` (Track A local LLM + MCP stack) bugs:**
   - `mcp_pool.py`: `await stdio_client(params).__aenter__()` yields `(read, write)` transport streams, **not** `(_stdio, session)`. Calling `await session.initialize()` would fail with `AttributeError` when any MCP server is configured, and subprocess context managers are never cleanly exited.
   - `voice_loop.py`: `len(pcm) < MIC_SAMPLE_RATE // 4` compares byte length (`int16` = 2 bytes/sample) against sample count (checking 0.125 s instead of 0.25 s); `mic_callback` uses blocking `audio_q.put(...)` inside the real-time audio callback instead of non-blocking overflow handling.
   - `tts.py`: Comment says 16 kHz raw PCM while hardcoding `sample_rate=22050` instead of reading the Piper `.onnx.json` sidecar `audio.sample_rate`.
   - `llm.py`: Appends raw `msg.tool_calls` objects rather than normalized dicts and does not strip `<think>...</think>` blocks (emitted by `deepseek-r1` default model in `config.py`) before TTS speaks the reply aloud.
4. **Device reachability from current host (`oracle`):**
   - Verified `192.168.1.29:8009` is unreachable (`connect_ex` returned `11` / EAGAIN/timeout) from `oracle` (`10.0.0.207`), and `bluetoothctl`, `iw`, `nmcli` are not installed. Live device claims (`F19`–`F26`) could not be re-executed from this host.
