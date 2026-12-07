#!/usr/bin/env python3
"""proto_fuzz.py - Cast v2 (TCP 8009, TLS) + mDNS (UDP 5353) parser robustness.

Rationale: these two are the only pre-auth, no-JS, LAN-reachable NATIVE parsers on
the Mini that public research has not documented a crash for. We test how the
device's protobuf/Cast frame layer and mDNS responder handle malformed input,
using device liveness (eureka uptime) as the crash oracle.
Read-only in intent: malformed-length and malformed-field frames only.
"""
import argparse, json, os, random, socket, ssl, struct, time, urllib.request

a = argparse.ArgumentParser()
a.add_argument("--host", default="192.168.9.96")
a.add_argument("--mdns-host", default="192.168.9.96")
a.add_argument("--rounds", type=int, default=40)
a.add_argument("--seed", type=int, default=1337)
a.add_argument("--out", default="logs/proto_fuzz.json")
args = a.parse_args()
rnd = random.Random(args.seed)

def uptime():
    try:
        ctx = ssl.create_default_context(); ctx.check_hostname=False; ctx.verify_mode=ssl.CERT_NONE
        r = urllib.request.urlopen(f"https://{args.host}:8443/setup/eureka_info",
                                   context=ctx, timeout=8)
        return json.load(r).get("uptime")
    except Exception:
        return None

# ---------- Cast v2 helpers ----------
def varint(n):
    o=bytearray()
    while n>0x7f: o.append((n&0x7f)|0x80); n>>=7
    o.append(n); return bytes(o)
def field(num, wire, data):
    """Encode one protobuf field. wire 2 = raw bytes appended; other wire types
    treat data as bytes (int or raw) appended verbatim."""
    if isinstance(data,str): data=data.encode("utf-8","surrogateescape")
    tag=varint((num<<3)|wire)
    if wire==2:
        if isinstance(data,int): data=bytes([data])
        return tag+varint(len(data))+data
    if isinstance(data,int): return tag+varint(data)
    # raw bytes (used for wire types 1/5/etc) - encode length as varint of int if 1 byte
    if len(data)==1: return tag+varint(data[0])
    return tag+data
def cast_frame(pb):
    return struct.pack(">I", len(pb))+pb

def connect(timeout=6):
    ctx=ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
    ctx.check_hostname=False; ctx.verify_mode=ssl.CERT_NONE
    ctx.set_ciphers("ALL:@SECLEVEL=0")
    s=socket.create_connection((args.host,8009),timeout)
    w=ctx.wrap_socket(s)
    w.settimeout(timeout)
    return w

def drain(w, t=1.2):
    w.settimeout(t); buf=b""
    try:
        while len(buf)<65536:
            d=w.recv(65536)
            if not d: break
            buf+=d
    except Exception: pass
    return buf

def parse_frames(raw):
    out=[]; i=0
    while i+4<=len(raw):
        n=struct.unpack_from(">I",raw,i)[0]
        if n==0 or n>1<<24: break
        out.append((n, raw[i+4:i+4+min(n,256)].hex()))
        i+=4+n
    return out

# ---------- malformed Cast frames ----------
def cases():
    yield ("valid_connect", cast_frame(
        field(1,0,0)+field(2,2,"client-src")+field(3,2,"receiver-0")
        +field(4,2,"tp.connection")+field(5,0,0)+field(6,2,"")))
    # length prefix lies (too big / too small)
    pb = field(1,0,0)+field(2,2,"x")+field(3,2,"receiver-0")+field(4,2,"tp.connection")+field(5,0,0)
    yield ("len_prefix_huge", struct.pack(">I",0x7fffffff)+pb)
    yield ("len_prefix_small", struct.pack(">I",1)+pb)
    yield ("len_prefix_zero", struct.pack(">I",0))
    yield ("len_prefix_max_minus1", struct.pack(">I",(1<<24)-2)+pb)
    # protobuf field-number / wire-type abuse
    yield ("fieldnum0", cast_frame(field(0,0,0)))
    yield ("fieldnum_max", cast_frame(field(0x1fffffff,0,0)))
    yield ("wiretype_bad", cast_frame(b"\x0f\x07\x01\x02"))   # wire types 3..7 invalid
    yield ("wiretype5_32bit", cast_frame(field(1,5,b"\x00\x00\x00\x01")))
    yield ("wiretype6_64bit", cast_frame(field(1,6,b"\x00\x00\x00\x00\x00\x00\x00\x01")))
    yield ("wiretype7", cast_frame(field(1,7,b"\x00")))
    # varint abuse
    yield ("varint_10bytes", cast_frame(varint(1<<64)+b"\x10\x01"))
    yield ("varint_overrun", cast_frame(b"\xff"*40+b"\x10\x01"))
    yield ("varint_empty", cast_frame(b""))
    # deeply nested length-delimited (protobuf depth bomb)
    depth=0; payload=b""
    inner=b"\x00"
    for _ in range(64): inner = b"\x0a"+varint(len(inner))+inner
    yield ("nested_depth64", cast_frame(field(6,2,inner)))
    inner=b"\x00"
    for _ in range(256): inner = b"\x0a"+varint(len(inner))+inner
    yield ("nested_depth256", cast_frame(field(6,2,inner)))
    # huge declared string length inside protobuf
    yield ("strlen_huge", cast_frame(field(6,2,b"A"*16)+b"\x32"+varint(0x7fffffff)))
    # namespace string abuse
    for ns in ["tp.connection"*500, "\x00"*100, "a"*8192, "\xc3\x28"]:
        yield ("ns_"+str(abs(hash(ns))%99999), cast_frame(
            field(1,0,0)+field(2,2,"s")+field(3,2,"receiver-0")+field(4,2,ns)+field(5,0,0)+field(6,2,"")))
    # source/destination overflow
    yield ("src_huge", cast_frame(field(1,0,0)+field(2,2,"s"*16384)+field(3,2,"receiver-0")+field(4,2,"tp.connection")+field(5,0,0)))
    # sequence-number abuse (field 7 varint)
    yield ("seq_max", cast_frame(field(1,0,0)+field(2,2,"s")+field(3,2,"receiver-0")+field(4,2,"tp.connection")+field(5,0,0)+field(7,0,(1<<64)-1)))
    yield ("seq_neg", cast_frame(field(1,0,0)+field(2,2,"s")+field(3,2,"receiver-0")+field(4,2,"tp.connection")+field(5,0,0)+field(7,0,1)))

def run_cast(rounds):
    res={}
    base=uptime()
    print(f"[cast] baseline uptime={base}", flush=True)
    ids=[c[0] for c in cases()]
    for n,mid in enumerate(ids,1):
        payload = cases_dict[mid]
        rec={}
        try:
            w=connect()
            w.sendall(payload)
            time.sleep(0.4)
            raw=drain(w)
            rec["resp_bytes"]=len(raw); rec["frames"]=parse_frames(raw)[:3]
            w.close()
        except Exception as e:
            rec["err"]=f"{type(e).__name__}: {e}"
        time.sleep(0.3)
        up=uptime()
        rec["uptime"]=up
        dead = up is None or (base and up < base*0.5)
        rec["verdict"]="CRASH-OR-DEAD" if dead else "OK"
        res[mid]=rec
        print(f"[cast {n}/{len(ids)}] {mid}: resp={rec.get('resp_bytes')} up={up} {rec['verdict']} {rec.get('err','')}", flush=True)
        if dead: break
        if up: base=up
    return res, base

cases_dict = {m: p for m, p in cases()}

# ---------- mDNS malformed queries ----------
def mdns_cases():
    def q(qtype, qclass=1, name=b"\x04_googlecast\x05_tcp\x07local\x00"):
        return struct.pack(">HHHHHH",0,0,0,qtype,qclass,0)[:0] or None
    def build(qname, qtype, qclass=1, id=0, flags=0, qd=1, an=0, ns=0, ar=0):
        return struct.pack(">HHHHHH",id,flags,qd,an,ns,ar)+qname+struct.pack(">HH",qtype,qclass)
    yield ("normal_ptr", build(b"\x0e_googlecast\x04_tcp\x05local\x00",12))
    yield ("empty_qname", build(b"\x00",12))
    yield ("long_label", build(bytes([255])+b"A"*255+b"\x00",12))
    yield ("overlong_name_700", build(b"".join(bytes([100])+b"B"*100 for _ in range(7))+b"\x00",12))
    yield ("ptr_compression_loop", struct.pack(">HHHHHH",0,0x8400,1,0,0,0)+b"\x0c\x02A\xc0\x0c\x00"+struct.pack(">HH",12,1))
    yield ("ptr_compression_selfref", struct.pack(">HHHHHH",0,0x8400,1,0,0,0)+b"\x04\x03abc\xc0\x00\x00"+struct.pack(">HH",12,1))
    yield ("ptr_deep_compression", b"".join(struct.pack(">H",0xc000|i) for i in range(200))+struct.pack(">HH",12,1))
    yield ("qtype_huge", build(b"\x04test\x00",0x7fff))
    yield ("qtype0", build(b"\x04test\x00",0))
    yield ("qd_count_mismatch", build(b"\x04test\x00",12,qd=0xffff))
    yield ("ar_count_mismatch", build(b"\x0e_googlecast\x04_tcp\x05local\x00",12,qd=1,an=0xffff))
    yield ("label_len127", build(bytes([127])+b"C"*127+b"\x00",12))
    yield ("truncated_hdr", b"\x00\x00\x00\x00")
    yield ("random_junk", bytes(rnd.randrange(256) for _ in range(256)))
    yield ("txt_with_escapes", build(b"\x04test\x00",12)+b"\xc0\x0c\x00\x10\x00\x00\x00\x0a"+b"\x0c"+b"\x5c\x5c"*40)
    yield ("name_with_dotdot", build(b"\x02..\x00",12))
    yield ("zero_len_records", struct.pack(">HHHHHH",0,0x8400,0,0xffff,0,0))

def run_mdns(rounds):
    res={}
    base=uptime()
    for n,(mid,payload) in enumerate(mdns_cases(),1):
        rec={}
        try:
            s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.settimeout(2.0)
            s.sendto(payload,(args.mdns_host,5353))
            try:
                d,_=s.recvfrom(65535); rec["resp_len"]=len(d); rec["resp"]=d[:64].hex()
            except socket.timeout:
                rec["resp_len"]=0; rec["resp"]="TIMEOUT"
            s.close()
        except Exception as e:
            rec["err"]=f"{type(e).__name__}: {e}"
        time.sleep(0.3)
        up=uptime(); rec["uptime"]=up
        dead = up is None or (base and up < base*0.5)
        rec["verdict"]="CRASH-OR-DEAD" if dead else "OK"
        res[mid]=rec
        print(f"[mdns {n}] {mid}: len={rec.get('resp_len')} up={up} {rec['verdict']}", flush=True)
        if dead: break
        if up: base=up
    return res, base

if __name__ == "__main__":
    out={}
    cr,_ = run_cast(args.rounds); out["cast_8009"]=cr
    cr2,_ = run_mdns(args.rounds); out["mdns_5353"]=cr2
    out["final_uptime"]=uptime()
    json.dump(out, open(args.out,"w"), indent=1)
    print("wrote", args.out)
