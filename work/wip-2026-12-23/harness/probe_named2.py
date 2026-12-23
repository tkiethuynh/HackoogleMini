#!/usr/bin/env python3
"""probe_named2.py <name> <js-file> — keeps polling AFTER death and captures any late output."""
import sys, time, subprocess, urllib.request
H='192.168.9.96'
def cdp():
    try:
        with urllib.request.urlopen(f'http://{H}:9222/json', timeout=2) as r: return r.status
    except Exception: return 0
def ensure():
    for _ in range(8):
        if cdp()==200: return True
        subprocess.run(['timeout','30','python3','/home/ubuntu/ws/HackoogleMini/work/ensure_receiver.py'],capture_output=True)
        time.sleep(2)
    return cdp()==200
name, jsf = sys.argv[1], sys.argv[2]
if not ensure(): print(f'[{name}] ABORT'); sys.exit(2)
t0=time.time()
p = subprocess.Popen(['node','/tmp/cdp_eval.mjs', open(jsf).read()],
                     stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
first_bad=None; last_good=0.0
while time.time()-t0 < (int(__import__('os').environ.get('OBS','60'))):
    time.sleep(0.15)
    c=cdp(); el=time.time()-t0
    if c==200: last_good=el
    elif first_bad is None: first_bad=el
    if p.poll() is not None: break
if p.poll() is None: p.kill()
out=(p.stdout.read() or b'').decode(errors='replace').strip()
print(f'[{name}] first_bad={first_bad if first_bad is not None else "never"} last_good={last_good:.2f}s out={out[:900] if out else "<empty>"}')
