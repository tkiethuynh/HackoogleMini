#!/usr/bin/env python3
import sys, json, time, struct, socket, ssl, urllib.request
sys.path.insert(0,'scripts/cast-research')
import cast_launch as cl
IP='192.168.9.96'; APP='BA43060D'; CDP='http://192.168.9.96:9222'

def cdp_page_url():
    try:
        with urllib.request.urlopen(CDP+'/json/list', timeout=2) as r:
            ts=json.load(r)
        for t in ts:
            if t.get('type')=='page': return t.get('url','')
    except Exception: pass
    return None

def cast_connect():
    sock=cl.connect(IP)
    sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.tp.connection","sender-0","receiver-0",json.dumps({"type":"CONNECT","userAgent":"probe"})))
    time.sleep(0.3)
    return sock

def read_msgs(sock, timeout=3):
    out=[]; sock.settimeout(timeout); end=time.time()+timeout
    while time.time()<end:
        try:
            h=sock.recv(4)
            if len(h)<4: break
            n=struct.unpack('>I',h)[0]; body=b''
            while len(body)<n:
                c=sock.recv(n-len(body))
                if not c: break
                body+=c
            out.append(body)
        except socket.timeout: break
    return out

def status(sock):
    sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.receiver","sender-0","receiver-0",json.dumps({"type":"GET_STATUS","requestId":99})))
    for b in read_msgs(sock, 2):
        try:
            i=b.index(b'{'); m=json.loads(b[i:])
            if m.get('type')=='RECEIVER_STATUS': return m
        except Exception: pass
    return None

def main():
    url=cdp_page_url()
    if url and 'receiver.html' in url:
        print('already', url); return 0
    sock=cast_connect()
    st=status(sock)
    apps=(st or {}).get('status',{}).get('applications',[])
    for a in apps:
        sid=a.get('sessionId')
        if sid:
            sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.receiver","sender-0","receiver-0",json.dumps({"type":"STOP","requestId":2,"sessionId":sid})))
            time.sleep(0.8)
    sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.receiver","sender-0","receiver-0",json.dumps({"type":"LAUNCH","appId":APP,"requestId":3,"language":"en-US"})))
    sock.close()
    for _ in range(20):
        time.sleep(0.5)
        url=cdp_page_url()
        if url and 'receiver.html' in url:
            print('launched', url); return 0
    print('failed cdp url=', cdp_page_url()); return 1

if __name__=='__main__': sys.exit(main())
