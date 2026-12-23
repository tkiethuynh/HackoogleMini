#!/usr/bin/env python3
"""force_restart.py — STOP then LAUNCH the receiver app unconditionally, so the
renderer JS thread is fresh even if a parked probe left receiver.html alive with
a wedged main thread. Waits until a trivial CDP eval returns."""
import sys, json, time, struct, socket, urllib.request, subprocess
sys.path.insert(0,'/home/ubuntu/ws/HackoogleMini/scripts/cast-research')
import cast_launch as cl
IP='192.168.9.96'; APP='BA43060D'; CDP='http://192.168.9.96:9222'

def cdp_url():
    try:
        with urllib.request.urlopen(CDP+'/json/list', timeout=2) as r:
            for t in json.load(r):
                if t.get('type')=='page': return t.get('url','')
    except Exception: pass
    return None

def eval_alive():
    try:
        p=subprocess.run(['node','/tmp/cdp_eval.mjs','1+1'],capture_output=True,timeout=8,text=True)
        return '2' in (p.stdout or '')
    except Exception:
        return False

def main():
    sock=cl.connect(IP)
    sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.tp.connection","sender-0","receiver-0",
        json.dumps({"type":"CONNECT","userAgent":"probe"})))
    time.sleep(0.3)
    sock.settimeout(3)
    # GET_STATUS
    sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.receiver","sender-0","receiver-0",
        json.dumps({"type":"GET_STATUS","requestId":99})))
    st=None
    end=time.time()+3
    while time.time()<end:
        try:
            h=sock.recv(4); n=struct.unpack('>I',h)[0]; body=b''
            while len(body)<n: body+=sock.recv(n-len(body))
            i=body.index(b'{'); m=json.loads(body[i:])
            if m.get('type')=='RECEIVER_STATUS': st=m; break
        except Exception: break
    apps=(st or {}).get('status',{}).get('applications',[])
    for a in apps:
        sid=a.get('sessionId')
        if sid:
            sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.receiver","sender-0","receiver-0",
                json.dumps({"type":"STOP","requestId":2,"sessionId":sid})))
            time.sleep(1.0)
    sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.receiver","sender-0","receiver-0",
        json.dumps({"type":"LAUNCH","appId":APP,"requestId":3,"language":"en-US"})))
    sock.close()
    for _ in range(24):
        time.sleep(0.5)
        u=cdp_url()
        if u and 'receiver.html' in u:
            if eval_alive():
                print('restarted+alive', u); return 0
    # fallback: one more launch cycle
    print('restart-unconfirmed url=', cdp_url()); return 1

if __name__=='__main__': sys.exit(main())
