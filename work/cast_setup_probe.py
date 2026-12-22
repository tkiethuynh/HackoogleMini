#!/usr/bin/env python3
import sys, json, time, struct, socket
sys.path.insert(0,'scripts/cast-research')
import cast_launch as cl
IP='192.168.9.96'
def try_payload(sock, dest, payload):
    ns='urn:x-cast:com.google.cast.setup'
    sock.sendall(cl.cast_message(ns,'sender-0',dest,json.dumps(payload)))
    time.sleep(0.5)
    sock.settimeout(1.5)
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
sock=cl.connect(IP)
sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.tp.connection","sender-0","receiver-0",json.dumps({"type":"CONNECT","userAgent":"probe"})))
time.sleep(0.3)
for dest in ['receiver-0','*']:
  for payload in [
    {"request_id":1,"command":"get_local_authorization_token"},
    {"request_id":2,"type":"get_local_authorization_token"},
    {"request_id":3,"command":"get_local_authorization_token","data":{}},
    {"request_id":4,"command":"get_system_property","data":{"property":"ro.build.version.incremental"}},
  ]:
    print('>>>', dest, payload)
    for b in try_payload(sock,dest,payload):
        print('  <<', b[:500])
sock.close()
