#!/usr/bin/env python3
"""CDP-free Cast receiver crash loop for Peter (192.168.9.96).

Each cycle:
  1. Cast V2 CONNECT + GET_STATUS, STOP any running app session.
  2. LAUNCH app BA43060D (the receiver page served by mido).
  3. Poll mido's access.log for the page's /log beacons (page_loaded, pid, ...).
  4. Let the page crash the renderer (or run the execveat thread payload in
     --mode thread), then repeat.

The receiver page is work/wip-2026-12-21/receiver_loop.html.  It reads its mode
from GET /mode on mido (or ?mode=... on the page URL); this script writes
~/cast-srv/mode on mido before starting.  mido's server.py must serve /mode
(one-line route) for remote mode selection; otherwise the page defaults to
crash mode.

Usage:
  python3 work/wip-2026-12-21/cast_crash_loop.py --cycles 10
  python3 work/wip-2026-12-21/cast_crash_loop.py --cycles 0 --mode thread
"""
import argparse
import contextlib
import io
import json
import re
import socket
import struct
import subprocess
import sys
import threading
import time
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO / "scripts" / "cast-research"))
import cast_launch as cl  # noqa: E402

DEFAULT_DEVICE = "192.168.9.96"
DEFAULT_APP_ID = "BA43060D"
DEFAULT_MIDO_HOST = "mido"
DEFAULT_MIDO_LOG = "~/cast-srv/access.log"
DEFAULT_MIDO_MODE = "~/cast-srv/mode"
DEFAULT_ROOT_RE = r"(GET|POST) /root\b|ROOT_BEACON|root_beacon"


def log(msg):
    print(msg, flush=True)


def ssh_mido(host, cmd, timeout=8):
    try:
        p = subprocess.run(
            ["ssh", "-o", "BatchMode=yes", host, cmd],
            capture_output=True,
            text=True,
            timeout=timeout,
        )
        return p.stdout
    except Exception as e:
        log(f"WARN ssh {host} failed: {e}")
        return ""


def mido_line_count(host, path):
    out = ssh_mido(host, f"wc -l < {path}")
    try:
        return int(out.strip().split()[0])
    except Exception:
        return 0


def mido_read_from(host, path, start_line):
    # start_line is the line count before the cycle; read only lines after it.
    if start_line <= 0:
        cmd = f"tail -n 300 {path}"
    else:
        cmd = f"tail -n +{start_line + 1} {path}"
    return ssh_mido(host, cmd).splitlines()


def mido_set_mode(host, path, mode):
    # mode is one of crash/thread/none/pid; no shell metacharacters.
    ssh_mido(host, f"printf '%s' '{mode}' > {path}")


def parse_log_beacon(line):
    marker = "POST /log "
    idx = line.find(marker)
    if idx < 0:
        return None
    try:
        obj = json.loads(line[idx + len(marker):])
        return obj if isinstance(obj, dict) else None
    except Exception:
        return None


def recv_json(sock, timeout):
    sock.settimeout(max(0.05, timeout))
    try:
        hdr = sock.recv(4)
        if len(hdr) < 4:
            return None
        n = struct.unpack(">I", hdr)[0]
        body = b""
        while len(body) < n:
            chunk = sock.recv(n - len(body))
            if not chunk:
                break
            body += chunk
        idx = body.find(b"{")
        if idx >= 0:
            return json.loads(body[idx:].decode("utf-8", "replace"))
    except Exception:
        return None
    return None


def wait_status(sock, timeout):
    end = time.time() + timeout
    while time.time() < end:
        msg = recv_json(sock, end - time.time())
        if msg is None:
            continue
        if msg.get("type") == "RECEIVER_STATUS" or "status" in msg:
            return msg
    return None


def wait_no_app(sock, timeout):
    end = time.time() + timeout
    while time.time() < end:
        msg = wait_status(sock, end - time.time())
        if msg is None:
            return None
        apps = msg.get("status", {}).get("applications", [])
        if not apps:
            return msg
    return None


def wait_app(sock, app_id, timeout):
    end = time.time() + timeout
    while time.time() < end:
        msg = wait_status(sock, end - time.time())
        if msg is None:
            return None
        apps = msg.get("status", {}).get("applications", [])
        if any(a.get("appId") == app_id for a in apps):
            return msg
    return None


def cast_stop_and_launch(device, app_id, stop_timeout, launch_timeout):
    """STOP the current app session (if any) and LAUNCH app_id.

    Returns (launched_status, launch_start_line) where launch_start_line is
    the mido access.log line count taken immediately before LAUNCH.
    """
    err_buf = io.StringIO()
    try:
        with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(err_buf):
            sock = cl.connect(device)
    except Exception:
        msg = err_buf.getvalue().strip()
        if msg:
            log(msg)
        raise
    try:
        sock.sendall(cl.cast_message(
            "urn:x-cast:com.google.cast.tp.connection", "sender-0", "receiver-0",
            json.dumps({"type": "CONNECT", "userAgent": "crash-loop"})))
        time.sleep(0.2)
        sock.sendall(cl.cast_message(
            "urn:x-cast:com.google.cast.receiver", "sender-0", "receiver-0",
            json.dumps({"type": "GET_STATUS", "requestId": 1})))
        status = wait_status(sock, 2.0)
        apps = status.get("status", {}).get("applications", []) if status else []
        for app in apps:
            sid = app.get("sessionId")
            if sid:
                sock.sendall(cl.cast_message(
                    "urn:x-cast:com.google.cast.receiver", "sender-0", "receiver-0",
                    json.dumps({"type": "STOP", "sessionId": sid, "requestId": 2})))
        if apps:
            wait_no_app(sock, stop_timeout)
            time.sleep(0.5)
        # Record the log position immediately before LAUNCH so old heartbeats
        # from the previous page are not mistaken for the new page.
        start_line = mido_line_count(MIDO_HOST, MIDO_LOG)
        sock.sendall(cl.cast_message(
            "urn:x-cast:com.google.cast.receiver", "sender-0", "receiver-0",
            json.dumps({"type": "LAUNCH", "appId": app_id, "requestId": 3,
                        "language": "en-US"})))
        launched = wait_app(sock, app_id, launch_timeout)
        return launched, start_line
    finally:
        sock.close()


class MidoTcpListener:
    """One-shot `nc -l -p PORT` on mido, run in a background thread."""

    def __init__(self, host, port, timeout):
        self.host = host
        self.port = port
        self.timeout = timeout
        self.out = ""
        self._thread = threading.Thread(target=self._run, daemon=True)
        self._thread.start()

    def _run(self):
        try:
            p = subprocess.run(
                ["ssh", "-o", "BatchMode=yes", self.host,
                 f"timeout {self.timeout} nc -l -p {self.port}"],
                capture_output=True, text=True, timeout=self.timeout + 3)
            self.out = p.stdout.strip()
        except Exception:
            self.out = ""

    def finish(self, wait):
        self._thread.join(timeout=wait)
        return self.out


def main():
    global MIDO_HOST, MIDO_LOG, MIDO_MODE
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--device", default=DEFAULT_DEVICE)
    ap.add_argument("--app-id", default=DEFAULT_APP_ID)
    ap.add_argument("--mido-host", default=DEFAULT_MIDO_HOST)
    ap.add_argument("--mido-log", default=DEFAULT_MIDO_LOG)
    ap.add_argument("--mido-mode-file", default=DEFAULT_MIDO_MODE)
    ap.add_argument("--cycles", type=int, default=1,
                    help="number of cycles; 0 means run until interrupted")
    ap.add_argument("--mode", choices=["crash", "thread", "none", "pid"],
                    default="crash",
                    help="receiver page mode (written to mido's mode file)")
    ap.add_argument("--no-set-mode", action="store_true",
                    help="do not write mido's mode file")
    ap.add_argument("--load-timeout", type=float, default=15.0)
    ap.add_argument("--stop-timeout", type=float, default=5.0)
    ap.add_argument("--launch-timeout", type=float, default=5.0)
    ap.add_argument("--crash-wait", type=float, default=1.5)
    ap.add_argument("--thread-wait", type=float, default=4.0)
    ap.add_argument("--poll-interval", type=float, default=0.3)
    ap.add_argument("--root-beacon-regex", default=DEFAULT_ROOT_RE)
    ap.add_argument("--root-beacon-port", type=int, default=4444,
                    help="mido TCP port to listen on in thread mode (0=off)")
    ap.add_argument("--stop-on-root", action="store_true", default=True)
    ap.add_argument("--no-stop-on-root", dest="stop_on_root", action="store_false")
    ap.add_argument("--log-file", default=None)
    args = ap.parse_args()

    MIDO_HOST = args.mido_host
    MIDO_LOG = args.mido_log
    MIDO_MODE = args.mido_mode_file
    root_re = re.compile(args.root_beacon_regex)

    logf = open(args.log_file, "a") if args.log_file else None

    def emit(msg):
        log(msg)
        if logf:
            logf.write(msg + "\n")
            logf.flush()

    if not args.no_set_mode:
        mido_set_mode(MIDO_HOST, MIDO_MODE, args.mode)
        emit(f"set mido mode file {MIDO_MODE} = {args.mode}")

    cycle = 0
    root_found = False
    while args.cycles == 0 or cycle < args.cycles:
        emit(f"=== cycle {cycle} mode={args.mode} ===")
        cycle_start_ms = int(time.time() * 1000)
        try:
            launched, start_line = cast_stop_and_launch(
                args.device, args.app_id, args.stop_timeout, args.launch_timeout)
        except Exception as e:
            emit(f"cycle {cycle}: Cast STOP/LAUNCH failed: {e}")
            cycle += 1
            time.sleep(2.0)
            continue
        if launched:
            apps = launched.get("status", {}).get("applications", [])
            sid = apps[0].get("sessionId") if apps else None
            emit(f"cycle {cycle}: launched app={args.app_id} session={sid}")
        else:
            emit(f"cycle {cycle}: WARN LAUNCH status not seen within "
                 f"{args.launch_timeout}s")

        seen = set()
        pid_obj = None
        root_line = None
        deadline = time.time() + args.load_timeout
        while time.time() < deadline:
            for line in mido_read_from(MIDO_HOST, MIDO_LOG, start_line):
                if line in seen:
                    continue
                seen.add(line)
                obj = parse_log_beacon(line)
                if obj:
                    ev = obj.get("event")
                    fresh = obj.get("t", 0) >= cycle_start_ms - 5000
                    if ev in ("page_loaded", "pid", "thread_start", "thread_ret") and fresh:
                        emit(f"cycle {cycle}: beacon {ev} "
                             f"{json.dumps(obj, sort_keys=True)}")
                    if ev == "pid" and fresh:
                        pid_obj = obj
                if root_re.search(line):
                    root_line = line
                    emit(f"cycle {cycle}: ROOT BEACON {line}")
            if pid_obj or root_line:
                break
            time.sleep(args.poll_interval)

        if not pid_obj and not root_line:
            emit(f"cycle {cycle}: WARN no pid beacon within {args.load_timeout}s")

        # In thread mode, listen for a root TCP beacon while the payload runs.
        listener = None
        if args.mode == "thread" and args.root_beacon_port > 0:
            listener = MidoTcpListener(
                MIDO_HOST, args.root_beacon_port, args.thread_wait + 2.0)

        wait = args.thread_wait if args.mode == "thread" else args.crash_wait
        end = time.time() + wait
        while time.time() < end:
            for line in mido_read_from(MIDO_HOST, MIDO_LOG, start_line):
                if line in seen:
                    continue
                seen.add(line)
                obj = parse_log_beacon(line)
                if (obj and obj.get("event") in ("thread_start", "thread_ret")
                        and obj.get("t", 0) >= cycle_start_ms - 5000):
                    emit(f"cycle {cycle}: beacon {obj.get('event')} "
                         f"{json.dumps(obj, sort_keys=True)}")
                if root_re.search(line):
                    root_line = line
                    emit(f"cycle {cycle}: ROOT BEACON {line}")
            if root_line:
                break
            time.sleep(args.poll_interval)

        if listener:
            out = listener.finish(wait=3.0)
            if out:
                root_line = out
                emit(f"cycle {cycle}: ROOT TCP BEACON {out!r}")

        if root_line:
            root_found = True
            if args.stop_on_root:
                emit(f"cycle {cycle}: root beacon found; stopping")
                break
        cycle += 1

    if logf:
        logf.close()
    emit(f"done cycles={cycle} root_found={root_found}")


if __name__ == "__main__":
    main()
