# STATUS — Google Home Mini "Peter" (192.168.9.96), fw 3.78.540761
Security QA / pre-auth attack-surface assessment. Software-only, LAN-only. Device NEVER crashed
or rebooted (uptime 23508 s -> 50586 s, monotonic).

## Findings (ranked)
1. **Blind pre-auth SSRF via Cast LOAD redirect following (CWE-918)** — device follows 30x into
   `http://127.0.0.1:<port>/`, `http://localhost:8008/`, its own LAN IP, and RFC1918, and chains
   multi-hop redirects. GET-only, no response or timing oracle (uniform ~40 s watchdog). Low-Medium.
   Evidence: `ssrf_results.json`, mido `/tmp/redir.log`.
2. **Reachability methodology (tooling contribution)** — see below (note: the FIN-latency variant
   described below was later falsified; use the Range-gap oracle).
3. **Robustness observation (JS stack only, NOT a vulnerability):** a single non-final `trun
   sample_count` field (94 -> 0x00FFFFFF) in a 196 KB fragmented MP4 tears down the Chromium-92
   renderer running Shaka 4.15.56 on Pineapple's custom receiver. Reproducible; does **not**
   reproduce on Peter's native demuxer. See Rounds 19-21.

> **RETRACTED.** Finding #2 ("16 KB `src` echoed back") is **withdrawn**: `tools/echo_probe.py`
> showed every reply is 90 B and reflects no padding; the 16468-byte figure came from a protobuf
> `sourceId` field in `tools/proto_fuzz.py:115`, not the device. Closed.

## Reachability oracle (the key methodological result)
Application `playerState` is padded to a fixed ~40 s watchdog and is worthless as a parser oracle.
> **SUPERSEDED (Round 12): the FIN-latency oracle below was FALSIFIED** and must not be used.
> The binding rule is the **Range-gap oracle**: a successful deep parse forces a second `Range:`
> request at exactly `bytes=20971520-`; that request, or a request-graph differential, is the only
> acceptable reachability evidence. FIN latency and kernel `uptime` are not oracles (uptime is a
> reboot check only). The text is retained below for provenance.

TCP **FIN arrival time after the HTTP response** is bimodal and clean:
- **5-14 ms** = rejected at an outer gate before `read_header()` -> input never reached the parser.
- **30-155 ms** = body consumed by the demuxer (positive controls: real MP4 reports `duration=12`,
  `IDLE/FINISHED`).
Tools: `tools/reach_server.py` (request graph + FIN timing + canary hits), `tools/fin_oracle.py`.
This let us reclassify the whole campaign.

## Surfaces: reachable & hardened (evidence-backed)
| surface | port | evidence |
|---|---|---|
| ISO-BMFF deep table fields (13 classes: stsz/stco/stts/stsc/ctts/stss/sgpd/sbgp/stsd/mvhd/mdhd/tkhd/elst) | media | FIN 30-155 ms, 0 crashes |
| Container probe window (mp4/mkv/webm/flac/mp3 magic) | media | FIN 5-14 ms = gated |
| HTTP response parser (CL lies, chunked smuggling, gzip bombs, header flood/inject, ranges) | 8090 | 25/25, 0 crashes |
| HLS/DASH manifests | media | playlist fetched, **segments never requested** |
| Cast v2 protobuf (pre-auth) | 8009 | 24 malformed frames, 0 crashes |
| mDNS responder | 5353 | 16 malformed packets, 0 crashes |
| PNG/JPEG/ID3/APIC headers + dimension abuse | media | 15/15, 0 crashes |
| Setup API | 8443/8008 | 660 probes: 644x404, 6 auth-gated, 1 public (`eureka_info`) |

## Unreachable without a manually registered Cast Custom Receiver app
JS/V8 (incl. **CVE-2021-30563** TurboFan, unpatched in Chromium 92), HLS segment loader,
DASH sub-manifests, subtitle/text-track parsers.

## Out of scope
Hardware (NAND/JTAG/UART), cloud/account surface, firmware reverse engineering.

## RETRACTION (2026-12-06 20:30)

An external methodology review invalidated the FIN-latency reachability oracle used for rounds
5-11. FIN latency tracks **file byte count**, not parser depth: a 4 KB file closed in 14 ms, a
146 KB file in 61 ms, a 1.2 MB file in 797 ms, and a file with **no container signature at all**
landed squarely in the band I had labelled "demuxer ran". Every "deep-reach via FIN 30-155 ms"
claim in this report is therefore withdrawn, and kernel `uptime` alone cannot see user-space
daemon crashes (init respawns them while uptime keeps counting).

**Replaced by the Range-gap oracle** (`tools/reqoracle.py`): insert a 20 MB `free` box between
`moov` and `mdat` and rebase `stco`; a correct deep parse must issue `Range: bytes=20971520-`.
Round 13 re-ran 12 single-field deep mutations under this oracle: **10 of 12 deep-reach proven
deterministically**, 2 positively identified as rejections (`stsc`, `stsd` entry_count), request
graphs differing per mutation, persistent control socket open after every payload, **0 faults**.
The re-tested classes include `mvhd`/`mdhd` timescale 0, `tkhd` 0x7fff0000, `sgpd`, `stss`,
`ctts`, `stsz`, `stco` — so the "no memory corruption" conclusion for the ISO-BMFF field classes
now rests on real reach evidence rather than timing artifacts.

## Bottom line
No pre-auth, no-JS, LAN-reachable memory corruption or DoS on 3.78.540761. With reachability now
proven rather than assumed, the hardened surface is real; the earlier "1230 inputs, 0 crashes"
figure was inflated because ~12 payloads died at an outer gate. Matches published research: no
documented non-JS RCE on 3.78.x.

## Round 23 — sample_count threshold bounded (11.0M clean -> 11.5M teardown)
Monotone magnitude threshold, not a magic constant (2^24 == 2^24-1). Below: plays or clean ERR 3016.
Above: renderer teardown. Allocation-shaped but bounded, heap flat 3/131 MB, no exhaustion, no effect
on Peter. Robustness observation only. Cumulative verdict unchanged: no pre-auth LAN-reachable
memory-corruption or device-DoS finding on 3.78.540761.

## Round 22 — full 44-file sweep: teardown is unique to sample_count
Control-validated batch. 30 LOADED, 10 clean ERR 3016 (605-711 ms), 2 teardowns -- and those 2 are
both sample_count mutants. Covers stsz/stco/stts/stsc/ctts/stss/sgpd/sbgp/elst/mdhd/tkhd/mvhd/stsd/
mdat/dup-stbl/dup-moov/timescale0+max. Nothing else in the corpus tears down, which is the strongest
evidence the Round-20 trigger is a narrow real path rather than general renderer fragility.

## Round 21 — cross-device check: Peter does NOT reproduce (claim downgraded)
The minimal single-field `trun sample_count` trigger was run against Peter (no-JS, native demuxer)
via the raw-bytes primitive: request graph identical to control, canary OPEN all 3 runs, uptime
monotonic (752->773->819 s), server returned 200 full file every time. **No fault.** The teardown is
confined to the JS/MSE stack (Chromium 92 + Shaka 4.15.56 in a custom receiver). Reported as a
robustness observation, **not** a vulnerability. Cumulative verdict stands: no pre-auth LAN-reachable
memory-corruption or device-DoS finding on 3.78.540761.

## Round 20 — MINIMAL TRIGGER isolated (1 field, 196 KB, no gap)
Single edit to a normal fragmented MP4: one non-final `trun sample_count` 94 -> 0x00FFFFFF, in a
**196,665 B gap-free** file. Control loads (748 ms); mutants x0-x3 and the multi-trun variants all
reproduce the renderer teardown. Last `trun` is harmless. Rules out our builders, the range server,
CORS, and the 20 MB gap as artifacts. **Still not claimed as a vulnerability** — it is a JS/MSE
renderer teardown on a custom receiver, no memory-safety consequence shown, and untested against
Peter. Next: run x0_single.mp4 against Peter (no-JS target) with the Range-gap oracle.

## Round 19 — OPEN: second teardown trigger found (sample_count), not yet claimed
Corrupting `trun sample_count` to 0x00FFFFFF on the **first five** of six `trun`s reproduces a
renderer teardown **2/2**, while the same value on the last `trun` is harmless and other values
give clean `3016` errors. Non-monotonic in "how wrong". Device stays healthy (no reboot, eureka
answers, heap flat 3/131 MB) — renderer-level only. **Not a vulnerability claim yet**: untested
whether a small gap-free file reproduces it, and no memory-safety consequence shown.
Also corrects Round 18: `sample_count` IS always present; the earlier "unreachable" note was a
parser bug in our walker.

## Round 18 — data_offset classes measured (post-fix, clean)
After fixing the builder: control LOADED (dur 12.02), `data_offset` 0/INT_MIN/MAX all handled
deterministically — three clean `3016` parse errors in ~0.75 s, and offset 0 degrades to a 10.03 s
playback instead of failing. **No crash, no hang, no reboot.** `scount` classes unbuilt (no
`trun` in this base carries a `sample_count` field, so the mutation is a no-op).

## Round 17 — corpus bug found in our own tooling (self-inflicted, closed)
`build14.py` double-counted the 20 MB gap when rebasing `trun data_offset`, so the batch "r"
positive control pointed its last fragment past EOF. Isolated to **2 differing bytes**, proven
byte-identical to the previously "deadly control". Boundary sweep shows the device returns a
clean `3016` parse error for offsets at/just past EOF; only the ~21 MB-past-EOF value tears the
renderer down. **All `r*` classes are withdrawn as unmeasured and must be rebuilt.**
No Chromium-92/Shaka defect is claimed. See PROGRESS.md Round 17.

## JS-stack corpus round (Shaka 4.15.56, in-renderer) — measured
Zero crashes/hangs/reboots on the Pineapple JS path. Clean loads and clean `3016` parse
errors only. One anomalous silent-teardown signal traced to the harness's own build script,
**not** to a Chromium 92 or Shaka defect; see PROGRESS.md Round 16 for the retraction and the
four durable rig instruments (range server w/ CORS, raw-fetch probe, Web Worker heartbeat,
lifecycle beacons).
