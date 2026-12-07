#!/usr/bin/env python3
"""fuzz7.py - round 7: malformed HTTP RESPONSE parser probe.
Loads URLs on badhttp_server (mido:8090) that return hand-crafted malformed responses
(cl-huge, chunk smuggling, gzip bomb/corrupt, range abuse, header flood, 100-continue).
The target's HTTP client (no JS) must parse these. Oracle = eureka uptime + hang timeout.
"""
import json, os, re, subprocess, sys, time, urllib.request, ssl

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEV = "192.168.9.96"
IP = "192.168.9.72"; PORT = 8090
PATHS = ["ok","cl_long","cl_huge","cl_neg","cl_zero","chunk_bad_size","chunk_huge",
         "chunk_neg","chunk_conflict","chunk_unterminated","gzip_corrupt","gzip_bomb",
         "gzip_trunc","deflate_raw","hdr_flood","hdr_inject","bad_status","http09",
         "no_cl_close","range_overlap","range_huge","range_neg","continue_abuse",
         "slow_headers","status_404_cl"]
CT = "video/mp4"

def uptime():
    try:
        ctx = ssl.create_default_context(); ctx.check_hostname=False; ctx.verify_mode=ssl.CERT_NONE
        r = urllib.request.urlopen(f"https://{DEV}:8443/setup/eureka_info", context=ctx, timeout=8)
        return json.load(r).get("uptime")
    except Exception:
        return None

def load(path, timeout=45):
    url = f"http://{IP}:{PORT}/{path}"
    cmd = ["python3", os.path.join(BASE,"cast_load2.py"), DEV, IP,
           "--url", url, "--type", CT]
    env = dict(os.environ); env["FUZZ_IP"]=IP; env["FUZZ_PORT"]=str(PORT)
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout,
                           env=env, cwd=BASE)
        out = (r.stdout or "") + (r.stderr or "")
    except subprocess.TimeoutExpired:
        return "TIMEOUT", "driver-timeout"
    st = re.search(r"playerState['\"]?\s*[:=]\s*['\"]?(\w+)", out)
    idl = re.search(r"idleReason['\"]?\s*[:=]\s*['\"]?(\w+)", out)
    return (st.group(1) if st else "?"), (idl.group(1) if idl else "")

def main():
    res = {}
    base = uptime()
    print(f"[fuzz7] baseline uptime={base} n={len(PATHS)}", flush=True)
    for n,p in enumerate(PATHS,1):
        st, idl = load(p)
        time.sleep(2)
        up = uptime()
        dead = up is None or (base and up < base*0.5)
        hung = st == "TIMEOUT"
        res[p] = {"state":st,"idle":idl,"uptime":up,
                  "verdict":"CRASH-OR-DEAD" if dead else ("HANG" if hung else "OK")}
        print(f"[fuzz7 {n}/{len(PATHS)}] {p}: {st}/{idl} up={up} {res[p]['verdict']}", flush=True)
        if dead:
            print(f"[fuzz7] !!! CRASH at {p}", flush=True); break
        if up: base = up
        time.sleep(2)
    json.dump(res, open(os.path.join(BASE,"fuzz7_results.json"),"w"), indent=1)
    print("[fuzz7] done", flush=True)

if __name__ == "__main__": main()
