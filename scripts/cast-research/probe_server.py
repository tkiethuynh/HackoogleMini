#!/usr/bin/env python3
"""Unified probe server: pages on :8082, exfil log on :8081 (JSON appended to evidence/exfil.jsonl)."""
import http.server, socketserver, json, os, sys, datetime, threading

EV = os.path.join(os.path.dirname(os.path.abspath(__file__)), "evidence")
os.makedirs(EV, exist_ok=True)

class PageHandler(http.server.SimpleHTTPRequestHandler):
    def __init__(self,*a,**kw): super().__init__(*a, directory=os.path.dirname(os.path.abspath(__file__)), **kw)
    def log_message(self, fmt, *args):
        sys.stderr.write(f"[page] {self.address_string()} {fmt % args}\n")
        try:
            hdrs = "\n".join(f"{k}: {v}" for k,v in self.headers.items())
            with open(os.path.join(os.path.dirname(os.path.abspath(__file__)),"page_headers.log"),"a") as f:
                f.write(f"=== {datetime.datetime.now().isoformat()} {self.command} {self.path} from {self.address_string()}\n{hdrs}\n\n")
        except Exception: pass
    def do_HEAD(self):
        self.send_response(200); self.end_headers()
    def do_GET(self):
        if "generate_204" in self.path: self.send_response(204); self.end_headers(); return
        if self.path.startswith("/log"):
            self._log(self.path.split("?",1)[1].encode() if "?" in self.path else b"")
            self.send_response(200); self._cors(); self.end_headers(); self.wfile.write(b"ok"); return
        super().do_GET()
    def do_POST(self):
        length=int(self.headers.get("Content-Length",0)); body=self.rfile.read(length)
        self._log(body)
        self.send_response(200); self._cors(); self.end_headers()
    def _cors(self):
        self.send_header("Access-Control-Allow-Origin","*")
        self.send_header("Access-Control-Allow-Headers","Content-Type")
        self.send_header("Access-Control-Allow-Methods","POST, OPTIONS")
    def do_OPTIONS(self):
        self.send_response(200); self._cors(); self.end_headers()
    def _log(self, body):
        ts=datetime.datetime.now().isoformat()
        line=json.dumps({"ts":ts,"from":self.client_address[0],"path":self.path,
                         "ua":self.headers.get("User-Agent",""),"body":body.decode(errors="replace")})
        sys.stderr.write(f"[EXFIL] {line}\n")
        with open(os.path.join(EV,"exfil.jsonl"),"a") as f: f.write(line+"\n")

class LogHandler(http.server.BaseHTTPRequestHandler):
    def _cors(self):
        self.send_header("Access-Control-Allow-Origin","*")
        self.send_header("Access-Control-Allow-Headers","Content-Type")
        self.send_header("Access-Control-Allow-Methods","POST, GET, OPTIONS")
    def do_GET(self):
        # img-pixel fallback: data in query string
        if "?" in self.path:
            q=self.path.split("?",1)[1]
            self._record(q)
        self.send_response(200); self._cors(); self.end_headers(); self.wfile.write(b"ok")
    def do_POST(self):
        length=int(self.headers.get("Content-Length",0)); body=self.rfile.read(length)
        self._record(body.decode(errors="replace"))
        self.send_response(200); self._cors(); self.end_headers()
    def do_OPTIONS(self):
        self.send_response(200); self._cors(); self.end_headers()
    def _record(self, data):
        ts=datetime.datetime.now().isoformat()
        line=json.dumps({"ts":ts,"from":self.client_address[0],"path":self.path,"data":data})
        sys.stderr.write(f"[LOG] {line}\n")
        with open(os.path.join(EV,"exfil.jsonl"),"a") as f: f.write(line+"\n")
    def log_message(self,*a): pass

def serve(port, handler):
    socketserver.TCPServer.allow_reuse_address=True
    with socketserver.ThreadingTCPServer(("0.0.0.0",port),handler) as s: s.serve_forever()

if __name__=="__main__":
    threading.Thread(target=serve,args=(8082,PageHandler),daemon=True).start()
    print("[probe] :8082 pages, :8081 exfil log ->", flush=True)
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8081
    serve(port, LogHandler)
