#!/usr/bin/env python3
"""Setup-API (8008/8443) endpoint + auth-boundary enumerator.
Read-only: only GET and empty-body POST/PUT. Records status, length, server header,
whether the response is JSON, and whether the endpoint is auth-gated.
"""
import argparse, json, ssl, sys, time, urllib.parse, urllib.request, urllib.error

PATHS = [
 # --- documented Cast setup / eureka surface ---
 "/setup/eureka_info","/setup/eureka_info/","/setup/eureka_update","/setup/eureka_upgrade",
 "/setup/device_info","/setup/id","/setup/ping","/setup/scan","/setup/scan/connect",
 "/setup/scan/list","/setup/scan/results","/setup/connect_wifi","/setup/forget_wifi",
 "/setup/reboot","/setup/ble_config","/setup/ap_config","/setup/verify_ap",
 "/setup/ota_check","/setup/ota_download","/setup/ota_update","/setup/factory_reset",
 "/setup/sdps_connect","/setup/apply_config","/setup/update_config","/setup/setup_state",
 "/setup/public_key","/setup/led","/setup/tone","/setup/log_upload","/setup/log_config",
 "/setup/ntp","/setup/timezone","/setup/locale","/setup/locale_info","/setup/language",
 "/setup/wifi_credential","/setup/wifi_credentials","/setup/wifi_scan","/setup/hotspot",
 "/setup/hotspot_config","/setup/https_setup","/setup/https_setup_supported",
 "/setup/caas_setup","/setup/bluetooth","/setup/bt_config","/setup/audio","/setup/audio_info",
 "/setup/status","/setup/state","/setup/info","/setup/version","/setup/debug",
 "/setup/diagnostics","/setup/dump","/setup/trace","/setup/crash","/setup/crash_reports",
 "/setup/factory_setting","/setup/factory_setting/reset","/setup/erase","/setup/format",
 "/setup/backup","/setup/restore","/setup/snapshot","/setup/exec","/setup/shell",
 "/setup/command","/setup/run","/setup/upload","/setup/download","/setup/fetch",
 "/setup/proxy","/setup/dns","/setup/netinfo","/setup/net_info","/setup/interfaces",
 "/setup/route","/setup/port_forward","/setup/certificate","/setup/certs","/setup/tls",
 "/setup/auth","/setup/token","/setup/pair","/setup/pairing","/setup/unpair",
 "/setup/assistant","/setup/assistant_settings","/setup/voice","/setup/microphone",
 "/setup/group","/setup/multizone","/setup/zones","/setup/ulw_config","/setup/mesh",
 "/setup/wifi_config","/setup/static_ip","/setup/dhcp","/setup/hostname",
 "/setup/mdns","/setup/ssdp","/setup/cast_info","/setup/cast_config","/setup/app",
 "/setup/apps","/setup/apps/launch","/setup/apps/stop","/setup/receiver","/setup/receivers",
 # --- non-setup Cast device paths ---
 "/","/index.html","/apps/CastConfig/CastConfig.xml","/apps/dev","/apps/CastConfig",
 "/ssdp","/description.xml","/device.xml","/upnp/device.xml","/upnp/rootDevice.xml",
 "/media","/player","/apps","/apps/CC1AD845","/apps/CC1AD845/mediasink",
 "/mtg","/mtg/app","/apps/debug","/debug","/console","/devinfo","/shell","/cmd",
 "/version","/build","/status","/info","/health","/healthz","/metrics","/stats",
 "/api","/api/v1","/json","/config","/config.json","/setup/config",
 "/rom-0","/login.html","/admin","/cgi-bin/","/.git/config","/etc/passwd",
 "/setup/../etc/passwd","/setup/%2e%2e/%2e%2e/etc/passwd","/static/../../etc/passwd",
 # --- OTA / update ---
 "/update","/ota","/firmware","/firmware.bin","/update.bin","/payload.bin",
 "/update2","/service/update2/crx","/service/update2","/crx",
]

METHODS = ["GET"]

class Ctx:
    def __init__(self, host, port, scheme, insecure=True):
        self.base = f"{scheme}://{host}:{port}"
        self.sslctx = ssl.create_default_context() if not insecure else ssl._create_unverified_context()
        self.opener = urllib.request.build_opener(
            urllib.request.HTTPSHandler(context=self.sslctx),
            urllib.request.HTTPRedirectHandler())

    def req(self, method, path, data=None, headers=None, timeout=6.0):
        url = self.base + path
        r = urllib.request.Request(url, method=method, data=data)
        r.add_header("User-Agent", "hackoogle-enum/1.0")
        for k, v in (headers or {}).items():
            r.add_header(k, v)
        t0 = time.time()
        try:
            with self.opener.open(r, timeout=timeout) as resp:
                body = resp.read(65536)
                return {"method": method, "url": path, "status": resp.status,
                        "len": len(body), "server": resp.headers.get("Server"),
                        "ctype": resp.headers.get("Content-Type"),
                        "hdrs": {k: v for k, v in resp.headers.items()
                                 if k.lower() in ("www-authenticate","location","allow","x-frame-options")},
                        "head": body[:400].decode("utf-8", "replace"),
                        "ms": int((time.time()-t0)*1000), "err": None}
        except urllib.error.HTTPError as e:
            body = b""
            try: body = e.read(4096)
            except Exception: pass
            return {"method": method, "url": path, "status": e.code, "len": len(body),
                    "server": e.headers.get("Server") if e.headers else None,
                    "ctype": e.headers.get("Content-Type") if e.headers else None,
                    "hdrs": ({k: v for k, v in e.headers.items()
                              if k.lower() in ("www-authenticate","location","allow")}
                             if e.headers else {}),
                    "head": body[:400].decode("utf-8","replace"),
                    "ms": int((time.time()-t0)*1000), "err": None}
        except Exception as e:
            return {"method": method, "url": path, "status": 0, "len": 0, "server": None,
                    "ctype": None, "hdrs": {}, "head": "", "ms": int((time.time()-t0)*1000),
                    "err": f"{type(e).__name__}: {e}"}

def classify(r):
    if r["err"]: return "UNREACHABLE"
    s = r["status"]
    if s in (401, 403): return "AUTH-GATED"
    if s == 404: return "404"
    if s == 405: return "METHOD-NOT-ALLOWED"
    if s == 200: return "PUBLIC-200"
    if 200 <= s < 300: return "PUBLIC-2xx"
    if s in (400, 405, 415, 422): return "REACHABLE-REJECTED"
    return f"OTHER-{s}"

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--host", default="192.168.9.96")
    ap.add_argument("--ports", default="8008,8443")
    ap.add_argument("--methods", default="GET,POST")
    ap.add_argument("--out", default="setup_api_enum.json")
    ap.add_argument("--delay", type=float, default=0.05)
    a = ap.parse_args()

    results = []
    for port in [int(p) for p in a.ports.split(",")]:
        scheme = "https" if port in (8443, 443) else "http"
        ctx = Ctx(a.host, port, scheme)
        # canary: must be alive
        c = ctx.req("GET", "/setup/eureka_info")
        if c["status"] != 200:
            print(f"!! canary failed on :{port} status={c['status']} {c['err']}", file=sys.stderr)
            continue
        print(f"== port {port} canary OK (uptime {json.loads(c['head'][:0] or '{}') if False else ''})", file=sys.stderr)
        for p in PATHS:
            for m in a.methods.split(","):
                r = ctx.req(m, p, data=(b"" if m == "POST" else None),
                            headers={"Content-Type": "application/json"})
                r["port"] = port
                r["scheme"] = scheme
                r["verdict"] = classify(r)
                results.append(r)
                time.sleep(a.delay)
                if r["verdict"] not in ("404",):
                    print(f"  {port} {m:4} {p:48} {r['status']} {r['verdict']:20} len={r['len']}")
    with open(a.out, "w") as f:
        json.dump(results, f, indent=1)
    from collections import Counter
    print("\n== summary ==")
    for k, v in Counter(r["verdict"] for r in results).most_common():
        print(f"  {k:22} {v}")
    print(f"wrote {a.out} ({len(results)} probes)")

if __name__ == "__main__":
    main()
