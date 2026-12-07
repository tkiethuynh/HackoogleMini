#!/usr/bin/env python3
"""Drive the Pineapple custom receiver: embed a file list, launch, collect results.

Usage: tools/shaka_run.py f1_padded_garbage.mp4 f2_small_valid.mp4 ...
"""
import json, os, re, subprocess, sys, time, urllib.request, ssl

RECV = "/home/ubuntu/app/stacks/cast-receiver/receiver.html"
TPLFILE = "/home/ubuntu/ws/hermes/hackoogle/tools/receiver_tpl.html"
STACK = "/home/ubuntu/app/stacks/cast-receiver"
LOG = "/home/ubuntu/ws/hermes/hackoogle/logs/shaka_run.log"
OUT = "/home/ubuntu/ws/hermes/hackoogle/shaka_results.json"
LAUNCH = "/home/ubuntu/ws/hermes/hackoogle/tools/launch_receiver.py"

TPL = open(TPLFILE).read()

def mark(tag):
    subprocess.run(["docker","exec","cast-receiver","sh","-c",
        f'echo \'{{"run":"RUN_MARK_{tag}"}}\' >> /app/beacon.log'], check=True)

def collect(tag):
    r = subprocess.run(["docker","exec","cast-receiver","sh","-c",
        f'awk \'/RUN_MARK_{tag}/{{f=1}} f\' /app/beacon.log'],
        capture_output=True, text=True)
    ev=[]
    for line in r.stdout.splitlines():
        try: ev.append(json.loads(line))
        except Exception: pass
    return ev

def main():
    files = sys.argv[1:]
    tag = "SR%d" % int(time.time())
    # embed list
    # Patch whatever file list is currently baked in (must be idempotent).
    body = TPL
    m = re.search(r'^\s*var FILES = .*?;\s*$', body, re.M)
    if not m:
        sys.exit("could not find 'var FILES = ...' in template")
    body = body[:m.start()] + '  var FILES = %s;' % json.dumps(",".join(files)) + body[m.end():]
    if not body.strip():
        sys.exit("empty template")
    open(RECV,"w").write(body)
    print("template patched, bytes:", len(body), flush=True)
    mark(tag)
    subprocess.Popen(["/tmp/castlaunch/bin/python3", LAUNCH],
                     stdout=open(LOG,"w"), stderr=subprocess.STDOUT,
                     start_new_session=True)
    print(f"launched {tag} with {len(files)} files", flush=True)
    results=[]
    deadline = time.time() + 25*len(files) + 90
    last=-1
    while time.time() < deadline:
        time.sleep(10)
        ev = collect(tag)
        if len(ev)!=last:
            last=len(ev)
            for e in ev[-3:]:
                k=e.get("kind")
                if k in ("case_begin","case","all_done","fatal","js_error","promise_reject"):
                    print(" ", json.dumps({x:e[x] for x in e if x not in ("run","kind","t")})[:200], flush=True)
        cases=[e for e in ev if e.get("kind") in ("case","all_done","fatal","js_error","promise_reject")]
        if any(e.get("kind")=="all_done" for e in cases) or time.time()>deadline:
            break
    ev = collect(tag)
    cases=[e for e in ev if e.get("kind")=="case"]
    for e in cases: results.append({k:v for k,v in e.items() if k not in ("run","t")})
    json.dump({"tag":tag,"files":files,"cases":results,
               "errors":[{k:v for k,v in e.items() if k not in ("run","t")}
                          for e in ev if e.get("kind") in ("js_error","promise_reject","fatal")]},
              open(OUT,"w"), indent=1)
    print(f"\nwrote {OUT}  cases={len(results)}/{len(files)}")
    for r in results:
        print(f"  {r.get('name','?'):26s} {r.get('result','?'):8s} {r.get('ms',0):6d}ms {str(r.get('code',r.get('err','')))[:70]}")

if __name__=="__main__": main()
