# Blockers

Recorded blockers encountered while verifying and advancing the project on this host (`oracle`, `10.0.0.207`).

## 1. Physical Device & LAN Unreachable from Current Environment — **RESOLVED (SSH Tunnel + Direct Tailscale, 2026-12-07)**
- **2026-12-07 Update (Direct Tailscale + Public Cast Receiver):** `oracle` now reaches `192.168.9.95` (Pineapple) and `192.168.9.96` (Peter) directly over Tailscale (`asus` subnet route `192.168.9.0/24`) on TCP `8008`, `8009`, `8443`, `9000`, and `10001` (an `-L` SSH tunnel through `100.84.120.27` is optional). `ssh mido` (`192.168.9.72`) is available on demand for LAN callbacks, and `https://cast.001060.xyz/receiver.html` + `POST /log` (served by the `cast-receiver` container on `oracle`) is live for Cast custom receiver callbacks without needing LAN callbacks.
- **Previous block:** `192.168.1.29` (`F19`–`F26`) was unreachable from `oracle` (`10.0.0.207/24`).
- **Resolution:** Devices are now on home LAN `192.168.9.0/24` (router `192.168.9.1`) and reachable from `oracle` via a persistent SSH port-forward tunnel through Tailscale jump host `tkiethuynh@100.84.120.27`:
  - **Pineapple** (`192.168.9.95`, MAC `38:8B:59:8C:FF:64`, 2.4 GHz): `127.0.0.1:18008` → `8008` (HTTP), `127.0.0.1:18443` → `8443` (HTTPS), `127.0.0.1:18009` → `8009` (Cast V2 TLS).
  - **Peter** (`192.168.9.96`, MAC `7C:2E:BD:0C:2E:D5`, 5 GHz): `127.0.0.1:28008` → `8008` (HTTP), `127.0.0.1:28443` → `8443` (HTTPS), `127.0.0.1:28009` → `8009` (Cast V2 TLS).
  - Also on LAN: Chromecast at `192.168.9.100` (not forwarded in current tunnel).
- **Command to recreate the tunnel from `oracle`:**
  ```bash
  ssh -f -N -o BatchMode=yes -o ExitOnForwardFailure=yes \
    -o ServerAliveInterval=30 -o ServerAliveCountMax=3 \
    -L 18008:192.168.9.95:8008 -L 18443:192.168.9.95:8443 -L 18009:192.168.9.95:8009 \
    -L 28008:192.168.9.96:8008 -L 28443:192.168.9.96:8443 -L 28009:192.168.9.96:8009 \
    tkiethuynh@100.84.120.27
  ```
- **Remaining tunnel/environment constraints:**
  - **One-way forwarding (`-L` only):** `oracle` can initiate connections to `:8008`/`:8443`/`:8009`, but the Minis cannot initiate HTTP/HTTPS callbacks back to `oracle` without either an `-R` reverse forward on `100.84.120.27` (with LAN bind) or running `exfil_server.py` / `dash_media_fuzz.py` / `fetch-ota-payload.sh` directly on the LAN jump host (`100.84.120.27`).
  - **Local auth gate on `:8443` (`401`) & `:8008` (`403`):** Sensitive GET endpoints (`/setup/scan_results`, `/setup/configured_networks`, `/setup/offer`, `/setup/bluetooth/get_bonded`, `/setup/bluetooth/scan_results`, `/setup/bluetooth/status`, `/setup/assistant/alarms`) and mutating POST endpoints (`/setup/scan_wifi`, `/setup/set_eureka_info`, `/setup/forget_wifi`, `/setup/connect_wifi`, `/setup/reboot`) reject unauthenticated requests (`401` on `:8443`, `403` on `:8008`, empty bodies). Testing `Cast-Local-Authorization-Token` with `cloud_device_id`, `mac_address`, `"0000"`, and `ssdp_udn` (`F34`) produced zero response changes (`notes/evidence/step2-post-probe.json`); the token matching `device_info.local_authorization_token_hash` is not exposed in `eureka_info`.
  - **Provisioned state & host hardware:** Both units are provisioned (`wpa_configured: true`, `setup_state: 60`), so the unprovisioned BLE/Open-AP surface is closed, and `oracle` still has no local Wi-Fi/BLE hardware (`iw`, `nmcli`, `bluetoothctl`).

## 2. Missing Firmware Image and Physical NAND Dump — **PARTIALLY RESOLVED (Firmware Acquired, 2026-12-07)**
- **2026-12-07 Update (`F36`–`F39`):** Firmware `3.78.540761` successfully acquired via Google Omaha v2 protocol. `target/fw-3.78.540761.zip` (`91.54 MiB` / `95,990,069 B`, SHA-256 `79180a03…`) contains signed SignApk OTA package with `system.img`, `boot.img`, `bootloader.joplin-b4`, `post-bootloader.joplin-b4`, `tz_en.joplin-b4`. Hardware verified: `mushroom`/`joplin-b4`/`H0A`, `cast_shell` Chrome/92.0.4515.0, kernel 3.8.13+. Reproducible fetch: `scripts/fetch-fw-378.sh`. Evidence: `notes/evidence/agy-firmware-acquisition.md`.
- **Remaining blocked items:** Static binary analysis (`cast_shell` Ghidra, kernel kallsyms, YAFFS2 `cache` on `mtd8`, `postbootloader` binary inspection) still requires either running analysis scripts on the extracted images or reading the NAND chip directly (`NandBug` / programmer, since H0A has no exposed UART/JTAG and power-only micro-USB per `F2`/`F9`).
- **Previous block:** `target/` and `googlehomemini/target/` contained no firmware binary, `payload.bin`, or NAND dump (`U3`). Public Google Cast OTA URLs for build `3.78.540761` were not published openly.

## 3. Boot-Time Cast Registry HTTPS MITM (`F26`)
- **Blocked items:** Intercepting `clients3.google.com/cast/v2/receiver` via `mitm_https_server.py` (`:4443`) to redirect `cast_shell` to a custom receiver URL.
- **Observed cause (`googlehomemini/notes/findings.md` F26):** `cast_shell` validates server TLS certificates against Chrome's CA bundle and aborts the handshake on self-signed certificates before issuing any HTTP request.

## 4. `CVE-2021-30578` Trigger Details Restricted (`F27`)
- **Blocked items:** Targeted media-parser PoC for `CVE-2021-30578` ("Uninitialized use in Media" in Chrome `< 92.0.4515.107`).
- **Observed cause (`googlehomemini/notes/findings.md` F27):** Upstream tracker `crbug.com/1201074` is restricted, and scanning 1,134 commits between `92.0.4515.0` and `92.0.4515.107` did not publicly identify the fix commit.
