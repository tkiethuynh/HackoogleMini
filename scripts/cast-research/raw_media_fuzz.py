#!/usr/bin/env python3
"""raw_media_fuzz.py — serve crafted MP4 mutations as DIRECT media files (video/mp4),
bypassing DASH so bytes actually reach the native demuxer/decoder (tone.mp3 proved
DMR fetches+decodes direct media URLs).

Usage:
  server:  python3 raw_media_fuzz.py --serve-only --port 8085
  client:  for v in VARIANTS: python3 raw_media_fuzz.py --load <device> <variant>
"""
import sys, os, http.server, socketserver, argparse, json, socket, ssl, struct, time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dash_media_fuzz as dm

VARIANTS = {
    "normal":            None,
    "overflow_tkhd":     dm.craft_overflow_tkhd,
    "uninit_stsd":       dm.craft_uninitialized_stsd,
    "zero_timescale":    dm.craft_zero_timescale,
    "huge_stco":         dm.craft_huge_stco,
    "negative_stsz":     dm.craft_negative_stsz,
    "duplicate_moov":    dm.craft_duplicate_moov,
    "truncated_avcc":    dm.craft_truncated_avcc,
    "esds_uninit":       dm.craft_esds_uninitialized,
}

def build_mp4(name):
    """Full playable-ish mp4: ftyp+moov+minimal mdat, with mutated moov."""
    ftyp = dm.ftyp()
    if name == "normal":
        moov = dm.moov_normal()
    elif name == "overflow_tkhd":
        # craft_overflow_tkhd returns a bare trak — wrap it in moov
        moov = dm.box("moov", dm.mvhd() + dm.craft_overflow_tkhd() + dm.trak_audio())
    else:
        fn = VARIANTS.get(name)
        if fn is None:
            raise SystemExit(f"unknown variant {name}")
        moov = fn()
    mdat = dm.box("mdat", b"\x00" * 4096)
    return ftyp + moov + mdat

class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        name = self.path.strip("/").split("?")[0]
        if name.endswith(".mp4"):
            name = name[:-4]
        try:
            data = build_mp4(name)
        except Exception as e:
            self.send_response(500); self.end_headers()
            self.wfile.write(str(e).encode()); return
        self.send_response(200)
        self.send_header("Content-Type", "video/mp4")
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Accept-Ranges", "bytes")
        self.end_headers()
        self.wfile.write(data)
        print(f"[{time.strftime('%H:%M:%S')}] SERVED {name}.mp4 ({len(data)}B)", flush=True)
    def do_HEAD(self):
        self.do_GET()
    def log_message(self, *a): pass

def serve(port):
    socketserver.TCPServer.allow_reuse_address = True
    with socketserver.ThreadingTCPServer(("0.0.0.0", port), H) as s:
        print(f"[raw] serving on :{port}", flush=True)
        s.serve_forever()

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--serve-only", action="store_true")
    ap.add_argument("--port", type=int, default=8085)
    a = ap.parse_args()
    if a.serve_only:
        serve(a.port)
    else:
        print("client mode: use cast_load2.py --url http://IP:8085/<v>.mp4 --type video/mp4")