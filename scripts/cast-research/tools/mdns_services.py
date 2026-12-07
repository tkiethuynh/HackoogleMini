#!/usr/bin/env python3
"""Enumerate mDNS service entries advertised by the Mini (unicast PTR/SRV/A queries)."""
import socket, struct, json
H = "192.168.9.96"

def qname(n):
    o = b""
    for p in n.split("."):
        o += bytes([len(p)]) + p.encode()
    return o + b"\x00"

def q(n, t, tid=0x1234):
    return struct.pack(">HHHHHH", tid, 0x0100, 1, 0, 0, 0) + qname(n) + struct.pack(">HH", t, 1)

def pn(b, i):
    o = []
    while i < len(b):
        l = b[i]
        if l == 0:
            return ".".join(o), i + 1
        if l & 0xC0:
            return ".".join(o), i + 2
        o.append(b[i + 1:i + 1 + l].decode("utf8", "replace"))
        i += 1 + l
    return ".".join(o), i

def dump(b):
    pass_ = None
    tid, fl, qd, an, ns, ar = struct.unpack(">HHHHHH", b[:12])
    i = 12
    out = []
    for _ in range(qd):
        n, i = pn(b, i)
        i += 4
    for _ in range(an + ns + ar):
        n, i = pn(b, i)
        if i + 10 > len(b):
            out.append({"trunc": 1})
            break
        t, cl, ttl, rdl = struct.unpack(">HHIH", b[i:i + 10])
        i += 10
        rd = b[i:i + rdl]
        i += rdl
        extra = ""
        if t == 33 and rdl >= 6:
            pri, w, por = struct.unpack(">HHH", rd[:6])
            tgt, _ = pn(b, i + 6)
            extra = "port=%s tgt=%s" % (por, tgt)
        if t == 1 and rdl == 4:
            extra = socket.inet_ntoa(rd)
        if t == 16:
            extra = rd.decode("utf8", "replace")
        out.append({"name": n, "type": t, "ttl": ttl, "rdata": rd.hex()[:120], "extra": extra})
    return {"qd": qd, "an": an, "ns": ns, "ar": ar, "recs": out}

names = ["_googlecast._tcp.local", "_eureka._tcp.local", "_googlezone._tcp.local",
         "_googlecontrol._tcp.local", "_dacp._tcp.local", "_hap._tcp.local",
         "_airplay._tcp.local", "_raop._tcp.local", "_http._tcp.local",
         "_services._dns-sd._udp.local", "_googlecast._udp.local", "_googlefs._tcp.local"]
res = {}
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
s.settimeout(3)
for n in names:
    for qt in (12, 33, 1):
        try:
            s.sendto(q(n, qt), (H, 5353))
            d, _ = s.recvfrom(9000)
            try:
                dd = dump(d)
                res["%s/q%d" % (n, qt)] = dd
                print(n, qt, "->", len(d), "B", json.dumps(dd["recs"])[:250], flush=True)
            except Exception as inner:
                import traceback; traceback.print_exc()
                res["%s/q%d" % (n, qt)] = {"err": repr(inner), "hex": d[:80].hex()}
            break
        except Exception as e:
            res["%s/q%d" % (n, qt)] = {"err": type(e).__name__}
json.dump(res, open("logs/mdns_services.json", "w"), indent=1)
print("wrote logs/mdns_services.json")
