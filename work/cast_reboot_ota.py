#!/usr/bin/env python3
import sys, json, time, struct, socket
sys.path.insert(0,'scripts/cast-research')
import cast_launch as cl
IP='192.168.9.96'
sock=cl.connect(IP)
sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.tp.connection","sender-0","receiver-0",json.dumps({"type":"CONNECT","userAgent":"probe"})))
time.sleep(0.3)
ns='urn:x-cast:com.google.cast.setup'
payload={"request_id":400,"type":"reboot","data":{"params":"ota foreground"}}
sock.sendall(cl.cast_message(ns,'sender-0','receiver-0',json.dumps(payload)))
time.sleep(0.5)
sock.settimeout(1.0)
try:
    while True:
        h=sock.recv(4)
        if len(h)<4: break
        n=struct.unpack('>I',h)[0]; body=b''
        while len(body)<n:
            c=sock.recv(n-len(body))
            if not c: break
            body+=c
        print(body[:500])
except Exception as e: pass
sock.close()
