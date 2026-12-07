#!/usr/bin/env python3
"""Characterise the oversized-response behaviour on :8009.
Send a GET_STATUS with the requestId padded to increasing sizes; record the exact response
length. If length == input + constant, it is a reflection. Then test whether the reflected
bytes differ between connections (i.e. contain non-deterministic memory) which would indicate
an information leak rather than pure echo.
"""
import socket, ssl, struct, json, hashlib, time
DEV="192.168.9.96"
def _v(n):
    o=[]
    while n>0x7f: o.append((n&0x7f)|0x80); n>>=7
    o.append(n); return bytes(o)
def _f(num,wire,data):
    t=_v((num<<3)|wire)
    if wire==2: return t+_v(len(data))+data
    return t+_v(data)
def msg(ns,src,dst,payload,srcs=None):
    pb=_f(1,0,0)+_f(2,2,(srcs or src).encode())+_f(3,2,dst.encode())+_f(4,2,ns.encode())+_f(5,0,0)+_f(6,2,payload.encode())
    return struct.pack(">I",len(pb))+pb
def conn():
    ctx=ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT); ctx.check_hostname=False; ctx.verify_mode=ssl.CERT_NONE
    ctx.set_ciphers("ALL:@SECLEVEL=0")
    try: ctx.options|=ssl.OP_LEGACY_SERVER_CONNECT
    except AttributeError: pass
    s=socket.create_connection((DEV,8009),timeout=10); return ctx.wrap_socket(s,server_hostname=DEV)
def rd(s,t=4):
    s.settimeout(t); b=b""
    try:
        while len(b)<4:
            c=s.recv(4-len(b))
            if not c: return None
            b+=c
        n=struct.unpack(">I",b)[0]
        while len(b)<4+n:
            c=s.recv(4+n-len(b))
            if not c: break
            b+=c
        return b
    except socket.timeout: return b
    except Exception: return b
rows=[]
for size in (16, 64, 256, 1024, 4096, 16384):
    # pad the requestId string so the frame grows
    rid="R"*size
    payload=json.dumps({"type":"GET_STATUS","requestId":rid})
    s=conn(); s.sendall(msg("urn:x-cast:com.google.cast.receiver","sender-0","receiver-0",payload))
    r=rd(s)
    try: s.close()
    except Exception: pass
    if r is None: print(f"size={size:6d} no response"); continue
    frames=[]
    off=0
    while off+4<=len(r):
        n=struct.unpack(">I",r[off:off+4])[0]
        if n<4 or off+4+n>len(r): break
        frames.append(r[off+4:off+4+n]); off+=4+n
    total=sum(len(f) for f in frames)
    # does the response contain the padding?
    hit = b"R"*min(size,64) in r
    rows.append({"pad":size,"resp_bytes":len(r),"frames":len(frames),"reflects_pad":hit})
    print(f"pad={size:6d} resp={len(r):6d} frames={len(frames)} reflects_pad={hit}", flush=True)
    time.sleep(0.4)
# determinism across 5 connections with identical input
hashes=[]
for i in range(5):
    payload=json.dumps({"type":"GET_STATUS","requestId":"R"*16384})
    s=conn(); s.sendall(msg("urn:x-cast:com.google.cast.receiver","sender-0","receiver-0",payload))
    r=rd(s); s.close()
    if r: hashes.append(hashlib.sha256(r).hexdigest()[:16])
    time.sleep(0.3)
print("determinism:", set(hashes) if hashes else "none", f"unique={len(set(hashes))}/{len(hashes)}")
json.dump({"sizes":rows,"determinism":hashes}, open("echo_probe.json","w"), indent=1)
