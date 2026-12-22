import sys, json, time, struct, socket
sys.path.insert(0,'scripts/cast-research')
import cast_launch as cl
IP='192.168.9.96'
sock=cl.connect(IP)
sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.tp.connection","sender-0","receiver-0",json.dumps({"type":"CONNECT","userAgent":"probe"})))
time.sleep(0.3)
# get status
sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.receiver","sender-0","receiver-0",json.dumps({"type":"GET_STATUS","requestId":1})))
time.sleep(0.5)
sock.settimeout(1.0)
sid=None
try:
    while True:
        h=sock.recv(4)
        if len(h)<4: break
        n=struct.unpack('>I',h)[0]; body=b''
        while len(body)<n:
            c=sock.recv(n-len(body))
            if not c: break
            body+=c
        if b'sessionId' in body:
            j=json.loads(body[body.index(b'{'):])
            apps=j.get('status',{}).get('applications',[])
            if apps: sid=apps[0].get('sessionId')
except Exception as e:
    pass
print('sid',sid)
if sid:
    sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.receiver","sender-0","receiver-0",json.dumps({"type":"STOP","sessionId":sid,"requestId":2})))
    time.sleep(1)
sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.receiver","sender-0","receiver-0",json.dumps({"type":"LAUNCH","appId":"BA43060D","requestId":3,"language":"en-US"})))
time.sleep(3)
sock.close()
print('relaunched')
