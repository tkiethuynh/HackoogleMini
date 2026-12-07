#!/usr/bin/env python3
"""webapp_launch.py — try LAUNCH with custom appId + `url` field (web receiver app),
to see if cast_shell renders our page as a web app (JS execution) instead of DMR media fetch.
"""
import json, os, socket, ssl, struct, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cast_launch import connect, send_and_read, cast_message, CAST_PORT

DEV = sys.argv[1] if len(sys.argv) > 1 else "192.168.9.96"
URL = sys.argv[2] if len(sys.argv) > 2 else "http://192.168.9.72:8081/loopback_probe.html"
APPID = sys.argv[3] if len(sys.argv) > 3 else "42C2E6C1"  # arbitrary 8-hex web app id

def launch_webapp(ip, appid, url):
    sock = connect(ip)
    conn_msg = cast_message("urn:x-cast:com.google.cast.tp.connection", "sender-0", "receiver-0",
                            json.dumps({"type": "CONNECT", "userAgent": "PyChromecast"}))
    send_and_read(sock, conn_msg)
    print("[*] CONNECT sent", flush=True)
    # Web receiver app LAUNCH: use "url" field (per Cast V2 docs for web apps)
    payload = json.dumps({
        "type": "LAUNCH", "appId": appid, "requestId": 1,
        "language": "en-US", "url": url,
    })
    msg = cast_message("urn:x-cast:com.google.cast.receiver", "sender-0", "receiver-0", payload)
    resp = send_and_read(sock, msg, timeout=5)
    print(f"[*] LAUNCH {appid} url={url}", flush=True)
    if resp:
        idx = resp.find(b"{")
        print(f"[*] resp: {resp[idx:idx+400].decode(errors='replace') if idx>=0 else resp[:200]}", flush=True)
    # drain + listen for status messages / namespace joins
    sock.settimeout(6)
    end = time.time() + 20
    while time.time() < end:
        try:
            hdr = sock.recv(4)
            if len(hdr) < 4: break
            l = struct.unpack(">I", hdr)[0]
            body = sock.recv(l)
            idx = body.find(b"{")
            print(f"[*] msg: {body[idx:idx+200].decode(errors='replace') if idx>=0 else body[:100]}", flush=True)
        except socket.timeout:
            break
        except Exception as e:
            print(f"[!] {e}", flush=True); break
    sock.close()

if __name__ == "__main__":
    launch_webapp(DEV, APPID, URL)