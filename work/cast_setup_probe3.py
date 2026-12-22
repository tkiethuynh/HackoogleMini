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
    time.sleep(0.3)
    sock.settimeout(0.8)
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
 {"request_id":200,"type":"set_system_property","data":{"key":"persist.test","value":"1"}},
 {"request_id":201,"type":"set_system_property","data":{"name":"persist.test","value":"1"}},
 {"request_id":202,"type":"set_eureka_info","data":{"name":"Peter"}},
 {"request_id":203,"type":"set_temporary_update","data":{}},
 {"request_id":204,"type":"play_sound","data":{}},
 {"request_id":205,"type":"suspend_cast","data":{}},
 {"request_id":206,"type":"resume_cast","data":{}},
 {"request_id":207,"type":"set_network","data":{}},
 {"request_id":208,"type":"set_network_ssid","data":{}},
 {"request_id":209,"type":"accept_tos","data":{}},
]
for t in tests:
    print('>>>',t)
    for b in send(t):
        try:
            idx=b.index(b'{'); print('  <<', b[idx:idx+400].decode('utf-8','replace'))
        except Exception: print('  <<', b[:200])
sock.close()
