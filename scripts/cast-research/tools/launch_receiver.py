#!/usr/bin/env python3
"""Launch the custom Cast receiver app on a target device via pychromecast."""
import argparse
from pathlib import Path
import sys
import time


def _ensure_venv_site_packages():
    """Prepend repo or main workspace .venv site-packages when run via system python3."""
    repo_root = Path(__file__).resolve().parents[3]
    for venv_dir in (repo_root / ".venv", Path("/home/ubuntu/ws/hackoogle-mini/.venv")):
        for sp in sorted(venv_dir.glob("lib/python*/site-packages")):
            sp_str = str(sp)
            if sp.is_dir() and sp_str not in sys.path:
                sys.path.insert(0, sp_str)


_ensure_venv_site_packages()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--host", default="192.168.9.95")
    parser.add_argument("--port", type=int, default=8009)
    parser.add_argument("--uuid", default="e816af37-4340-7b04-70c3-5063007490b7")
    parser.add_argument("--name", default="Pineapple")
    parser.add_argument("--app-id", default="BA43060D")
    args = parser.parse_args()

    import pychromecast

    try:
        c = pychromecast.get_chromecast_from_host(
            (args.host, args.port, args.uuid, "Google Home Mini", args.name)
        )
        c.wait(15)
        print("app:", c.app_id, flush=True)
        try:
            c.quit_app()
        except Exception as e:
            print("quit:", e, flush=True)
        time.sleep(7)
        c.start_app(args.app_id)
        time.sleep(3)
        print("started", flush=True)
    except Exception as e:
        print("launch_end (RequestTimeout is expected/benign):", type(e).__name__, flush=True)


if __name__ == "__main__":
    main()
