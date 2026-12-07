#!/usr/bin/env python3
"""
cast_enum.py — Map the Cast V2 IPC surface of the target receiver.

Phase 1: receiver-level namespace probing on receiver-0
Phase 2: launch CC1AD845, connect to transport, probe per-session namespaces
         with benign payloads and record exact responses (type, fields, errors).

Read-only discovery: no LOAD, no media, no debug injection. Logs everything to
cast_enum_results.json.
"""
import json, socket, ssl, struct, sys, time

MINI_IP = sys.argv[1] if len(sys.argv) > 1 else "192.168.9.96"
CAST_PORT = 8009

def log(msg): print(f"[{time.strftime('%H:%M:%S')}] {msg}", flush=True)

# ─── wire format (same as cast_load2.py) ──────────────────────────────────────
def _varint(n):
    out = []
    while n > 0x7f: out.append((n & 0x7f) | 0x80); n >>= 7
    out.append(n); return bytes(out)
def _field(num, wire, data):
    tag = _varint((num << 3) | wire)
    if wire == 2: return tag + _varint(len(data)) + data
    if wire == 0: return tag + _varint(data)
    raise ValueError
def cast_msg(ns, src, dst, payload):
    pb = (_field(1,0,0) + _field(2,2,src.encode()) + _field(3,2,dst.encode())
          + _field(4,2,ns.encode()) + _field(5,0,0) + _field(6,2,payload.encode()))
    return struct.pack(">I", len(pb)) + pb

def recv_msg(sock, timeout=5):
    sock.settimeout(timeout)
    try:
        h = sock.recv(4)
        if len(h) < 4: return None
        n = struct.unpack(">I", h)[0]
        body = b""
        while len(body) < n:
            c = sock.recv(n - len(body))
            if not c: break
            body += c
        return body
    except socket.timeout: return None

def drain(sock, secs=4):
    msgs, raw = [], []
    deadline = time.time() + secs
    while time.time() < deadline:
        body = recv_msg(sock, timeout=max(0.2, deadline - time.time()))
        if body is None: break
        raw.append(body)
        try:
            idx = body.index(b"{")
            msgs.append(json.loads(body[idx:]))
        except Exception:
            msgs.append({"_raw": body[:200].decode("utf-8", "replace")})
    return msgs, raw

# ─── namespace probe list ─────────────────────────────────────────────────────
NS_RECEIVER = [
    ("urn:x-cast:com.google.cast.tp.connection", {"type": "CONNECT", "userAgent": "enum/1.0"}),
    ("urn:x-cast:com.google.cast.tp.heartbeat",  {"type": "PING"}),
    ("urn:x-cast:com.google.cast.receiver",      {"type": "GET_STATUS", "requestId": 1}),
    ("urn:x-cast:com.google.cast.receiver",      {"type": "GET_APP_AVAILABILITY", "appId": ["CC1AD845"], "requestId": 2}),
    ("urn:x-cast:com.google.cast.tp.deviceauth", {"type": "AUTH", "secret": "", "requestId": 3}),
    ("urn:x-cast:com.google.cast.cac",           {"type": "GET_CAPABILITIES", "requestId": 4}),
    ("urn:x-cast:com.google.multidevice.remotecontroller", {"type": "GET_REMOTE_CONTROL_STATUS", "requestId": 5}),
    ("urn:x-cast:com.google.cast.media",         {"type": "GET_STATUS", "requestId": 6, "mediaSessionId": 1}),
    # unknown-namespace behavior probe (error string may reveal handler table)
    ("urn:x-cast:com.google.cast.nonexistent_zzz", {"type": "PROBE"}),
]

def probe(sock, ns, payload, dst, label, results):
    log(f"  -> {label} {ns.split('.')[-2]}.{ns.split('.')[-1]}")
    sock.sendall(cast_msg(ns, "sender-0", dst, json.dumps(payload)))
    msgs, raw = drain(sock, secs=4)
    entry = {"namespace": ns, "dest": dst, "payload_type": payload.get("type"),
             "responses": msgs, "raw_count": len(raw)}
    results.append(entry)
    for m in msgs:
        log(f"     <- {json.dumps(m)[:400]}")
    return msgs

def main():
    results = []
    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
    ctx.check_hostname = False; ctx.verify_mode = ssl.CERT_NONE
    ctx.set_ciphers("ALL:@SECLEVEL=0")
    try: ctx.options |= ssl.OP_LEGACY_SERVER_CONNECT
    except AttributeError: pass
    raw = socket.create_connection((MINI_IP, CAST_PORT), timeout=10)
    sock = ctx.wrap_socket(raw, server_hostname=MINI_IP)
    log(f"TLS: {sock.version()} / {sock.cipher()[0]}")

    log("=== PHASE 1: receiver-0 namespace probes ===")
    for ns, pl in NS_RECEIVER:
        probe(sock, ns, pl, "receiver-0", "recv", results)

    log("=== PHASE 2: launch CC1AD845 and probe session namespaces ===")
    sock.sendall(cast_msg("urn:x-cast:com.google.cast.receiver", "sender-0", "receiver-0",
                          json.dumps({"type": "LAUNCH", "appId": "CC1AD845", "requestId": 10, "language": "en-US"})))
    session_id = transport_id = None
    deadline = time.time() + 30
    while time.time() < deadline:
        body = recv_msg(sock, timeout=max(0.5, deadline - time.time()))
        if body is None: break
        try:
            m = json.loads(body[body.index(b"{"):])
            if m.get("type") == "RECEIVER_STATUS":
                for app in m.get("status", {}).get("applications", []):
                    if app.get("appId") == "CC1AD845":
                        session_id = app.get("sessionId")
                        transport_id = app.get("transportId", session_id)
                        break
                if session_id: break
        except Exception: pass
    if not session_id:
        log("ERROR: no session; aborting phase 2")
    else:
        log(f"session={session_id} transport={transport_id}")
        results.append({"phase2_session": {"sessionId": session_id, "transportId": transport_id}})
        sock.sendall(cast_msg("urn:x-cast:com.google.cast.tp.connection", "sender-0", transport_id,
                              json.dumps({"type": "CONNECT"})))
        time.sleep(0.5)
        sess_ns = [
            ("urn:x-cast:com.google.cast.media", {"type": "GET_STATUS", "requestId": 20, "mediaSessionId": 1}),
            ("urn:x-cast:com.google.cast.cac", {"type": "GET_CAPABILITIES", "requestId": 21}),
            ("urn:x-cast:com.google.cast.debugoverlay", {"type": "SHOW_DEBUG_OVERLAY", "enabled": False}),
            ("urn:x-cast:com.google.cast.nonexistent_zzz", {"type": "PROBE"}),
        ]
        for ns, pl in sess_ns:
            probe(sock, ns, pl, transport_id, "sess", results)

    sock.close()
    out = "cast_enum_results.json"
    json.dump(results, open(out, "w"), indent=1)
    log(f"saved {len(results)} entries -> {out}")

if __name__ == "__main__":
    main()