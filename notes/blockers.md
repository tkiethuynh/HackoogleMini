# Blockers

Recorded blockers encountered while verifying and advancing the project on this host (`oracle`, `10.0.0.207`).

## 1. Physical Device & LAN Unreachable from Current Environment
- **Blocked items:** Live verification of `192.168.1.29` (`F19`–`F26`), Cast port `8009` / HTTP `8008` probing (`scripts/get-build-info.sh`, `scripts/cast_scan.py`), OTA check-in capture (`scripts/fetch-ota-payload.sh`, `scripts/lab-ap.sh`), `dash_media_fuzz.py`, `launch_unknown_appid.py`, and BLE/Setup-AP re-testing (`scripts/ble_dump.py`, `scripts/join-setup-ap.sh`).
- **Observed cause:**
  - This workspace is running on a remote cloud VM (`oracle`, interface `enp0s6` `10.0.0.207/24`), not on the target home LAN (`192.168.1.0/24` / `Livebox-C5C0`).
  - `socket.connect_ex(('192.168.1.29', 8009))` fails (code `11`, unreachable/timeout).
  - No Wi-Fi (`iw`, `nmcli`) or Bluetooth (`bluetoothctl`) hardware/utilities exist on this host.

## 2. Missing Firmware Image and Physical NAND Dump
- **Blocked items:** Static binary analysis of `cast_shell` (`scripts/fw-analyze.sh`, `scripts/ghidra-headless.sh`), kernel version/kallsyms verification (`scripts/find_kernel_sym.py`), YAFFS2 `cache` (`mtd8`) verification (`Piste 2`), and `postbootloader` binary inspection.
- **Observed cause:**
  - `target/` and `googlehomemini/target/` contain no firmware binary, `payload.bin`, or NAND dump (`U3`).
  - Public Google Cast OTA URLs for build `3.78.540761` are not published openly; acquisition requires either intercepting an OTA check-in from the physical device on a controlled AP (`scripts/fetch-ota-payload.sh`) or reading the NAND chip directly (`NandBug` / programmer, since H0A has no exposed UART/JTAG and power-only micro-USB per `F2`/`F9`).

## 3. Boot-Time Cast Registry HTTPS MITM (`F26`)
- **Blocked items:** Intercepting `clients3.google.com/cast/v2/receiver` via `mitm_https_server.py` (`:4443`) to redirect `cast_shell` to a custom receiver URL.
- **Observed cause (`googlehomemini/notes/findings.md` F26):** `cast_shell` validates server TLS certificates against Chrome's CA bundle and aborts the handshake on self-signed certificates before issuing any HTTP request.

## 4. `CVE-2021-30578` Trigger Details Restricted (`F27`)
- **Blocked items:** Targeted media-parser PoC for `CVE-2021-30578` ("Uninitialized use in Media" in Chrome `< 92.0.4515.107`).
- **Observed cause (`googlehomemini/notes/findings.md` F27):** Upstream tracker `crbug.com/1201074` is restricted, and scanning 1,134 commits between `92.0.4515.0` and `92.0.4515.107` did not publicly identify the fix commit.
