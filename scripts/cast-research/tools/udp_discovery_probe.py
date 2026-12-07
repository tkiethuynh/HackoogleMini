#!/usr/bin/env python3
"""Probe UDP discovery daemons on the Mini: mDNS 5353 and SSDP 1900.
Phase 1 (liveness): send a spec-legal query, see if we get a reply -> proves a parser is listening.
Phase 2 (surface map): send a battery of well-formed-but-varied records and record reply codes.
No malformed/overflow input here; that is a separate decision gated on phase 1."""
import socket, struct, json, argparse, time, sys
p=argparse.ArgumentParser(); p.add_argument("--host",default="192.168.9.96"); p.add_argument("--out",default="logs/udp_discovery.json")
a=p.parse_args()
def qname(n):
    o=b""
    for part in n.split('.'): o+=bytes([len(part)])+part.encode()
    return o+b"\x00"
def dnsq(name,qtype,qclass=1,tid=0x1234):
    return struct.pack(">HHHHHH",tid,0x0100,1,0,0,0)+qname(name)+struct.pack(">HH",qtype,qclass)

res={}
# --- mDNS 5353 ---
for qtype,name in ((12,"_googlecast._tcp.local"),(1,"GoogleHome4983.local"),(255,"local")):
    try:
        s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.settimeout(3)
        s.sendto(dnsq(name,qtype),(a.host,5353))
        d,addr=s.recvfrom(4096)
        res[f"5353/{name}/q{qtype}"]={"len":len(d),"hex":d[:80].hex()}
        print(f"5353 {name} q{qtype}: REPLY {len(d)}B",flush=True)
        s.close()
    except Exception as e:
        res[f"5353/{name}/q{qtype}"]={"err":repr(e)}
        print(f"5353 {name} q{qtype}: {type(e).__name__}",flush=True)
# multicast variant too
try:
    s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.settimeout(3)
    s.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1)
    s.sendto(dnsq("_googlecast._tcp.local",12),("224.0.0.251",5353))
    d,_=s.recvfrom(4096); res["mdns_mcast"]={"len":len(d),"hex":d[:60].hex()}
    print("mdns multicast REPLY",len(d),flush=True)
except Exception as e:
    res["mdns_mcast"]={"err":repr(e)}; print("mdns mcast",type(e).__name__,flush=True)

# --- SSDP 1900 unicast ---
msg=(b"M-SEARCH * HTTP/1.1\r\nHOST: 239.255.255.250:1900\r\nMAN: \"ssdp:discover\"\r\n"
     b"MX: 1\r\nST: ssdp:all\r\n\r\n")
try:
    s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.settimeout(3)
    s.sendto(msg,(a.host,1900)); d,_=s.recvfrom(4096)
    res["ssdp_unicast"]={"len":len(d),"txt":d.decode("utf8","replace")[:400]}
    print("SSDP unicast REPLY",len(d),flush=True)
except Exception as e:
    res["ssdp_unicast"]={"err":repr(e)}; print("SSDP unicast",type(e).__name__,flush=True)
# and TCP 1900
try:
    s=socket.create_connection((a.host,1900),3); s.settimeout(3); s.sendall(msg)
    d=s.recv(4096); res["ssdp_tcp"]={"len":len(d),"txt":d.decode("utf8","replace")[:300]}; s.close()
    print("SSDP tcp REPLY",len(d),flush=True)
except Exception as e:
    res["ssdp_tcp"]={"err":repr(e)}; print("SSDP tcp",type(e).__name__,flush=True)
json.dump(res,open(a.out,"w"),indent=1); print("wrote",a.out)
