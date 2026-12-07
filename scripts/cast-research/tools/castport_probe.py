#!/usr/bin/env python3
"""Probe the undocumented Cast-identity TLS ports (9000, 10001, 10101, 8443) for a
Cast-v2 protobuf speaking interface. Frames are length-prefixed protobuf, same shape as
urn:x-cast: receiver traffic. We only send connect/heartbeat-style frames and record replies.
Read-only: no command payloads beyond protocol discovery frames."""
import json, socket, ssl, struct, argparse, time, sys
p=argparse.ArgumentParser(); p.add_argument("--host",default="192.168.9.96")
p.add_argument("--ports",default="9000,10001,8443,10101,8009")
p.add_argument("--out",default="logs/castport_probe.json")
a=p.parse_args()

def varint(n):
    o=[]
    while n>0x7f: o.append((n&0x7f)|0x80); n>>=7
    o.append(n); return bytes(o)
def f(num,wire,data):
    tag=varint((num<<3)|wire)
    if wire==2: return tag+varint(len(data))+data
    return tag+varint(data)
def cast_msg(ns,src,dst,payload=b""):
    pb=(f(1,0,0)+f(2,2,src.encode())+f(3,2,dst.encode())+f(4,2,ns.encode())
        +f(5,0,0)+f(6,2,payload if isinstance(payload,bytes) else payload.encode()))
    return struct.pack(">I",len(pb))+pb

def conn(host,port):
    ctx=ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT); ctx.check_hostname=False
    ctx.verify_mode=ssl.CERT_NONE; ctx.set_ciphers("ALL:@SECLEVEL=0")
    s=socket.create_connection((host,port),5); s.settimeout(5)
    return ctx.wrap_socket(s,server_hostname=host)

def recvfr(w,to=3.0):
    w.settimeout(to); h=b""
    try:
        while len(h)<4:
            b=w.recv(4-len(h))
            if not b: return None
            h+=b
        n=struct.unpack(">I",h)[0]
        if n> (1<<20): return {"weird_len":n}
        body=b""
        while len(body)<n:
            c=w.recv(n-len(body))
            if not c: break
            body+=c
        return body
    except socket.timeout: return None
    except Exception as e: return {"err":repr(e)}

res={}
for pt in [int(x) for x in a.ports.split(",")]:
    probes={
      "tp.connection.connect": cast_msg("urn:x-cast:tp.connection","sender-0","receiver-0",
          json.dumps({"type":"CONNECT","requestId":0,"clientInfo":{}}).encode()),
      "tp.heartbeat": cast_msg("urn:x-cast:tp.heartbeat","sender-0","receiver-0",
          json.dumps({"type":"PING","requestId":0}).encode()),
      "receiver.connect": cast_msg("urn:x-cast:cast.receiver","sender-0","receiver-0",
          json.dumps({"type":"CONNECT","requestId":0}).encode()),
      "raw_proto": b"\x00\x00\x00\x01\x02",
    }
    for name,msg in probes.items():
        key=f"{pt}:{name}"; rec={}
        try:
            w=conn(a.host,pt)
            rec["tls"]=(w.version(),w.cipher()[0])
            w.sendall(msg)
            r=recvfr(w,3.0)
            if r is None: rec["reply"]=None
            elif isinstance(r,dict): rec["reply"]=r
            else:
                rec["reply_len"]=len(r); rec["reply_hex"]=r[:200].hex()
                try: rec["reply_txt"]=r.decode("utf8","replace")[:300]
                except Exception: pass
            w.close()
        except Exception as e:
            rec["err"]=repr(e)
        res[key]=rec
        print(key, json.dumps(rec)[:220], flush=True)
json.dump(res,open(a.out,"w"),indent=1); print("wrote",a.out)
