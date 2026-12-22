import sys, json, time, struct, socket
sys.path.insert(0,'scripts/cast-research')
import cast_launch as cl
IP='192.168.9.96'
sock=cl.connect(IP)
sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.tp.connection","sender-0","receiver-0",json.dumps({"type":"CONNECT","userAgent":"probe"})))
time.sleep(0.3)
ns='urn:x-cast:com.google.cast.setup'
payload={"request_id":501,"type":"reboot","data":{"params":"now"}}
sock.sendall(cl.cast_message(ns,'sender-0','receiver-0',json.dumps(payload)))
time.sleep(1)
print('sent reboot now')
sock.close()
