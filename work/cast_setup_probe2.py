#!/usr/bin/env python3
import sys, json, time, struct, socket
sys.path.insert(0,'scripts/cast-research')
import cast_launch as cl
IP='192.168.9.96'
sock=cl.connect(IP)
sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.tp.connection","sender-0","receiver-0",json.dumps({"type":"CONNECT","userAgent":"probe"})))
time.sleep(0.3)
def send(payload):
    ns='urn:x-cast:com.google.cast.setup'
    sock.sendall(cl.cast_message(ns,'sender-0','receiver-0',json.dumps(payload)))
    time.sleep(0.4)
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
 {"request_id":10,"type":"get_local_authorization_token","data":{}},
 {"request_id":11,"type":"get_local_authorization_token","data":None},
 {"request_id":12,"type":"eureka_info","data":{}},
 {"request_id":13,"type":"get_system_property","data":{"property":"ro.build.version.incremental"}},
 {"request_id":14,"type":"get_system_property","data":{"name":"ro.build.version.incremental"}},
 {"request_id":15,"type":"get_app_device_id","data":{}},
 {"request_id":16,"type":"reboot","data":{"params":"now"}},
]
for t in tests:
    print('>>>',t)
    for b in send(t):
        print('  <<', b[:600])
sock.close()
