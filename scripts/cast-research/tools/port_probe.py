#!/usr/bin/env python3
"""Deep probe of newly found ports: raw banner, TLS cert, HTTP GET, mDNS/Cast handshake.
Read-only. Records everything to JSON."""
import json, socket, ssl, sys, time, argparse

p = argparse.ArgumentParser()
p.add_argument("--host", default="192.168.9.96")
p.add_argument("--ports", default="8012,9000,10001,10005,10007,10101")
p.add_argument("--out", default="logs/port_probe.json")
a = p.parse_args()
ports = [int(x) for x in a.ports.split(",")]
res = {}

def recv_banner(s, wait=2.0):
    s.settimeout(wait)
    data = b""
    try:
        while len(data) < 4096:
            b = s.recv(4096)
            if not b: break
            data += b
    except socket.timeout:
        pass
    except Exception:
        pass
    return data

def hexish(b):
    return b.decode("utf-8", "replace")

for pt in ports:
    r = {"tcp_open": False, "banner": None, "tls": None, "http": None, "ssdp": None}
    # 1) passive banner
    try:
        s = socket.create_connection((a.host, pt), 3.0)
        r["tcp_open"] = True
        r["banner"] = hexish(recv_banner(s)) or None
        s.close()
    except Exception as e:
        r["error"] = repr(e); res[pt] = r; print(pt, r["error"]); continue
    # 2) TLS
    try:
        ctx = ssl.create_default_context(); ctx.check_hostname=False; ctx.verify_mode=ssl.CERT_NONE
        ctx.set_ciphers("ALL:@SECLEVEL=0")
        s = socket.create_connection((a.host, pt), 3.0); s.settimeout(4)
        w = ctx.wrap_socket(s)
        c = w.getpeercert(True)
        import hashlib
        cert = {}
        try:
            import ssl as _s
            der = w.getpeercert(binary_form=True)
            cert = {"sha256": hashlib.sha256(der).hexdigest(), "len": len(der)}
            # parse textually via openssl not available here; try getpeercert non-binary
            w2 = None
        except Exception as e:
            cert = {"err": repr(e)}
        cert["version"] = w.version(); cert["cipher"] = w.cipher()
        try:
            cert["subject"] = str(w.getpeercert())[:400]
        except Exception:
            pass
        r["tls"] = cert
        w.close()
    except Exception as e:
        r["tls"] = {"err": repr(e)}
    # 3) HTTP GET /
    try:
        s = socket.create_connection((a.host, pt), 3.0); s.settimeout(4)
        s.sendall(b"GET / HTTP/1.0\r\nHost: " + a.host.encode() + b"\r\nUser-Agent: Mozilla/5.0\r\nAccept: */*\r\n\r\n")
        d = recv_banner(s, 3.0); r["http"] = hexish(d)[:800] or None; s.close()
    except Exception as e:
        r["http"] = {"err": repr(e)}
    # 4) SSDP discovery on the port (some cast components listen for multicast SSDP)
    try:
        s = socket.create_connection((a.host, pt), 3.0); s.settimeout(3)
        msg = (b"M-SEARCH * HTTP/1.1\r\nHost: 239.255.255.250:1900\r\n"
               b"Man: \"ssdp:discover\"\r\nST: ssdp:all\r\n\r\n")
        s.sendall(msg)
        d = recv_banner(s, 2.0); r["ssdp"] = hexish(d)[:600] or None; s.close()
    except Exception as e:
        r["ssdp"] = {"err": repr(e)}
    res[str(pt)] = r
    print("=" * 20, pt, flush=True)
    print("  banner:", (r["banner"] or "")[:200])
    print("  tls:", json.dumps(r["tls"])[:300])
    print("  http:", (r["http"] if isinstance(r["http"], str) else json.dumps(r["http"]))[:300])
    print("  ssdp:", (r["ssdp"] or "")[:200])

json.dump(res, open(a.out, "w"), indent=1)
print("wrote", a.out)
