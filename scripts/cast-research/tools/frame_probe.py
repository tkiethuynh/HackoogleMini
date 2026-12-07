#!/usr/bin/env python3
"""Characterise the 1-byte-type + 4-byte-length binary framing on the Usonia TLS ports.
Sends small message-type candidates on a fresh connection each time, records replies,
and checks whether the 32-byte field is stable across connections (static key vs nonce)."""
import json, socket, ssl, struct, argparse, time

a=argparse.ArgumentParser(); a.add_argument("--host",default="192.168.9.96")
a.add_argument("--port",type=int,default=10101); a.add_argument("--out",default="logs/frame_probe.json")
a.add_argument("--types",default="0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,0x80")
args=a.parse_args()

def conn():
    ctx=ssl.create_default_context(); ctx.check_hostname=False; ctx.verify_mode=ssl.CERT_NONE
    ctx.set_ciphers("ALL:@SECLEVEL=0")
    s=socket.create_connection((args.host,args.port),4); s.settimeout(4)
    return ctx.wrap_socket(s)

def readframe(w, timeout=2.5):
    w.settimeout(timeout); data=b""
    try:
        while len(data)<4:
            b=w.recv(4-data.__len__())
            if not b: return data
            data+=b
        if len(data)>=5:
            ln=struct.unpack(">I",data[1:5])[0]
            while len(data) < 5+ln:
                b=w.recv(65536-len(data))
                if not b: break
                data+=b
    except socket.timeout:
        pass
    except Exception:
        pass
    return data

res={"port":args.port,"repeats":[],"bytype":{}}
# repeat probe twice to test nonce stability
for i in range(2):
    try:
        w=conn(); w.sendall(b"\x00\x00\x00\x04"); r=readframe(w)
        res["repeats"].append(r.hex()); w.close()
    except Exception as e:
        res["repeats"].append("ERR "+repr(e))
    time.sleep(0.4)

for t in args.types.split(","):
    tv=int(t,0)
    try:
        w=conn()
        for body in [b"", b"\x00"*1, b"\x00"*8, b"\x0a\x20"+b"\x00"*32]:
            msg=bytes([tv])+struct.pack(">I",len(body))+body
            w.sendall(msg)
            r=readframe(w,1.5)
            res["bytype"].setdefault(tv,{})[body.hex() or "empty"]={"len":len(r),"hex":r[:120].hex()}
            if r==b"" or (r[:1] and len(r)<5): break
        w.close()
    except Exception as e:
        res["bytype"][tv]={"err":repr(e)}
    print(tv, json.dumps(res["bytype"][tv])[:220], flush=True)
json.dump(res,open(args.out,"w"),indent=1); print("wrote",args.out)
