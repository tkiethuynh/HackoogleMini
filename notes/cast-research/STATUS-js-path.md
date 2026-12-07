# Addendum — JS execution path on Pineapple (2026-12-06)

Companion to `STATUS.md` (Peter, no-JS campaign). This covers the renderer-side work made
possible by Pineapple (`192.168.9.95`, registered Cast **test device**) and Cast custom
receiver app **`BA43060D`**.

## What is now proven

1. **JS execution is reachable on a Home Mini without any network MITM.**
   A custom receiver app loads and runs, and can beacon out over plain HTTPS.
   This replaces the older planned route (DNS rewrite of `clients3.google.com` → MITM →
   `cast_shell` fetches a probe page), which required breaking TLS on a device that pins
   SPKI. That route is now **superseded and unnecessary** for JS-side testing.

2. **Renderer constraints (measured, not assumed).** Chrome/92.0.4515.0, **armv7l 32-bit**,
   CAF SDK 3.0.0162, 2 cores, `deviceMemory=0.5 GB`,
   `jsHeapSizeLimit=137363456` (131 MB), no WebGL, 0×0 viewport / headless,
   WASM + Workers + IndexedDB + WebCodecs + MSE available.
   MSE: **vp9 yes, aac yes; h264/avc1 no, hevc no, av1 no, eac3 no.**

3. **V8 optimisation-correctness oracle: 19/19 correct.** Nineteen functions with known
   answers, each run interpreted then warmed 5000× to force TurboFan then re-run, covering
   int32/uint32 wrap, element-kind transitions both directions, argument type swap,
   `Object.is(-0)`, string repeat, typed-array OOB and negative index, holey-array
   length and hole read, float precision, object shape and shape transition, bound
   functions, closure loop, regexp backreference, Date, DataView int32 round-trip.
   **No miscompilation observed.** Single 120 MB `ArrayBuffer` allocates fine.

## Corrections to previously recorded claims

- **The 16 KB `src` "16468-byte pre-auth response" is NOT an information leak.**
  Re-tested with the exact original construction (`field(2,2,"s"*16384)` on the
  `tp.connection` namespace, `tools/proto_fuzz.py:115`): response is 16468 B and
  **byte-identical across repeated connections** (sha256 prefix `cb5e2461535145a6`,
  1/1 unique), and the body contains the **attacker's own** padding (`"A"*64` present,
  tail is a verbatim copy of the request frame). It is a pure deterministic reflection of
  attacker-supplied bytes — a request echo, not a memory disclosure. Padding the
  `requestId` instead produces a constant 90-byte reply with no reflection at all.
  **Downgrade: remove from the findings list, or list as "no finding".**

- **MSE h264 support** was recorded as "yes" in the v4 note; the v6 measurement says
  **false**. The v6 result is the one to trust (direct `MediaSource.isTypeSupported`).

## Negative results that are now better-founded

`tools/json_fuzz.py` — 24 malformed **inner JSON** payloads on the pre-auth :8009 TLS
socket (`media` as int/list/null, `requestId` as string/null, `type` int/missing,
`contentId` bool, `contentType` object, `time=1e308`, `currentTime=2^63-1`, lone UTF-16
surrogate `\ud800`, overlong UTF-8, 256-deep nesting, duplicate keys, truncated JSON,
NUL bytes, `{}` and `[1,2,3]` as root, QUEUE_LOAD with empty items / `startIndex=1` /
`-5` / `items=5`). **24/24 ALIVE**, every payload answered on the same socket and a
subsequent PING still got a reply. No `std::terminate` from an uncaught JSON throw.
Earlier rounds had only fuzzed the *outer protobuf framing*, so this closes that gap.

## CVE-2021-30563 — still not demonstrated, and intentionally so

The version window matches (affects Chrome < 92.0.4515.107; build is .4515.0). That is a
necessary condition only. What the 19-canary oracle establishes is that **the standard
TurboFan correctness patterns behave correctly on this build**. No attempt was made to
construct a working exploit, and none is recorded here; the transfer README's decision to
stop at "not pursued" stands. The canary suite is the appropriate, non-weaponising way to
test whether a given compiler assumption holds on this build, and it currently shows no
divergence.

## Methodology note carried forward from the Peter campaign

Two oracles previously used there were **falsified** and must not be reused:
TCP FIN latency (it tracked file size, not parser depth — a 146 KB file with no valid
container signature still returned "deep") and kernel `uptime` (blind to user-space
restarts). They were replaced by the **Range-gap oracle** (insert a 20 MB `free` box after
`moov`, rebase all `stco` offsets by +20971520; a second `Range: bytes=20971520-` request
proves the mutated table was parsed) and a **persistent :8009 TLS socket** as a
user-space liveness canary. See `PROGRESS.md` "METHODOLOGY RETRACTION".

**Independent lesson from this round:** a silent beacon gap is not a crash signal either —
it was an OOM in my own harness. Confirm any fault hypothesis with a second, independent
measurement before recording it.
