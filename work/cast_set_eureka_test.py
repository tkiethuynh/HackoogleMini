#!/usr/bin/env python3
import sys, json, time, struct, socket
sys.path.insert(0,'scripts/cast-research')
import cast_launch as cl
IP='192.168.9.96'
sock=cl.connect(IP)
sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.tp.connection","sender-0","receiver-0",json.dumps({"type":"CONNECT","userAgent":"probe"})))
time.sleep(0.3)
ns='urn:x-cast:com.google.cast.setup'
def send(payload):
    sock.sendall(cl.cast_message(ns,'sender-0','receiver-0',json.dumps(payload)))
    time.sleep(0.3)
    sock.settimeout(1.0)
    out=[]
    while True:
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
tests=[
 {"request_id":600,"type":"set_eureka_info","data":{"local_authorization_token_enabled":False}},
 {"request_id":601,"type":"set_eureka_info","data":{"local-authorization-token-enabled":False}},
 {"request_id":602,"type":"set_eureka_info","data":{"name":"Peter"}},
 {"request_id":603,"type":"eureka_info","data":{}},
]
for t in tests:
    print('>>>',t)
    for b in send(t):
        try:
            idx=b.index(b'{'); print('  <<', b[idx:idx+600].decode('utf-8','replace'))
        except Exception: print('  <<', b[:200])
sock.close()
