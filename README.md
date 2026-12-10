<div align="center">

<img src="https://capsule-render.vercel.app/api?type=waving&color=0:0d1117,30:1a0a2e,70:0a1628,100:0d1117&height=240&section=header&text=HackoogleMini&fontSize=72&fontColor=58a6ff&animation=twinkling&fontAlignY=42&desc=Google%20Home%20Mini%20Gen%201%20%E2%80%94%20Software-Only%20Shell%20Access%20Research&descAlignY=62&descSize=18&descColor=8b949e" width="100%" />

<a href="notes/agent-status.md">Current project status: firmware acquired; root shell not yet verified</a>

<br/><br/>

[![Firmware](https://img.shields.io/badge/firmware-3.78.540761-e34c26?style=flat-square&logo=linux&logoColor=white)](notes/findings.md)
[![Chrome](https://img.shields.io/badge/Chrome-92.0.4515.0_pre--release-4285F4?style=flat-square&logo=googlechrome&logoColor=white)](notes/findings.md)
[![CVE](https://img.shields.io/badge/CVE--2021--30563-V8_type_confusion-red?style=flat-square)](https://nvd.nist.gov/vuln/detail/CVE-2021-30563)
[![REA](https://img.shields.io/badge/powered_by-REA_6.8-5c4ee5?style=flat-square)](https://github.com/morluto/rea)
[![License](https://img.shields.io/badge/license-MIT-f4c430?style=flat-square)](LICENSE)
[![Stars](https://img.shields.io/github/stars/RemiPelloux/HackoogleMini?style=flat-square&color=yellow)](https://github.com/RemiPelloux/HackoogleMini/stargazers)

</div>

---

Software-only research project to gain shell access to a Google Home Mini gen 1 (H0A), then assess replacing its Google Assistant agent with a local LLM that can call [MCP](https://modelcontextprotocol.io/) servers. The exact `3.78.540761` OTA firmware has been acquired and unpacked. A custom Cast receiver runs JavaScript on the device, but the proposed V8-to-kernel exploit chain has **not** been demonstrated: no V8 sandbox escape, successful privilege escalation, or root shell is verified. See [current status](notes/agent-status.md) and the detailed [F40 evidence](notes/findings.md#f40-root-shell-track-cve-2014-3153-lpe--cve-2021-30563-v8-chain-on-peter-2026-12-08).

---

## Current research state

```mermaid
flowchart LR
    OTA["Exact OTA acquired\n3.78.540761"] --> TRIAGE["Firmware unpacked\nstatic triage recorded"]
    CAST["Custom Cast receiver\nJavaScript runs"] --> V8["V8 exploit\nunconfirmed"]
    V8 --> LPE["Kernel privilege escalation\nunconfirmed"]
    LPE --> ROOT["Root shell\nnot achieved"]
    OTA -. "not a physical NAND dump" .-> NAND["YAFFS2 cache path\nrequires NAND acquisition"]
```

## Status

| Area | State | Notes |
| --- | --- | --- |
| Target | ✅ | Peter and Pineapple are Google Home Mini gen 1 (`mushroom` / H0A), firmware 3.78.540761 |
| OTA firmware | ✅ | Exact official package acquired and hash-verified; unpacked under `work/fw378/` |
| Firmware triage | ✅ | Kernel, initramfs, Cast process, services, and update layout documented in `work/` |
| Custom Cast receiver | ✅ | Receiver JavaScript executes on Peter; this does not establish a V8 escape |
| V8 exploit | ⏳ | CVE-2021-30563 applicability is suspected; exploit success is unverified |
| Kernel LPE | ⏳ | Ordinary futex wake path observed; no credential change or successful LPE demonstrated |
| **Root shell** | ❌ | Not achieved or verified |
| Registry HTTPS MITM | ❌ | Rejected by device certificate validation (F26) |
| Magellan | Closed | Current evidence says CVE-2018-20346 does not apply to the later software build |
| Physical NAND dump | ❌ | No dump; separate from the acquired OTA image |
| Local LLM + MCP agent | ✅ | Host-side reconstruction is documented as runnable; see `reconstruction/agent/` |

**Current stopping point:** JavaScript runs in a custom Cast receiver and firmware analysis is available. The logged `futex_path_exercised` result means the test reached ordinary futex wait/wake operations; it does not prove CVE-2014-3153 triggered. The receiver did not obtain or report root credentials. The next milestone is an independently verifiable privilege change or shell, not another successful JavaScript beacon.

---

## Attack chains

### Chain A — Cast registry HTTPS MITM (blocked)

```mermaid
sequenceDiagram
    participant Mini as 🔴 cast_shell<br/>(Chrome/92.0.4515.0)
    participant DNS as Lab DNS redirect
    participant MITM as Fake registry TLS server
    Mini->>DNS: Resolve Cast registry host
    DNS-->>Mini: Redirect to lab server
    Mini->>MITM: TLS handshake
    MITM-->>Mini: Self-signed certificate
    Note over Mini,MITM: Certificate rejected (F26)<br/>No registry HTTP request reaches the server
```

The device rejects the self-signed certificate before sending an HTTP request. The documented Cast receiver route is therefore not established. See F26.

### Chain B — Magellan SQLite RCE (closed)

The current project notes mark CVE-2018-20346 as not applicable to the later software build. The 2018 manufacturing date alone does not establish the SQLite version in the acquired firmware. See [agent status](notes/agent-status.md).

### Chain C — YAFFS2 cache partition (requires physical NAND)

The acquired OTA contains system and boot images, not a physical NAND dump with the writable `cache` partition. H0A has no exposed UART/JTAG in the documented inspection. NAND analysis remains unavailable until that partition is acquired.

Scripts: `scripts/nand-decode.py` · `scripts/fw-analyze.sh` · `scripts/ghidra-headless.sh`

---

## Quick start

```bash
# one-time setup
scripts/make-venv.sh

# LAN + BLE recon → evidence/
scripts/recon.sh

# join the Mini's open setup AP (while unprovisioned) + dump API
scripts/join-setup-ap.sh --api

# provision the Mini onto your network
scripts/provision-wifi.py --ssid <ssid> --pass <psk>

# set up lab AP: own the Mini's gateway (needs hostapd/dnsmasq + sudo)
scripts/lab-ap.sh up

# MITM: ARP spoof + DNS hijack + Cast LAUNCH (needs lab AP or DNS access)
scripts/mitm-attack.sh

# NAND tooling (once you have a dump)
scripts/nand-decode.py selftest
scripts/nand-decode.py layout target/<dump>.bin
```

`. scripts/rea-env.sh` first to call `rea` directly.

---

## Scripts

| Script | Purpose |
| --- | --- |
| `scripts/recon.sh` | LAN Cast + BLE scan → `evidence/` |
| `scripts/join-setup-ap.sh` | Join Mini's open AP, dump `eureka_info`, enumerate setup API |
| `scripts/setup_api.py` | Read-only GET enumeration of setup API surface |
| `scripts/provision-wifi.py` | POST `/setup/connect_wifi` — moves Mini onto network (destroys setup surface) |
| `scripts/lab-ap.sh` | Lab AP + DHCP + DNS logging + NAT + pcap |
| `scripts/mitm-attack.sh` | Full MITM: ARP spoof + DNS hijack + fake Cast registry + LAUNCH |
| `scripts/mitm-setup-root.sh` | iptables NAT rules (requires sudo) for MITM setup |
| `scripts/full-attack.sh` | End-to-end orchestration script |
| `scripts/magellan-full.sh` | Magellan SQLite RCE probe delivery pipeline |
| `scripts/probe-on-hotspot.sh` | Deliver probe page via direct hotspot (no network required) |
| `scripts/nand-decode.py` | NAND geometry/swap, partition extraction, string hunts |
| `scripts/cast_scan.py` | mDNS discovery + `eureka_info` dump |
| `scripts/cast_play.py` | List Cast devices / play audio URL on Mini |
| `scripts/ble_dump.py` | Full `0xfea0` dump: rotating address, canary-check, offset reads |
| `scripts/ble_scan.py` | BLE advertiser scan + GATT enumeration |
| `scripts/decode_gatt.py` | Inflate GATT payloads (gzip + partial inflate of 512-byte-capped) |
| `scripts/fw-analyze.sh` | REA firmware pipeline: identify → regions → extract → decompile |
| `scripts/ghidra-headless.sh` | Ghidra headless on ELF or raw ARM region |
| `scripts/find_kernel_sym.py` | Locate kernel symbols in raw ARM image |
| `scripts/fetch-ota-payload.sh` | Fetch OTA update payload from Google's servers |
| `scripts/ev.sh` | Run any `rea` command, save JSON → `evidence/` |

---

## Seven traps already solved

> Do not re-learn these.

1. **Rotating BLE address** — the Mini rotates its random address. Resolve by device name (`GoogleHome*`, service `0xfea0`) each run; never hard-code a MAC.
2. **Stale BlueZ handles** — `Connected: yes` on a stale handle returns empty reads. Canary-check the device-name characteristic (14 bytes) before trusting a dump.
3. **`busctl` decimal output** — `ay` byte arrays print in decimal, not hex. Parsing as hex corrupts every value.
4. **512-byte BLE cap** — three setup payloads are hard-capped at 512 bytes, notify is unsupported, and offset reads past 512 return nothing. `scripts/decode_gatt.py` partial-inflates the truncated prefix. The setup AP returns the full payload over HTTPS — use that instead.
5. **Silent Mini after failed attaches** — after repeated failed BLE connections the device can go silent for minutes. Power-cycle rather than assuming it vanished.
6. **No UART/JTAG on gen 1 H0A** — pads are under BGA, micro-USB is power-only. Board access = NAND desoldering.
7. **Magellan: check the ship date, not just the firmware version** — the fw version doesn't tell you which SQLite it links. The mfg date (2018-09-05) and the fw build date constrain the SQLite version more reliably than the fw string.

---

## Layout

```
target/         artifacts under investigation (not in git — large binaries)
evidence/       REA / firmware / recon output, one JSON file per command
notes/          findings.md · architecture.md · firmware-plan.md · ondevice-plan.md
reconstruction/ exploit code (clean-room — never copied from decompiled output)
  └── exploit/
      └── magellan/
          ├── probe.html          JavaScript probe: WebSQL/Magellan + CVE-2021-30563
          └── mitm_https_server.py  fake Cast registry + probe delivery over TLS
scripts/        recon + attack + analysis tooling (see table above)
work/           scratch: extracted regions, Ghidra projects (not in git)
```

---

## Read in this order

1. [`notes/ondevice-plan.md`](notes/ondevice-plan.md) — can the device run our code, what to replace, what it already speaks
2. [`notes/findings.md`](notes/findings.md) — observed evidence with links
3. [`notes/architecture.md`](notes/architecture.md) — what "replace the agent" means and the three options
4. [`notes/firmware-plan.md`](notes/firmware-plan.md) — how to get firmware and what to analyze

---

## References

- [IOActive — Hacking Google Home](https://ioactive.com/hacking-google-home-mini/) — YAFFS2 cache-partition exploit (hardware path)
- [Tencent Xuanwu — Magellan](https://lab.tencent.com/en-us/articles/zhuque-lab-en/magellan-web-sql-remote-code-execution-vulnerability-cve-2018-20346-cve-2018-20505-cve-2018-20506.html) — SQLite WebSQL RCE
- [CVE-2021-30563](https://nvd.nist.gov/vuln/detail/CVE-2021-30563) — Chrome V8 type confusion (Chrome/92 pre-release, unpatched on this fw)
- [Google Cast SDK](https://developers.google.com/cast) — Cast V2 protocol / CC1AD845 Default Media Receiver

---

<div align="center">

**[⚠️ Disclaimer](DISCLAIMER.md)** — educational security research only. Do not run against devices you do not own.

<br/>

<a href="https://github.com/sponsors/RemiPelloux">
  <img src="https://img.shields.io/badge/sponsor-♥-ea4aaa?style=for-the-badge&logo=github-sponsors&logoColor=white" alt="Sponsor" />
</a>
&nbsp;
<a href="https://github.com/RemiPelloux/HackoogleMini/stargazers">
  <img src="https://img.shields.io/badge/star_this_repo-★-yellow?style=for-the-badge&logo=github&logoColor=white" alt="Star" />
</a>

<br/><br/>

<img src="https://capsule-render.vercel.app/api?type=waving&color=0:0d1117,30:1a0a2e,70:0a1628,100:0d1117&height=120&section=footer" width="100%" />

</div>
