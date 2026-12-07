import sys, time
sys.path.insert(0,"/tmp/castlaunch/lib/python3.12/site-packages")
import pychromecast
try:
    c = pychromecast.get_chromecast_from_host(
        ("192.168.9.95",8009,"e816af37-4340-7b04-70c3-5063007490b7",
         "Google Home Mini","Pineapple"))
    c.wait(15)
    print("app:", c.app_id, flush=True)
    try: c.quit_app()
    except Exception as e: print("quit:", e, flush=True)
    time.sleep(7)
    c.start_app("BA43060D")
    time.sleep(3)
    print("started", flush=True)
except Exception as e:
    print("launch_end (RequestTimeout is expected/benign):", type(e).__name__, flush=True)
