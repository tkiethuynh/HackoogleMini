#!/usr/bin/env python3
import sys, json, time, struct, socket
sys.path.insert(0,'scripts/cast-research')
import cast_launch as cl
IP='192.168.9.96'
sock=cl.connect(IP)
sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.tp.connection","sender-0","receiver-0",json.dumps({"type":"CONNECT","userAgent":"probe"})))
time.sleep(0.3)
sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.receiver","sender-0","receiver-0",json.dumps({"type":"LAUNCH","appId":"BA43060D","requestId":1,"language":"en-US"})))
end=time.time()+int(sys.argv[1] if len(sys.argv)>1 else 60)
sock.settimeout(1.0)
last_ping=time.time()
while time.time()<end:
    if time.time()-last_ping>5:
        try:
            sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.tp.heartbeat","sender-0","receiver-0",json.dumps({"type":"PING"})))
        except Exception as e:
            print('ping err',e); break
        last_ping=time.time()
    try:
        h=sock.recv(4)
        if len(h)<4: break
        n=struct.unpack('>I',h)[0]; body=b''
        while len(body)<n:
            c=sock.recv(n-len(body))
            if not c: break
            body+=c
    except socket.timeout: pass
    except Exception as e:
        print('recv err',e); break
sock.close()
