import subprocess, time, re
def run(cmd, timeout=20):
    try:
        return subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=timeout).stdout
    except subprocess.TimeoutExpired:
        return ''
def cdp_alive():
    return 'webSocketDebuggerUrl' in run("curl -s -m 2 http://192.168.9.96:9222/json")
def launch():
    run('timeout 15 python3 work/launch_peter.py >/dev/null 2>&1')
    for _ in range(5):
        time.sleep(1)
        if cdp_alive(): return
for i in range(8):
    if not cdp_alive(): launch()
    out=run("timeout 20 node /tmp/cdp_dl_bin_events.mjs /tmp/thread_crash_small_stripped ';cd data;cp random_seed x' /data/chrome")
    completed='"state":"completed"' in out
    print('attempt',i,'completed',completed, flush=True)
    if completed:
        break
    # try to reset renderer/browser
    run("timeout 10 node /tmp/cdp_nav_events.mjs 'chrome://crash' >/dev/null 2>&1")
    time.sleep(3)
    launch()
