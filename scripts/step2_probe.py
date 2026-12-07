#!/usr/bin/env python3
"""Step 2 live probe against Google Home Mini via SSH-tunneled HTTP/HTTPS.

Batches:
1. POST probes to /setup/* endpoints on localhost:18008 and localhost:18443
   (with /setup/connect_wifi and /setup/reboot ordered last, followed by a
   reachability check and optional 90s wait + single retry).
2. Full /setup/eureka_info JSON fetch on localhost:18443, enumerating all
   fields and flagging potential token/key/salt/id candidates.
3. Gated endpoint GET probes with Cast-Local-Authorization-Token candidate values.
4. Save raw results to notes/evidence/step2-post-probe.json.
"""

from __future__ import annotations

import json
import ssl
import time
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

HOST = "127.0.0.1"
HTTP_PORT = 18008
HTTPS_PORT = 18443
OUT_PATH = Path("notes/evidence/step2-post-probe.json")

EUREKA_ALL_PARAMS = (
    "aogh,audio,build_info,detail,device_info,multizone,name,net,"
    "night_mode_params,opt_in,proxy,settings,setup,sign,user_eq,version,wifi"
)

SAFE_POST_ENDPOINTS = [
    (
        "/setup/get_app_device_id",
        [
            ("empty", None, None),
            ("json_app_id", "application/json", json.dumps({"app_id": "CC1AD845"}).encode()),
            ("form_app_id", "application/x-www-form-urlencoded", b"app_id=CC1AD845"),
        ],
    ),
    (
        "/setup/scan_wifi",
        [
            ("empty", None, None),
            ("json_empty_obj", "application/json", b"{}"),
        ],
    ),
    (
        "/setup/set_eureka_info",
        [
            ("empty", None, None),
            ("json_empty_obj", "application/json", b"{}"),
            ("json_empty_settings", "application/json", json.dumps({"settings": {}}).encode()),
        ],
    ),
    (
        "/setup/forget_wifi",
        [
            ("empty", None, None),
            ("json_empty_obj", "application/json", b"{}"),
            ("json_invalid_wpa_id", "application/json", json.dumps({"wpa_id": 999}).encode()),
        ],
    ),
]

LAST_POST_ENDPOINTS = [
    (
        "/setup/connect_wifi",
        [
            ("empty", None, None),
            ("json_empty_obj", "application/json", b"{}"),
        ],
    ),
    (
        "/setup/reboot",
        [
            ("empty", None, None),
            ("json_now", "application/json", json.dumps({"params": "now"}).encode()),
        ],
    ),
]

GATED_ENDPOINTS = [
    "/setup/scan_results",
    "/setup/configured_networks",
    "/setup/offer",
    "/setup/bluetooth/status",
]

FLAG_KEYWORDS = (
    "token",
    "key",
    "salt",
    "id",
    "hash",
    "nonce",
    "secret",
    "udn",
    "auth",
    "mac",
    "bssid",
    "sign",
    "cert",
)


def make_ssl_context() -> ssl.SSLContext:
    ctx = ssl.create_default_context()
    ctx.check_hostname = False
    ctx.verify_mode = ssl.CERT_NONE
    return ctx


SSL_CTX = make_ssl_context()


def http_request(
    scheme: str,
    port: int,
    method: str,
    path: str,
    headers: dict[str, str] | None = None,
    body: bytes | None = None,
    timeout: float = 10.0,
) -> dict[str, Any]:
    url = f"{scheme}://{HOST}:{port}{path}"
    req_headers = dict(headers or {})
    req = urllib.request.Request(url, data=body, headers=req_headers, method=method)
    ctx = SSL_CTX if scheme == "https" else None
    t0 = time.monotonic()
    try:
        with urllib.request.urlopen(req, timeout=timeout, context=ctx) as resp:
            raw = resp.read()
            elapsed_ms = round((time.monotonic() - t0) * 1000, 1)
            return {
                "url": url,
                "method": method,
                "request_headers": req_headers,
                "request_body": body.decode("utf-8", "replace") if body is not None else None,
                "status": resp.status,
                "reason": resp.reason,
                "response_headers": dict(resp.headers.items()),
                "body_len": len(raw),
                "body": raw.decode("utf-8", "replace"),
                "elapsed_ms": elapsed_ms,
                "error": None,
            }
    except urllib.error.HTTPError as e:
        raw = e.read() if e.fp is not None else b""
        elapsed_ms = round((time.monotonic() - t0) * 1000, 1)
        return {
            "url": url,
            "method": method,
            "request_headers": req_headers,
            "request_body": body.decode("utf-8", "replace") if body is not None else None,
            "status": e.code,
            "reason": str(e.reason),
            "response_headers": dict(e.headers.items()) if e.headers else {},
            "body_len": len(raw),
            "body": raw.decode("utf-8", "replace"),
            "elapsed_ms": elapsed_ms,
            "error": None,
        }
    except Exception as e:  # noqa: BLE001
        elapsed_ms = round((time.monotonic() - t0) * 1000, 1)
        return {
            "url": url,
            "method": method,
            "request_headers": req_headers,
            "request_body": body.decode("utf-8", "replace") if body is not None else None,
            "status": None,
            "reason": None,
            "response_headers": {},
            "body_len": 0,
            "body": "",
            "elapsed_ms": elapsed_ms,
            "error": f"{type(e).__name__}: {e}",
        }


def run_step1() -> dict[str, Any]:
    print("=== Step 1: POST probes on 18008 and 18443 ===")
    results: list[dict[str, Any]] = []

    for path, variants in SAFE_POST_ENDPOINTS + LAST_POST_ENDPOINTS:
        # Run empty body across both ports first, then each payload variant.
        for label, content_type, body in variants:
            for scheme, port in (("http", HTTP_PORT), ("https", HTTPS_PORT)):
                hdrs: dict[str, str] = {}
                if content_type:
                    hdrs["Content-Type"] = content_type
                data = b"" if body is None else body
                res = http_request(scheme, port, "POST", path, headers=hdrs, body=data)
                res["endpoint"] = path
                res["port"] = port
                res["variant"] = label
                results.append(res)
                status_str = res["status"] if res["status"] is not None else f"ERR({res['error']})"
                print(f"  POST :{port} {path} [{label}] -> {status_str} ({res['body_len']} B)")

    # Re-fetch /setup/eureka_info to verify Mini is still reachable.
    print("  Checking reachability via GET /setup/eureka_info...")
    reach_initial = {
        "http_18008": http_request("http", HTTP_PORT, "GET", "/setup/eureka_info"),
        "https_18443": http_request("https", HTTPS_PORT, "GET", "/setup/eureka_info"),
    }
    reachable_initial = any(v["status"] == 200 for v in reach_initial.values())
    print(
        f"  Initial reachability: 18008={reach_initial['http_18008']['status']} "
        f"18443={reach_initial['https_18443']['status']} (ok={reachable_initial})"
    )

    reach_retry = None
    waited_seconds = 0
    if not reachable_initial:
        print("  Mini unreachable; waiting 90 seconds before single retry...")
        time.sleep(90)
        waited_seconds = 90
        reach_retry = {
            "http_18008": http_request("http", HTTP_PORT, "GET", "/setup/eureka_info"),
            "https_18443": http_request("https", HTTPS_PORT, "GET", "/setup/eureka_info"),
        }
        reachable_after_retry = any(v["status"] == 200 for v in reach_retry.values())
        print(
            f"  Retry reachability: 18008={reach_retry['http_18008']['status']} "
            f"18443={reach_retry['https_18443']['status']} (ok={reachable_after_retry})"
        )
    else:
        reachable_after_retry = True

    return {
        "post_probes": results,
        "reachability_check": {
            "initial": reach_initial,
            "reachable_initial": reachable_initial,
            "waited_seconds": waited_seconds,
            "retry": reach_retry,
            "reachable_final": reachable_after_retry,
        },
    }


def flatten_fields(obj: Any, prefix: str = "") -> list[dict[str, Any]]:
    fields: list[dict[str, Any]] = []
    if isinstance(obj, dict):
        for key, val in obj.items():
            path = f"{prefix}.{key}" if prefix else key
            fields.append({"path": path, "key": key, "type": type(val).__name__, "value": val})
            if isinstance(val, (dict, list)):
                fields.extend(flatten_fields(val, path))
    elif isinstance(obj, list):
        for idx, item in enumerate(obj):
            path = f"{prefix}[{idx}]"
            fields.append({"path": path, "key": f"[{idx}]", "type": type(item).__name__, "value": item})
            if isinstance(item, (dict, list)):
                fields.extend(flatten_fields(item, path))
    return fields


def flag_candidate_fields(fields: list[dict[str, Any]]) -> list[dict[str, Any]]:
    flagged: list[dict[str, Any]] = []
    for item in fields:
        path_lower = item["path"].lower()
        key_lower = str(item["key"]).lower()
        val = item["value"]
        reasons: list[str] = []
        for kw in FLAG_KEYWORDS:
            if kw in key_lower:
                reasons.append(f"name_contains:{kw}")
        if isinstance(val, str) and val and not isinstance(val, bool):
            if len(val) >= 16 and " " not in val and "\n" not in val:
                if val.endswith("=") or all(c in "0123456789abcdefABCDEF-:" for c in val):
                    reasons.append("value_looks_like_token_hash_or_id")
        if reasons and not isinstance(val, (dict, list)):
            flagged.append(
                {
                    "path": item["path"],
                    "key": item["key"],
                    "value": val,
                    "reasons": sorted(set(reasons)),
                }
            )
        elif any(kw in key_lower for kw in ("sign", "cert")) and isinstance(val, dict):
            flagged.append(
                {
                    "path": item["path"],
                    "key": item["key"],
                    "value": f"<dict keys={list(val.keys())}>",
                    "reasons": sorted(set(reasons)),
                }
            )
        elif key_lower in ("device_info", "wifi", "net") and isinstance(val, dict):
            pass
    # Also surface path-level matches for non-container values if key didn't match directly
    seen_paths = {f["path"] for f in flagged}
    for item in fields:
        if item["path"] in seen_paths or isinstance(item["value"], (dict, list)):
            continue
        if any(kw in item["path"].lower() for kw in ("token", "key", "salt", "hash", "nonce", "secret")):
            flagged.append(
                {
                    "path": item["path"],
                    "key": item["key"],
                    "value": item["value"],
                    "reasons": ["path_contains_auth_keyword"],
                }
            )
    return flagged


def run_step2() -> dict[str, Any]:
    print("=== Step 2: Full /setup/eureka_info on 18443 ===")
    full_path = f"/setup/eureka_info?options=detail&params={EUREKA_ALL_PARAMS}"
    res = http_request("https", HTTPS_PORT, "GET", full_path)
    bare_res = http_request("https", HTTPS_PORT, "GET", "/setup/eureka_info?options=detail")

    parsed: dict[str, Any] | None = None
    fields: list[dict[str, Any]] = []
    flagged: list[dict[str, Any]] = []
    if res["status"] == 200 and res["body"]:
        try:
            parsed = json.loads(res["body"])
            fields = flatten_fields(parsed)
            flagged = flag_candidate_fields(fields)
        except json.JSONDecodeError as e:
            res["json_error"] = str(e)

    all_field_paths = [f["path"] for f in fields]
    print(f"  GET 18443 full eureka_info -> {res['status']} ({res['body_len']} B), {len(all_field_paths)} fields, {len(flagged)} flagged")
    for fl in flagged:
        val_preview = str(fl["value"])
        if len(val_preview) > 72:
            val_preview = val_preview[:69] + "..."
        print(f"    FLAG {fl['path']} = {val_preview!r} ({','.join(fl['reasons'])})")

    return {
        "full_request": res,
        "default_detail_request": bare_res,
        "parsed_json": parsed,
        "all_field_paths": all_field_paths,
        "unique_key_names": sorted({str(f["key"]) for f in fields if not str(f["key"]).startswith("[")}),
        "flagged_fields": flagged,
    }


def run_step3(eureka_parsed: dict[str, Any] | None) -> dict[str, Any]:
    print("=== Step 3: Gated GET probes with Cast-Local-Authorization-Token ===")
    dev_info = (eureka_parsed or {}).get("device_info", {}) if isinstance(eureka_parsed, dict) else {}
    cloud_device_id = dev_info.get("cloud_device_id")
    ssdp_udn = dev_info.get("ssdp_udn")
    mac_address = dev_info.get("mac_address")

    candidates: list[tuple[str, str | None]] = [
        ("no_header", None),
        ("cloud_device_id", cloud_device_id),
        ("mac_address", mac_address),
        ("literal_0000", "0000"),
    ]
    if ssdp_udn and ssdp_udn != cloud_device_id:
        candidates.append(("ssdp_udn", ssdp_udn))

    probes: list[dict[str, Any]] = []
    changes: list[dict[str, Any]] = []

    for path in GATED_ENDPOINTS:
        for scheme, port in (("https", HTTPS_PORT), ("http", HTTP_PORT)):
            baseline_sig: tuple[Any, int, str] | None = None
            for cand_name, cand_val in candidates:
                if cand_name != "no_header" and not cand_val:
                    continue
                hdrs = {"Cast-Local-Authorization-Token": str(cand_val)} if cand_val is not None else {}
                res = http_request(scheme, port, "GET", path, headers=hdrs)
                res["endpoint"] = path
                res["port"] = port
                res["candidate_name"] = cand_name
                res["candidate_value"] = cand_val
                probes.append(res)

                sig = (res["status"], res["body_len"], res["body"])
                if cand_name == "no_header":
                    baseline_sig = sig
                elif sig != baseline_sig:
                    changes.append(
                        {
                            "port": port,
                            "endpoint": path,
                            "candidate_name": cand_name,
                            "candidate_value": cand_val,
                            "baseline": {"status": baseline_sig[0], "body_len": baseline_sig[1]},
                            "observed": {"status": res["status"], "body_len": res["body_len"]},
                        }
                    )

                st = res["status"] if res["status"] is not None else f"ERR({res['error']})"
                print(f"  GET :{port} {path} [{cand_name}] -> {st} ({res['body_len']} B)")

    print(f"  Response changes vs no_header baseline: {len(changes)}")
    return {
        "candidates": [{"name": n, "value": v} for n, v in candidates],
        "probes": probes,
        "changes_vs_baseline": changes,
    }


def main() -> None:
    started_utc = datetime.now(timezone.utc).isoformat()
    step1 = run_step1()
    step2 = run_step2()
    step3 = run_step3(step2.get("parsed_json"))
    finished_utc = datetime.now(timezone.utc).isoformat()

    payload = {
        "started_utc": started_utc,
        "finished_utc": finished_utc,
        "target": "Pineapple (192.168.9.95 via 127.0.0.1:18008 / 127.0.0.1:18443)",
        "step1": step1,
        "step2": step2,
        "step3": step3,
    }

    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    OUT_PATH.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")
    print(f"=== Step 4: Saved raw results to {OUT_PATH} ===")


if __name__ == "__main__":
    main()
