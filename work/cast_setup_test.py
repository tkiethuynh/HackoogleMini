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
 {"request_id":300,"type":"set_system_property","data":{"key":"persist.test","value":"1"}},
 {"request_id":301,"type":"set_system_property","data":{"name":"persist.test","value":"1"}},
 {"request_id":302,"type":"set_system_property","data":{"property":"persist.test","value":"1"}},
 {"request_id":303,"type":"set_temporary_update","data":{}},
 {"request_id":304,"type":"set_temporary_update","data":{"url":"https://example.com/ota.zip"}},
 {"request_id":305,"type":"set_eureka_info","data":{"name":"Peter"}},
 {"request_id":306,"type":"get_system_property","data":{"key":"ro.build.version.incremental"}},
 {"request_id":307,"type":"get_system_property","data":{"name":"ro.build.version.incremental"}},
]
for t in tests:
    print('>>>',t)
    for b in send(t):
        try:
            idx=b.index(b'{'); print('  <<', b[idx:idx+400].decode('utf-8','replace'))
        except Exception: print('  <<', b[:200])
sock.close()
