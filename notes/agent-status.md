# Agent Status Summary

## Project Goal
Research and implement replacing Google Assistant on a Google Home Mini Gen 1 (`H0A`, internal product name `mushroom`, Marvell Armada 1500 Mini Plus `88DE3006`, dual Cortex-A7 ARMv7 LE) with a local LLM capable of calling arbitrary MCP servers.

## Verified Device & Workspace State
- **Identity & Hardware Confirmed (`evidence/`):** `mushroom` / Google Home Mini Gen 1 (`H0A`), hardware MAC `44:07:0B:D2:6F:36`, setup hotspot BSSID `FA:8F:CA:35:5C:46`, locale `FR`/`fr`, X.509 serial `L39IRU` (`1a7c6160`). No exposed UART/JTAG (BGA only); micro-USB is power-only.
- **Unprovisioned Capture (`2026-10-26`, archived):** `build_version: 468362`, `cast_build_revision: 3.75.468362` (2025 build; `historically_succeeded: true` indicates prior provisioning before factory reset), `wpa_configured: false`, BLE GATT (`0xfea0`, 34 characteristics + 4 GAP/GATT = 38 total) and open setup AP (`192.168.255.249:8443`).
- **Post-Provisioning State (`F19`–`F26`, `F28`–`F31`):**
  - Earlier unit (`44:07:0B:D2:6F:36`, `192.168.1.29`, unarchived) was reported on `3.78.540761` / `Chrome/92.0.4515.0`.
  - Live tunnel captures (`2026-12-07`, archived in `notes/evidence/`) confirmed two additional Gen 1 `H0A` (`mushroom`) units on `192.168.9.0/24` running `3.78.540761`: **Pineapple** (`192.168.9.95`, `38:8B:59:8C:FF:64`, 2.4 GHz, `GB`, primary target) and **Peter** (`192.168.9.96`, `7C:2E:BD:0C:2E:D5`, 5 GHz, `US`, `wifi_regulatory_domain_locked: true`, spare).
- **Architecture Confirmed:** Wake word is on-device, while STT, Assistant logic, and TTS run in Google's cloud; ~256 MB RAM precludes running a modern LLM on-device.

## Attack & Implementation Status
1. **Track A — Off-Device Local LLM + MCP Stack (`reconstruction/agent/`, Active & Runnable):**
   - Mini remains an unmodified Cast speaker; wake/STT/LLM/MCP/TTS run on a local host (`openWakeWord` → `faster-whisper` → `Ollama` + `MCPPool` → `Piper` → `pychromecast`).
   - Bugs in `mcp_pool.py`, `voice_loop.py`, `tts.py`, and `llm.py` have been fixed and verified via automated unit tests (`tests/test_agent.py`).
2. **Chain A — Cast Registry HTTPS MITM (`F26`, Blocked) & Live Cast/HTTPS Surface (`F29`–`F31`):**
   - Contrary to root `README.md`, `googlehomemini/notes/findings.md` (`F26`) confirmed `cast_shell` validates TLS certificates against Chrome's root CA bundle and rejects self-signed certs before sending HTTP requests.
   - Live tunnel probing (`F29`–`F31`) confirmed `:8443` serves full `eureka_info` and `POST /setup/assistant/check_ready_status` unauthenticated while gating Wi-Fi/BT/offer endpoints behind `Cast-Local-Authorization-Token` (`401`), `:8009` presents an ephemeral 48h TLSv1.3 cert + `tp.deviceauth` attestation and `CC1AD845`/`2DB7CC49`/`CC32E753` audio receivers, and HTTP media/callback paths remain constrained by the one-way `-L` SSH tunnel (see [notes/blockers.md](blockers.md)). `CVE-2021-30578` remains unactionable (`crbug.com/1201074` restricted, `F27`).
3. **Chain B — Magellan (`CVE-2018-20346`, Closed / Not Applicable):**
   - Recheck confirmed `CVE-2018-20346` was fixed in SQLite `3.26.0` (Chrome 71, Dec 2018), whereas `3.75.468362` (2025), `3.78.540761` (2026), and Chrome 92 (2021) postdate the fix by years.
4. **Chain C — YAFFS2 `cache` / Firmware Analysis (Firmware Acquired, `target/` populated):**
   - `scripts/nand-decode.py` and `scripts/decode_gatt.py` are verified with tests.
   - Firmware `3.78.540761` acquired via Google Omaha v2 protocol (`F36`–`F39`). `target/fw-3.78.540761.zip` (`91.54 MiB` / `95,990,069 B`, SHA-256 `79180a03…`).
   - Package contains: `system.img` (SquashFS 4.0, 90.3 MB, `cast_shell` Chrome/92.0.4515.0 ARMv7), `boot.img` (Linux 3.8.13+ ARM zImage, YAFFS2), `bootloader.joplin-b4`, `post-bootloader.joplin-b4`, `tz_en.joplin-b4`.
   - Reproducible fetch: `scripts/fetch-fw-378.sh`.
   - Blocked: static binary analysis (`cast_shell` Ghidra, kernel kallsyms, YAFFS2 `cache` on `mtd8`, postbootloader) still requires running analysis scripts on the extracted images or reading the NAND chip directly (no UART/JTAG on H0A).
5. **Chain D — Root shell via V8 + kernel LPE (`F40` superseded by `F41`, 2026-12-09):**
   - **CVE-2014-3153/towelroot: CLOSED.** OTA kernel carries both same-futex guards (`futex_requeue` `0xC012C278`); Dirty COW likewise patched. `futex_path_exercised` only proved ordinary Atomics wait/wake; `towelroot` was never executed. Do not revive `work/exploit/towelroot.c`.
   - **Current best static candidates:** GhostLock `CVE-2026-43499` (present in OTA `remove_waiter` `0xC012E8CC`; PI-futex ops likely allowed in renderer) + V8 renderer RCE (`CVE-2021-30563`/`30588`/`30632+30633`, backport unresolved). Neither demonstrated at runtime; `execve` seccomp deny means cred-LPE alone still ≠ shell.
   - Live Minis confirmed alive 2026-12-09 via `msi-ubuntu` (Peter/Pineapple `3.78.540761`, CDP `9222` closed while receiver idle; OTA blocked at router). No root, no shell.

## Recheck & Progress Notes
- See [notes/recheck.md](recheck.md) for the full audit of confirmations and corrections.
- See [notes/blockers.md](blockers.md) for environment, network, TLS, and binary blockers.
- See [notes/progress.md](progress.md) for Track A fixes, script fixes, and test results.
