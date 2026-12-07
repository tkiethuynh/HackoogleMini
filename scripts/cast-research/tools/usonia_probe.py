#!/usr/bin/env python3
"""Probe the 'Usonia' (Cast cloud tunnel) TLS endpoints on the Mini.
Strategy: (1) TLS handshake with varying SNI to see if the server is SNI-routed,
(2) raw binary frames after handshake to identify the sub-protocol by error/echo behavior.
Read-only."""
import json, socket, ssl, sys, struct, argparse, time

a = argparse.ArgumentParser()
a.add_argument("--host", default="192.168.9.96")
a.add_argument("--ports", default="8012,10005,10007,10101")
a.add_argument("--snis", default=",metakit.google.com,google.com,remotespeaker.google.com,cast.google.com,usonia.google.com,")
a.add_argument("--out", default="logs/usonia_probe.json")
args = a.parse_args()
ports = [int(x) for x in args.ports.split(",")]
snis = args.snis.split(",")
res = {}

def mk_ctx(sni):
    c = ssl.create_default_context(); c.check_hostname=False; c.verify_mode=ssl.CERT_NONE
    c.set_ciphers("ALL:@SECLEVEL=0"); c.minimum_version=ssl.TLSVersion.TLSv1
    if sni:
        c.server_hostname = sni  # python uses this for SNI
    return c

for pt in ports:
    for sni in snis:
        key=f"{pt}:{sni or '(none)'}"
        rec={"port":pt,"sni":sni}
        try:
            ctx=mk_ctx(sni)
            s=socket.create_connection((args.host,pt),4); s.settimeout(5)
            w=ctx.wrap_socket(s)
            rec["handshake"]="OK"; rec["version"]=w.version(); rec["cipher"]=w.cipher()[0]
            rec["alpn"]=w.selected_alpn_protocol(); rec["npn"]=getattr(w,'selected_npn_protocol',lambda:None)()
            # try common ALPNs explicitly by re-handshake not possible; record only
            # send a probe frame: 0x00 0x00 0x00 0x04 then length-prefixed junk (stun-like / protobuf-ish)
            probes={
              "zero4": b"\x00\x00\x00\x04",
              "stun": b"\x00\x01\x00\x00" + b"\x21\x12\xa4\x42" + b"\x00"*12,
              "len4_zero": struct.pack(">I",0)+b"\x00"*8,
              "http": b"GET / HTTP/1.1\r\nHost: x\r\n\r\n",
              "nl": b"\n",
            }
            for pname,payload in probes.items():
                try:
                    w.sendall(payload)
                    w.settimeout(2.0)
                    d=b""
                    try:
                        while len(d)<1024:
                            b=w.recv(1024)
                            if not b: break
                            d+=b
                    except socket.timeout:
                        pass
                    rec.setdefault("frames",{})[pname]={"len":len(d),"hex":d[:64].hex(),"txt":d[:120].decode("utf8","replace")}
                except Exception as e:
                    rec.setdefault("frames",{})[pname]={"err":repr(e)}
                    break
            w.close()
        except Exception as e:
            rec["handshake"]="FAIL"; rec["err"]=repr(e)
        res[key]=rec
        print(key, rec["handshake"], rec.get("version"), rec.get("alpn"),
              json.dumps({k:v.get("len",v.get("err")) for k,v in rec.get("frames",{}).items()}), flush=True)
json.dump(res, open(args.out,"w"), indent=1)
print("wrote",args.out)
