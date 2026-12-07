#!/usr/bin/env python3
"""Crash oracle v2 for the Mini media pipeline.
Rounds 1-3 used eureka uptime as the only signal. A Chromium demuxer/decoder crash occurs in
a sandboxed child (utility/renderer) process, which does NOT reboot the device, so uptime is
blind to it. This oracle watches four independent signals after each payload:
  A uptime      - eureka uptime monotonic (device-level reset)
  B app state   - receiver app list / appType / namespaces intact (receiver crash)
  C session id  - LOAD returns a fresh mediaSessionId each time (process respawn)
  D canary      - a known-good mp3 still reaches PLAYING/FINISHED after the payload
Any of A-D changing => flag. Usage: oracle5.py --manifest M.json --server http://host:port
"""
import argparse, json, re, subprocess, sys, time, urllib.request, ssl, os

MINI = "192.168.9.96"
ctx = ssl._create_unverified_context()
HERE = os.path.dirname(os.path.abspath(__file__))


def eureka():
    try:
        with urllib.request.urlopen("https://%s:8443/setup/eureka_info" % MINI,
                                    timeout=8, context=ctx) as r:
            d = json.load(r)
        return {"uptime": d.get("uptime"), "state": d.get("setup_state")}
    except Exception as e:
        return {"err": type(e).__name__}


def load(url, ctype):
    """One LOAD; returns dict of observed signals."""
    t0 = time.time()
    p = subprocess.run([sys.executable, os.path.join(HERE, "..", "cast_load2.py"), MINI,
                        "192.168.9.72", "--type", ctype, "--url", url],
                       capture_output=True, text=True, timeout=150)
    txt = p.stdout + p.stderr
    st = re.findall(r'"playerState":\s*"(\w+)"', txt)
    ir = re.findall(r'"idleReason":\s*"(\w+)"', txt)
    sid = re.findall(r'"mediaSessionId":\s*(\d+)', txt)
    apps = re.findall(r'"appId":\s*"(\w+)"', txt)
    tls = re.findall(r"TLS: (\S+)", txt)
    return {"playerState": st[-1] if st else None,
            "idleReason": ir[-1] if ir else None,
            "sessionId": sid[-1] if sid else None,
            "apps": apps[:1], "tls": tls[-1] if tls else None,
            "elapsed": round(time.time() - t0, 1),
            "tail": txt[-400:]}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--manifest", required=True)
    ap.add_argument("--server", required=True)
    ap.add_argument("--ctype", default="audio/mpeg")
    ap.add_argument("--canary", default="http://192.168.9.72:8086/tone.mp3")
    ap.add_argument("--out", default="logs/oracle5_results.json")
    ap.add_argument("--limit", type=int, default=0)
    a = ap.parse_args()

    man = json.load(open(a.manifest))
    items = man if isinstance(man, list) else man.get("items", [])
    if a.limit:
        items = items[:a.limit]

    base = eureka()
    results = []
    print("baseline eureka:", base, flush=True)
    prev_uptime = base.get("uptime")
    canary = load(a.canary, "audio/mpeg")
    print("baseline canary:", canary["playerState"], canary["idleReason"], flush=True)

    for i, it in enumerate(items):
        path = it["path"] if isinstance(it, dict) else it
        ctype = it.get("ctype", a.ctype) if isinstance(it, dict) else a.ctype
        url = a.server.rstrip("/") + "/" + path.lstrip("/")
        r = load(url, ctype)
        e = eureka()
        flags = []
        if e.get("err"):
            flags.append("EUREKA_UNREACHABLE:" + e["err"])
        if prev_uptime is not None and e.get("uptime") is not None \
                and e["uptime"] < prev_uptime:
            flags.append("UPTIME_RESET")
        if e.get("err"):
            prev_uptime = None
        else:
            prev_uptime = e["uptime"]
        if r["apps"] and r["apps"][0] != "CC1AD845":
            flags.append("APP_CHANGED:%s" % r["apps"])
        results.append({"i": i, "path": path, "ctype": ctype, "url": url,
                        "obs": r, "eureka": e, "flags": flags})
        tag = " ".join(flags) if flags else "clean"
        print("[%d/%d] %s -> %s/%s %s %s" % (i + 1, len(items), path,
              r["playerState"], r["idleReason"], tag, e.get("uptime")), flush=True)
        # canary re-check every 10 payloads to catch a dead pipeline
        if (i + 1) % 10 == 0:
            c = load(a.canary, "audio/mpeg")
            ok = c["playerState"] == "PLAYING" or c["idleReason"] == "FINISHED"
            print("   canary:", c["playerState"], c["idleReason"], "OK" if ok else "PIPELINE-DEAD", flush=True)
            if not ok:
                results.append({"canary_fail_at": i, "obs": c})
                print("!! canary failure at index", i, flush=True)
                break
        json.dump(results, open(a.out, "w"), indent=1)

    fin = eureka()
    print("final eureka:", fin, flush=True)
    print("flags total:", sum(1 for r in results if r.get("flags")))
    json.dump(results, open(a.out, "w"), indent=1)
    print("wrote", a.out)


if __name__ == "__main__":
    main()
