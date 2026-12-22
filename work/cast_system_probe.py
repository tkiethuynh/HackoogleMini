#!/usr/bin/env python3
import sys, json, time, struct, socket
sys.path.insert(0,'scripts/cast-research')
import cast_launch as cl
IP='192.168.9.96'
sock=cl.connect(IP)
sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.tp.connection","sender-0","receiver-0",json.dumps({"type":"CONNECT","userAgent":"probe"})))
time.sleep(0.3)
def send(ns,payload):
    sock.sendall(cl.cast_message(ns,'sender-0','receiver-0',json.dumps(payload)))
    time.sleep(0.5)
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
for ns,payload in [
 ("urn:x-cast:com.google.cast.system",{"type":"REBOOT"}),
 ("urn:x-cast:com.google.cast.system",{"type":"reboot"}),
 ("urn:x-cast:com.google.cast.system",{"type":"GET_STATUS"}),
 ("urn:x-cast:com.google.cast.receiver",{"type":"REBOOT","requestId":1}),
]:
    print('>>>',ns,payload)
    for b in send(ns,payload):
        print('  <<',b[:400])
sock.close()
