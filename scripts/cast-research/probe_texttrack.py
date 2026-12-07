#!/usr/bin/env python3
"""Round 5 probe: LOAD h264.mp4 with a TEXT track in media.tracks, then
EDIT_TRACKS_INFO to activate it. Check if the receiver fetches/parses text."""
import json, socket, ssl, struct, time

MINI = "192.168.9.96"
MIDO = "192.168.9.72"

def _varint(n):
    o = []
    while n > 0x7f: o.append((n & 0x7f) | 0x80); n >>= 7
    o.append(n); return bytes(o)

def _field(num, wire, data):
    tag = _varint((num << 3) | wire)
    if wire == 2: return tag + _varint(len(data)) + data
    if wire == 0: return tag + _varint(data)
    raise ValueError(wire)

def cast_msg(ns, src, dst, payload):
    pb = (_field(1, 0, 0) + _field(2, 2, src.encode()) + _field(3, 2, dst.encode())
          + _field(4, 2, ns.encode()) + _field(5, 0, 0) + _field(6, 2, payload.encode()))
    return struct.pack(">I", len(pb)) + pb

def recv_msg(sock, timeout=5):
    sock.settimeout(timeout)
    try:
        h = sock.recv(4)
        if len(h) < 4: return None
        n = struct.unpack(">I", h)[0]; b = b""
        while len(b) < n:
            c = sock.recv(n - len(b))
            if not c: break
            b += c
        return b
    except socket.timeout:
        return None

def main():
    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
    ctx.check_hostname = False; ctx.verify_mode = ssl.CERT_NONE
    ctx.set_ciphers("ALL:@SECLEVEL=0")
    s = ctx.wrap_socket(socket.create_connection((MINI, 8009), timeout=10), server_hostname=MINI)
    s.sendall(cast_msg("urn:x-cast:com.google.cast.tp.connection", "sender-0", "receiver-0",
                       json.dumps({"type": "CONNECT", "userAgent": "t/1"})))
    s.sendall(cast_msg("urn:x-cast:com.google.cast.receiver", "sender-0", "receiver-0",
                       json.dumps({"type": "LAUNCH", "requestId": 1, "appId": "CC1AD845"})))
    sid = None; t = time.time() + 8
    while time.time() < t and not sid:
        b = recv_msg(s, max(.3, t - time.time()))
        if not b: continue
        try:
            m = json.loads(b[b.index(b"{"):])
            for a in m.get("status", {}).get("applications", []):
                if a.get("appId") == "CC1AD845":
                    sid = a.get("transportId"); break
        except Exception: pass
    print("session:", sid)
    if not sid: return
    s.sendall(cast_msg("urn:x-cast:com.google.cast.tp.connection", "sender-0", sid,
                       json.dumps({"type": "CONNECT"})))
    time.sleep(0.4)

    load = {"type": "LOAD", "requestId": 2, "itemId": 1, "autoplay": True, "currentTime": 0,
            "media": {"contentId": f"http://{MIDO}:8086/h264.mp4", "streamType": "BUFFERED",
                      "contentType": "video/mp4",
                      "tracks": [{"trackId": 2, "type": "TEXT", "subtype": "subtitles"}]}}
    s.sendall(cast_msg("urn:x-cast:com.google.cast.media", "sender-0", sid, json.dumps(load)))
    t = time.time() + 8
    while time.time() < t:
        b = recv_msg(s, max(.3, t - time.time()))
        if not b: continue
        try:
            m = json.loads(b[b.index(b"{"):])
            if m.get("type") == "MEDIA_STATUS":
                st = m["status"][0]
                print(st.get("playerState"), st.get("idleReason"),
                      "tracks:", st.get("tracks"), "active:", st.get("activeTrackIds"))
            elif m.get("type") in ("LOAD_FAILED", "INVALID_REQUEST"):
                print("FAIL:", json.dumps(m)[:250])
        except Exception: pass

    s.sendall(cast_msg("urn:x-cast:com.google.cast.media", "sender-0", sid,
                       json.dumps({"type": "EDIT_TRACKS_INFO", "requestId": 3,
                                   "trackId": 2, "active": True})))
    t = time.time() + 6
    while time.time() < t:
        b = recv_msg(s, max(.3, t - time.time()))
        if not b: continue
        try:
            m = json.loads(b[b.index(b"{"):])
            if m.get("type") == "MEDIA_STATUS":
                st = m["status"][0]
                print("EDIT->", st.get("playerState"), st.get("idleReason"),
                      "active:", st.get("activeTrackIds"))
            else:
                print(m.get("type"), json.dumps(m)[:200])
        except Exception: pass
    s.close()

if __name__ == "__main__":
    main()