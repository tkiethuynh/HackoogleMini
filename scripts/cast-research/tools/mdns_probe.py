#!/usr/bin/env python3
"""Query the device directly for mDNS service entries (DNS packet over TCP to 5353).
Read-only enumeration of advertised services -> reveals which daemons listen."""
import socket, struct, json, sys, argparse
p=argparse.ArgumentParser(); p.add_argument("--host",default="192.168.9.96"); p.add_argument("--out",default="logs/mdns.json")
a=p.parse_args()

def qname(n):
    out=b""
    for part in n.split('.'):
        out+=bytes([len(part)])+part.encode()
    return out+b"\x00"

def dns_query(name, qtype=1, qclass=1, tid=0x1234):
    return struct.pack(">HHHHHH", tid, 0x0100, 1,0,0,0)+qname(name)+struct.pack(">HH",qtype,qclass)

def parse_name(d,i):
    out=[]
    while True:
        l=d[i]
        if l==0: i+=1; break
        if l & 0xC0:
            i+=2; break
        out.append(d[i+1:i+1+l].decode("utf8","replace")); i+=1+l
    return ".".join(out), i

def parse_resp(d):
    if len(d)<12: return d
    tid,fl,qd,an,ns,ar=struct.unpack(">HHHHHH",d[:12])
    i=12
    for _ in range(qd):
        _,i=parse_name(d,i); i+=4
    recs=[]
    for _ in range(an+ns+ar):
        try:
            name,i=parse_name(d,i)
            t,cl,ttl,rdl=struct.unpack(">HHIH",d[i:i+10]); i+=10
            rd=d[i:i+rdl]; i+=rdl
            rec={"name":name,"type":t,"ttl":ttl,"rdata":rd.hex()}
            if t==33 and rdl>=8:
                pri,w,por=struct.unpack(">HHH",rd[:6]); off=6
                tgt,_=parse_name(d,i+off)
                rec.update({"prio":pri,"weight":w,"port":por,"target":tgt})
            if t==1 and rdl==4: rec["addr"]=socket.inet_ntoa(rd)
            if t==28 and rdl==16: rec["addr"]=socket.inet_ntop(socket.AF_INET6,rd)
            if t in (12,): rec["ptr_name"],_=None,None
            recs.append(rec)
        except Exception as e:
            recs.append({"err":repr(e)}); break
    return {"flags":hex(fl),"qd":qd,"an":an,"ns":ns,"ar":ar,"records":recs}

out={}
for port in (5353,):
    try:
        s=socket.create_connection((a.host,port),4); s.settimeout(4)
        # PTR for local services via unicast query
        for name in ("_googlecast._tcp.local","_googlecast._tcp","S.local","_http._tcp.local"):
            try:
                s.sendall(dns_query(name,12))
                d=s.recv(4096)
                out[f"{port}:{name}"]=parse_resp(d)
            except Exception as e:
                out[f"{port}:{name}"]={"err":repr(e)}
        s.close()
    except Exception as e:
        out[str(port)]={"err":repr(e)}
print(json.dumps(out,indent=1)[:3000])
json.dump(out,open(a.out,"w"),indent=1)
