#!/usr/bin/env python3
"""fin_oracle.py - differential reachability oracle.
Measurement: TCP FIN arrival time after the response, recorded by reach_server.py.
Hypothesis (from agy technique 5): app-level playerState is padded to a ~40s watchdog and is
useless as an oracle, but kernel-level socket close timing reveals whether the demuxer actually
consumed bytes. Fast FIN  => rejected at an outer gate (probe/type/size) before read_header().
Slower/later FIN or a second Range request => the demuxer ran.
Loads each file once, then reads the reach log to classify.
"""
import json, os, re, subprocess, sys, time
BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEV, IP, PORT = "192.168.9.96", "192.168.9.72", 8093

def load(fn, to=90):
    url = f"http://{IP}:{PORT}/play/{fn}"
    cmd = ["python3", os.path.join(BASE,"cast_load2.py"), DEV, IP, "--url", url, "--type","video/mp4"]
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=to, cwd=BASE)
        out=(r.stdout or "")+(r.stderr or "")
    except subprocess.TimeoutExpired: out="TIMEOUT"
    st=re.search(r"playerState['\"]?\s*[:=]\s*['\"]?(\w+)", out)
    idl=re.search(r"idleReason['\"]?\s*[:=]\s*['\"]?(\w+)", out)
    return (st.group(1) if st else "?"), (idl.group(1) if idl else "")

FILES = sys.argv[1:] or [
 "A_control_valid.mp4", "B_trailing_url.mp4",
]
res={}
for fn in FILES:
    st,idl = load(fn)
    res[fn]={"state":st,"idle":idl}
    print(f"[fin] {fn:28s} {st}/{idl}", flush=True)
    time.sleep(1)
json.dump(res, open(os.path.join(BASE,"fin_oracle_results.json"),"w"), indent=1)
