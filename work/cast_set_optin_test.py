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
    time.sleep(0.4)
    sock.settimeout(1.2)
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
for t in [
 {"request_id":800,"type":"set_eureka_info","data":{"opt_in":{"stats":True}}},
 {"request_id":801,"type":"set_eureka_info","data":{"opt_in":{"crash":True,"stats":True}}},
 {"request_id":802,"type":"eureka_info","data":{}},
]:
    print('>>>',t)
    for b in send(t):
        try:
            idx=b.index(b'{'); print('  <<', b[idx:idx+400].decode('utf-8','replace'))
        except Exception: print('  <<', b[:200])
sock.close()
