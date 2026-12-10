# Codex Peter live status (2026-12-08)

Independent read-only check from `MSI-Ubuntu` (`msi-ubuntu`). This note records
Codex's Peter lane evidence; it does not modify Qwen's artifacts or the running
Cast receiver.

## Device identity and reachability

`GET http://192.168.9.96:8008/setup/eureka_info` returned HTTP 200 and identified
the live device as:

- `name`: `Peter`
- `ip_address`: `192.168.9.96`
- `mac_address`: `7C:2E:BD:0C:2E:D5`
- `cast_build_revision`: `3.78.540761`
- `wpa_configured`: `true`
- `setup_state`: `60`
- `uptime`: about 23,243 seconds at observation time

This matches the OTA build analyzed in the existing Codex static baseline. It
does not by itself fingerprint the running kernel image.

From MSI Ubuntu, TCP ports 8008, 8009, 8443, 9000, 10001, and 9222 accepted
connections. HTTP `/json/version` on 9222 reported Chrome `92.0.4515.0`, V8
`9.2.230`, and the Cast device user agent. `/json/list` showed the active page
`https://cast.001060.xyz/receiver.html`, titled `hackoogle receiver`.

## Corrected CDP finding

The browser-level DevTools WebSocket accepts `SystemInfo.getProcessInfo` and
returns process IDs/types and CPU times (browser, renderer, GPU, and
`cast_assistant`). It does **not** return user or group IDs. The earlier probe
in `work/exploit/v8/cdp_getprocessinfo.mjs` connected to the page WebSocket,
which explains its prior “method unavailable” result. This API result is not
evidence of root.

`Target.createTarget` on the browser WebSocket returned `Not supported`, so this
read-only check did not create a disposable tab. No page navigation or device
state change was performed.

## What the current receiver demonstrates

The receiver source uses `SharedArrayBuffer`, `Atomics.wait`,
`Atomics.waitAsync`, and `Atomics.notify`. These APIs exercise ordinary futex
wait/wake behavior; they do not issue `FUTEX_WAIT_REQUEUE_PI` or
`FUTEX_CMP_REQUEUE_PI`. The source itself says this in its header comments.
Consequently, the recorded `futex_path_exercised` beacon does not establish
CVE-2014-3153 execution or a credential change.

The receiver's WASM stage is a normal WebAssembly module that returns test
values (`49` and `0xFECA`). This is not arbitrary native ARM execution and does
not provide a way to run the delivered `towelroot` executable. No renderer RCE
or kernel LPE has been demonstrated by the recorded job11 output.

The exact OTA kernel disassembly recorded in
`codex-pineapple-static-baseline-2026-12-08.md` strongly indicates that the
CVE-2014-3153 same-futex guards are present. Since Peter reports the same OTA
build, this contradicts the earlier version-string-only claim that Linux
`3.8.13+` proves the bug is present. Live kernel identity is still unverified.

The current `/home/ubuntu/app/stacks/cast-receiver/beacon.log` ends with
heartbeat `n=4101`. Its final recorded `uid` event (line 10005) reports
`uid: null`, `futexVerdict: "futex_path_exercised"`, and explicitly says the
Towelroot binary was delivered but not executed. No `uid: 0` event was found.

## Current result

Peter is reachable from MSI Ubuntu and the custom receiver is active. No root
UID, root process, or interactive root shell has been observed. The current
chain remains unverified at both the renderer-to-native-code boundary and the
kernel privilege-transition boundary. Ghidra 12.2 and the existing
`GhostLockKernel` project are on MSI Ubuntu under
`/tmp/hackoogle-run/project/GhostLockKernel.gpr`.
