#!/usr/bin/env python3
"""Round 3 fuzz driver: load codec-bitstream mutations via Cast, oracle = uptime.

Runs on oracle (reaches device via Tailscale). Mutations served from mido:8086.
For each mutation:
  - cast_load2.py --url http://192.168.9.72:8086/<mutfile> --type <ctype>
  - records playerState / idleReason from the load output
  - checks eureka uptime; if uptime resets (device rebooted) -> CRASH flag, stop.
Usage: python3 fuzz3.py [--limit N] [--start ID]
"""
import json, os, re, subprocess, sys, time

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FUZZ_IP = "192.168.9.72"
PORT = 8092
DEV = "192.168.9.96"
MANIFEST = os.path.join(BASE, "corpus8", "manifest.json")

def eureka_uptime():
    try:
        import urllib.request, ssl
        ctx = ssl.create_default_context()
        ctx.check_hostname = False
        ctx.verify_mode = ssl.CERT_NONE
        r = urllib.request.urlopen(f"https://{DEV}:8443/setup/eureka_info",
                                   context=ctx, timeout=8)
        return json.load(r).get("uptime")
    except Exception:
        return None

def main():
    limit = None
    start = None
    prefix = None
    args = sys.argv[1:]
    if "--limit" in args: limit = int(args[args.index("--limit") + 1])
    if "--start" in args: start = args[args.index("--start") + 1]
    if "--prefix" in args: prefix = args[args.index("--prefix") + 1]

    man = json.load(open(MANIFEST))
    ids = sorted(man.keys())
    if prefix:
        ids = [i for i in ids if i.startswith(prefix)]
    if start:
        ids = [i for i in ids if i >= start]
    if limit:
        ids = ids[:limit]

    base_up = eureka_uptime()
    print(f"[fuzz8] baseline uptime={base_up} n={len(ids)}", flush=True)
    results = {}
    crashed_on = None
    for n, mid in enumerate(ids, 1):
        e = man[mid]
        url = f"http://{FUZZ_IP}:{PORT}/{e['file']}"
        t0 = time.time()
        try:
            p = subprocess.run([sys.executable, os.path.join(BASE, "cast_load2.py"),
                                DEV, FUZZ_IP, "--url", url, "--type", e["ctype"]],
                               capture_output=True, text=True, timeout=90)
            out = p.stdout + p.stderr
        except subprocess.TimeoutExpired as ex:
            out = (ex.stdout or b"").decode(errors="replace") if isinstance(ex.stdout, bytes) else str(ex.stdout)
            out += " TIMEOUT90"
        state = re.search(r'"playerState":\s*"(\w+)"', out)
        idle = re.search(r'"idleReason":\s*"(\w+)"', out)
        err = re.search(r'"ERROR[^"]*"', out)
        st = state.group(1) if state else "?"
        ir = idle.group(1) if idle else "-"
        time.sleep(3)
        up = eureka_uptime()
        reset = (up is not None and base_up is not None and up < base_up * 0.5) or up is None
        tag = "OK"
        if reset:
            tag = "CRASH-OR-DEAD"
        results[mid] = {"state": st, "idle": ir, "uptime": up, "tag": tag,
                        "secs": round(time.time() - t0, 1)}
        print(f"[{n}/{len(ids)}] {mid}: {st}/{ir} uptime={up} {tag}", flush=True)
        if tag != "OK":
            crashed_on = mid
            break
        base_up = up if up else base_up
    rfile = os.path.join(BASE, f"fuzz8_results{'_' + prefix if prefix else ''}.json")
    json.dump(results, open(rfile, "w"), indent=1)
    print(f"[fuzz8] done crashed_on={crashed_on} -> {rfile}", flush=True)

if __name__ == "__main__":
    main()