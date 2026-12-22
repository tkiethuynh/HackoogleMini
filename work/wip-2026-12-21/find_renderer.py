import subprocess, time, json
def run(cmd, timeout=20):
    try: return subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=timeout).stdout
    except subprocess.TimeoutExpired: return ''
def cdp_alive(): return 'webSocketDebuggerUrl' in run("curl -s -m 2 http://192.168.9.96:9222/json", 3)
def list_dir(url, wait=2500):
    out=run(f"timeout 15 node /tmp/list_dir.mjs '{url}' {wait}", 16)
    try: return json.loads(out.strip().splitlines()[-1]).get('names',[])
    except Exception: return []
def pids():
    return set(int(n) for n in list_dir('file:///proc/') if n.isdigit())
b=pids()
print('before n',len(b),'max',sorted(b)[-5:])
run('timeout 20 python3 /tmp/cast_relaunch.py >/dev/null 2>&1',21)
for _ in range(8):
    time.sleep(1)
    if cdp_alive(): break
a=pids()
new=sorted(a-b)
print('after n',len(a),'new',new)
# check task counts for new pids
if new:
    out=run('timeout 30 node /tmp/cdp_taskcounts.mjs '+' '.join(map(str,new)), 35)
    print(out)
