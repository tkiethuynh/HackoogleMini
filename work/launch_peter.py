#!/usr/bin/env python3
import sys, json, time, struct, socket, ssl
sys.path.insert(0,'scripts/cast-research')
import cast_launch as cl
ip='192.168.9.96'
sock=cl.connect(ip)
sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.tp.connection","sender-0","receiver-0",json.dumps({"type":"CONNECT","userAgent":"probe"})))
time.sleep(0.4)
sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.receiver","sender-0","receiver-0",json.dumps({"type":"LAUNCH","appId":"BA43060D","requestId":10,"language":"en-US"})))
time.sleep(3)
sock.close()
print("launched")
