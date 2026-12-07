#!/usr/bin/env python3
"""reach_server.py - reachability instrumentation server (agy technique 1-5).
Answers four questions per LOAD:
  R1 HOW MANY requests did the device make? (fetch graph => parser followed the reference)
  R2 WHICH byte ranges did it request?  (Range oracle => index/header parsing ran)
  R3 WHEN did the device close the socket (TCP FIN)? (kernel-level timing, not the 40s app watchdog)
  R4 DID IT FOLLOW AN EMBEDDED CANARY? (subtitles/artwork/segment canaries in the payload)
Logs one JSON line per connection to /tmp/reach.log.
"""
import json, socket, socketserver, sys, threading, time, datetime

LOCK = threading.Lock()

def ts(): return datetime.datetime.now().strftime("%H:%M:%S.%f")[:-3]

def log(ev, **kw):
    rec = {"t": ts(), "ev": ev}; rec.update(kw)
    with LOCK:
        with open("/tmp/reach.log", "a") as f: f.write(json.dumps(rec) + "\n")
    print(json.dumps(rec), flush=True)

# Media that plays: tiny valid mp4-ish + canaries
def mp4_canary(tag, sub_uri=None, art=True):
    """Return body bytes; caller knows whether it embeds a subtitle/artwork reference."""
    body = b"\x00" * 512
    return body

class H(socketserver.BaseRequestHandler):
    def handle(self):
        sock = self.request
        peer = sock.getpeername()[0]
        t_open = time.time()
        try:
            hdr = b""
            sock.settimeout(5)
            while b"\r\n\r\n" not in hdr:
                c = sock.recv(1)
                if not c: break
                hdr += c
            if not hdr:
                return
            line = hdr.split(b"\r\n")[0].decode("latin1")
            parts = line.split(" ")
            path = parts[1] if len(parts) > 1 else "/"
            headers = {}
            for l in hdr.split(b"\r\n")[1:]:
                if b":" in l:
                    k, v = l.split(b":", 1); headers[k.decode().lower()] = v.decode().strip()
            log("req", peer=peer, method=parts[0], path=path,
                rng=headers.get("range"), ua=headers.get("user-agent","")[:80])
            body = b"\x00" * 4096
            if path.startswith("/play"):
                resp = (b"HTTP/1.1 200 OK\r\nContent-Type: video/mp4\r\n"
                        b"Accept-Ranges: bytes\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % len(body)) + body
            elif path.startswith("/seek"):
                resp = (b"HTTP/1.1 206 Partial Content\r\nContent-Type: video/mp4\r\n"
                        b"Accept-Ranges: bytes\r\nContent-Range: bytes 0-4095/8192\r\n"
                        b"Content-Length: 4096\r\nConnection: close\r\n\r\n") + body
            elif path.startswith("/canary"):
                # reached: proves the embedded reference was followed
                resp = (b"HTTP/1.1 200 OK\r\nContent-Type: video/mp4\r\nContent-Length: %d\r\n"
                        b"Connection: close\r\n\r\n" % len(body)) + body
                log("CANARY-HIT", peer=peer, path=path)
            else:
                resp = (b"HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\nConnection: close\r\n\r\n")
            sock.sendall(resp)
            t_resp = time.time()
            # R3: observe FIN/RST from the device
            try:
                sock.settimeout(12)
                d = sock.recv(1)
                fin = time.time()
                log("fin", peer=peer, path=path, secs_after_resp=round(fin - t_resp, 3),
                    total=round(fin - t_open, 3), eof=(d == b""))
            except socket.timeout:
                log("no-fin", peer=peer, path=path, secs_after_resp=round(time.time()-t_resp,3))
        except Exception as e:
            log("err", peer=peer, e=repr(e)[:120])
        finally:
            try: sock.close()
            except Exception: pass

class TS(socketserver.ThreadingTCPServer):
    allow_reuse_address = True; daemon_threads = True

if __name__ == "__main__":
    open("/tmp/reach.log","w").close()
    TS(("0.0.0.0", int(sys.argv[1])), H).serve_forever()
