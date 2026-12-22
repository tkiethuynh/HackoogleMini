#!/usr/bin/env python3
import sys, json, time, struct, socket
sys.path.insert(0,'scripts/cast-research')
import cast_launch as cl
IP='192.168.9.96'
def cast_bin_message(ns, src, dst, payload):
    pb = (cl._field(1,0,0) + cl._field(2,2,src.encode()) + cl._field(3,2,dst.encode())
          + cl._field(4,2,ns.encode()) + cl._field(5,0,1) + cl._field(7,2,payload))
    return struct.pack(">I", len(pb)) + pb
sock=cl.connect(IP)
sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.tp.connection","sender-0","receiver-0",json.dumps({"type":"CONNECT","userAgent":"probe"})))
time.sleep(0.3)
sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.receiver","sender-0","receiver-0",json.dumps({"type":"GET_STATUS","requestId":1})))
time.sleep(0.5)
sock.settimeout(1.0); tid=None; appid=None
while True:
    try:
        h=sock.recv(4)
        if len(h)<4: break
        n=struct.unpack('>I',h)[0]; body=b''
        while len(body)<n:
            c=sock.recv(n-len(body))
            if not c: break
            body+=c
        if b'RECEIVER_STATUS' in body:
            i=body.index(b'{'); m=json.loads(body[i:])
            apps=m.get('status',{}).get('applications',[])
            if apps: tid=apps[0].get('transportId'); appid=apps[0].get('appId')
    except socket.timeout: break
print('app',appid,'transportId',tid)
if tid:
    sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.tp.connection","sender-0",tid,json.dumps({"type":"CONNECT","userAgent":"probe"})))
    time.sleep(0.2)
def send(dst, payload, label):
    ns='urn:x-cast:com.google.cast.localauth'
    sock.sendall(cast_bin_message(ns,'sender-0',dst,payload))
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
    print('>>>',dst,label,payload.hex())
    for b in out: print('  <<', b[:500])
for dst in [d for d in ['receiver-0',tid] if d]:
    for label,payload in [('empty',b''),('f1=1',b'\x08\x01'),('f1=0',b'\x08\x00'),('f2=empty',b'\x12\x00'),('f1=1 f2=empty',b'\x08\x01\x12\x00'),('f1=2',b'\x08\x02'),('f1=1 f2=1',b'\x08\x01\x12\x01\x01')]:
        send(dst,payload,label)
sock.close()
