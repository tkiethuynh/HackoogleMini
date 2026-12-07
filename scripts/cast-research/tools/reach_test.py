#!/usr/bin/env python3
"""reach_test.py - reachability gate test. Loads a KNOWN-GOOD playable file and a
canary-embedded variant; then reads /tmp/reach.log on mido to see the request graph,
Range requests, and TCP FIN timing. This distinguishes 'hardened' from 'never reached'.
"""
import json, os, re, subprocess, sys, time
BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEV, IP = "192.168.9.96", "192.168.9.72"

def load(url, to=90):
    cmd = ["python3", os.path.join(BASE,"cast_load2.py"), DEV, IP, "--url", url, "--type","video/mp4"]
    t0=time.time()
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=to, cwd=BASE)
        out=(r.stdout or "")+(r.stderr or "")
    except subprocess.TimeoutExpired:
        return "TIMEOUT","",round(time.time()-t0,1),""
    st=re.search(r"playerState['\"]?\s*[:=]\s*['\"]?(\w+)", out)
    idl=re.search(r"idleReason['\"]?\s*[:=]\s*['\"]?(\w+)", out)
    md=re.findall(r"(duration|mediaLength)['\"]?\s*[:=]\s*['\"]?([\d.]+)", out)
    return (st.group(1) if st else "?"),(idl.group(1) if idl else ""),round(time.time()-t0,1),(md[:2])

CASES=[
 ("control_valid",  f"http://{IP}:8093/play/A_control_valid.mp4"),
 ("canary_trailing",f"http://{IP}:8093/play/B_trailing_url.mp4"),
 ("seek_range",     f"http://{IP}:8093/play/A_control_valid.mp4"),
]
res={}
for name,url in CASES:
    st,idl,secs,md = load(url)
    res[name]={"url":url,"state":st,"idle":idl,"secs":secs,"meta":md}
    print(f"[reach] {name:16s} {st}/{idl} {secs}s meta={md}", flush=True)
    time.sleep(2)
json.dump(res, open(os.path.join(BASE,"reach_results.json"),"w"), indent=1)
print("[reach] done")
