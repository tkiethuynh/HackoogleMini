#!/usr/bin/env python3
"""Reachability + fault oracle that does NOT depend on timing.
For each payload:
  * wrap the file in the 20MB free-gap layout (stco rebased) so a successful deep
    parse FORCES a second HTTP GET at Range: bytes=<gap>-
  * capture the device's request graph from mido's /tmp/range.log
  * hold a persistent control socket to the device as a user-space crash canary
Emits tools/../req_results.json
"""
import json, os, re, socket, ssl, subprocess, sys, time, urllib.request
BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEV = "192.168.9.96"; MIDO = "tkiethuynh@mido"; PORT = 8094; SUB = "/play/"
GAP = 20 * 1024 * 1024
RES = os.path.join(BASE, "req_results.json")

def uptime():
    ctx = ssl.create_default_context(); ctx.check_hostname=False; ctx.verify_mode=ssl.CERT_NONE
    ctx.set_ciphers("DEFAULT@SECLEVEL=0")
    try:
        with urllib.request.urlopen(f"https://{DEV}:8443/setup/eureka_info", timeout=15, context=ctx) as r:
            return json.load(r).get("uptime")
    except Exception as e:
        return f"ERR:{e}"

def remote_log():
    out = subprocess.run(["ssh","-o","BatchMode=yes",MIDO,"cat /tmp/range.log"],
                         capture_output=True, text=True, timeout=30).stdout
    ev=[]
    for l in out.splitlines():
        try: ev.append(json.loads(l))
        except Exception: pass
    return ev

def canary_open():
    """persistent TLS socket to the control port; returns (sock, ctx) or None"""
    try:
        ctx = ssl.create_default_context(); ctx.check_hostname=False; ctx.verify_mode=ssl.CERT_NONE
        ctx.set_ciphers("DEFAULT@SECLEVEL=0")
        s = socket.create_connection((DEV, 8009), timeout=8)
        return ctx.wrap_socket(s, server_hostname=DEV)
    except Exception as e:
        return None

def canary_alive(c):
    if c is None: return "n/a"
    try:
        c.settimeout(2); c.send(b"\x00\x00\x00\x00"); return "OPEN"
    except Exception as e:
        return f"CLOSED({type(e).__name__})"
    finally:
        try: c.close()
        except Exception: pass

def run(name):
    url = f"http://192.168.9.72:{PORT}{SUB}{name}"
    c = canary_open()
    u0 = uptime()
    p = subprocess.run([sys.executable, os.path.join(BASE,"cast_load2.py"), DEV, "192.168.9.72",
                        "--url", url, "--type", "video/mp4"],
                       capture_output=True, text=True, timeout=180)
    out = p.stdout + p.stderr
    time.sleep(2)
    u1 = uptime()
    graph = [(e["t"], e.get("path","").replace(SUB,""), e.get("rng")) for e in remote_log()
             if e.get("ev") in ("req","resp") and name in e.get("path","")]
    ranges = [g[2] for g in graph if g[2]]
    deep = any("20971520" in (r or "") for r in ranges)
    st = re.search(r"playerState\D+(\w+)", out); idl = re.search(r"idleReason\D+(\w+)", out)
    r = {"name": name, "uptime0": u0, "uptime1": u1,
         "state": st.group(1) if st else None, "idle": idl.group(1) if idl else None,
         "nreq": len(graph), "ranges": ranges, "deep_reach": deep,
         "canary": canary_alive(c),
         "crash": (u1 is None) or (isinstance(u0,float) and isinstance(u1,float) and u1 < u0*0.5)}
    print(f"[req] {name:34s} deep={deep!s:5s} nreq={len(graph)} ranges={ranges} "
          f"{r['state']}/{r['idle']} canary={r['canary']} up={u1}", flush=True)
    return r

if __name__ == "__main__":
    names = sys.argv[1:] or ["A_control_valid.mp4"]
    prev = {}
    if os.path.exists(RES):
        try: prev = {r["name"]: r for r in json.load(open(RES))}
        except Exception: prev = {}
    rows=[]
    for n in names:
        try: rows.append(run(n))
        except Exception as e:
            rows.append({"name":n,"error":str(e)}); print(f"[req] {n} ERROR {e}", flush=True)
        time.sleep(2)
    prev.update({r["name"]: r for r in rows})
    json.dump(list(prev.values()), open(RES,"w"), indent=1)
