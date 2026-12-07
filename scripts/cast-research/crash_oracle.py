#!/usr/bin/env python3
"""crash_oracle.py — drive dash_media_fuzz variants at the Mini and detect crashes.

Oracle signals per variant:
  1. uptime from eureka_info (reset => device rebooted)
  2. HTTP 8443/8008 reachability (loss => hard hang)
  3. fuzz server hit log on mido (was the payload even fetched?)

Usage: python3 crash_oracle.py [--wait N] [--variant NAME]
"""
import json, ssl, subprocess, sys, time, urllib.request

DEV = "192.168.9.96"
MIDO = "tkiethuynh@mido"
FUZZ_IP = "192.168.9.72"
VARIANTS = ["normal", "overflow_tkhd", "uninit_stsd", "zero_timescale",
            "huge_stco", "negative_stsz", "duplicate_moov", "truncated_avcc", "esds_uninit"]

ctx = ssl.create_default_context()
ctx.check_hostname = False
ctx.verify_mode = ssl.CERT_NONE

def eureka():
    try:
        with urllib.request.urlopen(f"https://{DEV}:8443/setup/eureka_info", timeout=5, context=ctx) as r:
            return json.load(r)
    except Exception as e:
        return {"error": str(e)}

def http_ok(port):
    try:
        subprocess.run(["curl", "-sk", "-o", "/dev/null", "-m", "4",
                        f"https://{DEV}:8443/setup/eureka_info" if port == 8443
                        else f"http://{DEV}:8008/setup/eureka_info"],
                       check=True, capture_output=True, timeout=6)
        return True
    except Exception:
        return False

def load_variant(v, wait, raw=False):
    if raw:
        url = f"http://{FUZZ_IP}:8085/{v}.mp4"
        ctype = "video/mp4"
    else:
        url = f"http://{FUZZ_IP}:8080/mpd/{v}.mpd"
        ctype = "application/dash+xml"
    p = subprocess.run([sys.executable, "cast_load2.py", DEV, FUZZ_IP,
                        "--url", url, "--type", ctype],
                       capture_output=True, text=True, timeout=90)
    time.sleep(wait)
    return p.stdout + p.stderr

def mido_fuzzlog(n=6):
    try:
        p = subprocess.run(["ssh", "-n", MIDO, f"tail -{n} ~/hackoogle/fuzz_hits.log 2>/dev/null; tail -{n} /tmp/rawfuzz.out 2>/dev/null; tail -{n} /tmp/fuzz.out"],
                           capture_output=True, text=True, timeout=15)
        return p.stdout.strip()
    except Exception:
        return ""

def main():
    wait = 6
    only = None
    raw = False
    for i, a in enumerate(sys.argv):
        if a == "--wait": wait = int(sys.argv[i+1])
        if a == "--variant": only = sys.argv[i+1]
        if a == "--raw": raw = True
    variants = [only] if only else VARIANTS

    base = eureka()
    base_up = base.get("uptime")
    print(f"[oracle] baseline uptime={base_up} raw={raw}", flush=True)

    for v in variants:
        print(f"\n=== variant {v} ===", flush=True)
        out = load_variant(v, wait, raw)
        tail = [l for l in out.strip().splitlines() if l.strip()][-3:]
        for l in tail: print(f"  load| {l}", flush=True)
        e = eureka()
        up = e.get("uptime")
        err = e.get("error")
        ok8443, ok8008 = http_ok(8443), http_ok(8008)
        crashed = False
        if err or not ok8443:
            crashed = True
        elif isinstance(up, (int, float)) and isinstance(base_up, (int, float)) and up < base_up:
            crashed = True
            base_up = up
        print(f"  [oracle] uptime={up} 8443={ok8443} 8008={ok8008} "
              f"{'*** CRASH/REBOOT ***' if crashed else 'alive'}", flush=True)
        if crashed:
            print(mido_fuzzlog(), flush=True)
            # wait for device to come back
            for _ in range(24):
                time.sleep(5)
                e2 = eureka()
                if "uptime" in e2:
                    print(f"  [oracle] back after {e2['uptime']}s uptime", flush=True)
                    base_up = e2["uptime"]
                    break
    print("\n[oracle] done", flush=True)

if __name__ == "__main__":
    main()