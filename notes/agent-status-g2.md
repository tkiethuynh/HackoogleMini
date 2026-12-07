# Agent Status Summary

Summary compiled from `README.md` and `notes/findings.md`.

## 1. Project Goal
Research whether a Google Home Mini Gen 1 (`H0A`) can be repurposed to work with a local LLM and MCP servers instead of the cloud Google Assistant, preferring software-only approaches while documenting hardware and architectural alternatives.

## 2. Device Identity & Current State
- **Model / Hardware:** Google Home Mini Gen 1 (`H0A`), internal `product_name: mushroom`, Marvell Armada 1500 Mini Plus (`88DE3006`), dual Cortex-A7 (ARMv7 LE), ~256 MB RAM. (Gen 2 Nest Mini uses Synaptics AS370, not Amlogic.)
- **Factory Metadata:** Hardware MAC `44:07:0B:D2:6F:36`, setup hotspot BSSID `FA:8F:CA:35:5C:46`, locale `FR`/`fr`, device TLS certificate issued `2018-09-05`.
- **Hardware Interfaces:** Micro-USB is power-only; no exposed UART or JTAG pads on Gen 1 `H0A` (BGA only).
- **Provisioning & Firmware State (Note Discrepancy):**
  - `notes/findings.md` reflects the initial **unprovisioned** baseline: not on Wi-Fi (`wpa_configured: false`), factory build `3.75.468362`, no OTA applied (`has_update: false`, `new_version: "0.0.0.0"`).
  - `README.md` reflects a **subsequent provisioned** state: connected to LAN (`192.168.1.29`), running firmware `3.78.540761` with `Chrome/92.0.4515.0` (pre-release) in `cast_shell`, and Cast service reachable on port `8009` (Default Media Receiver `CC1AD845`).

## 3. Completed Milestones
- **Discovery & Identification:** Confirmed Gen 1 `H0A` (`mushroom`) via the open setup AP (`https://192.168.255.249:8443/setup/eureka_info`).
- **BLE & Setup API Mapping:** Enumerated the unauthenticated BLE setup service (`0xfea0`) and read-only HTTP/HTTPS setup API endpoints; resolved operational quirks (rotating BLE addresses, stale BlueZ handles, decimal `busctl` byte arrays, and the 512-byte BLE read cap). Documented the unauthenticated Wi-Fi scan exposure (`157c6160`) as a privacy finding.
- **Provisioning & Cast Verification:** Provisioned the unit onto the LAN and verified Cast reachability on port `8009` (per `README.md`).
- **Architecture Clarification:** Confirmed that STT, agent reasoning, and TTS run in the cloud (`embeddedassistant.googleapis.com` via `cast_shell` and `libassistant.so`) and that ~256 MB RAM rules out running an LLM directly on-device; any on-device integration requires redirecting the audio pipeline to an external host.
- **Analysis Tooling Ready:** End-to-end firmware analysis scripts (`scripts/fw-analyze.sh`, `scripts/ghidra-headless.sh`) verified on synthetic images, and `scripts/nand-decode.py` selftest passes.

## 4. Active Work & Open Blockers
- **Firmware Binary Unavailable:** No actual firmware image, NAND dump, or extracted `cast_shell` binary has been acquired yet. This blocks static binary analysis and hardware-path verification.
- **Software Research Track (Active):** `README.md` tracks active investigation of the `cast_shell` (`Chrome/92.0.4515.0`) surface via local Cast receiver configuration/DNS handling, alongside re-checking the embedded SQLite/WebSQL version status.
- **Hardware & Non-Software Alternatives:**
  - **Flash / Hardware Path:** Verified boot covers kernel (`mtd6`) and SquashFS+dm-verity rootfs (`mtd7`), while `cache` (`mtd8`) and `factory_store` (`mtd10`) sit outside verification. Tooling is prepared, but this path requires physical NAND access and remains blocked on obtaining a dump.
  - **Track A (Off-device Pipeline):** Keep the Mini as a Cast audio output endpoint paired with an external mic and local Pi stack (wake word, Whisper STT, local LLM + MCP, Piper TTS).
  - **Track B2 (Drop-in PCB):** Replace the internal board with an open-source ESP32-S3 + XMOS drop-in PCB reusing the original enclosure and speaker for a firmware-free local voice assistant.

## 5. Documentation & Verification Gaps to Resolve
1. **Sync `notes/findings.md` with `README.md`:** Update `notes/findings.md` to record the post-provisioning state (LAN IP `192.168.1.29`, firmware `3.78.540761`, `Chrome/92.0.4515.0`, and Cast port `8009` confirmation).
2. **Resolve Internal Contradictions in `notes/findings.md`:** Reconcile the conflicting assessments in `F16` and `Piste 9` regarding firmware age/SQLite patch status, especially now that `README.md` reports an update from `3.75.468362` to `3.78.540761` (`Chrome/92.0.4515.0`).
3. **Acquire Runtime/Binary Ground Truth:** Confirm the live runtime environment (user agent and WebSQL/SQLite version) on `3.78.540761` and obtain a firmware/OTA payload if static analysis of `cast_shell` is required.
