import sys, json, time, struct
sys.path.insert(0,'/home/ubuntu/ws/HackoogleMini/scripts/cast-research')
import cast_launch as cl
s=cl.connect('192.168.9.96')
s.sendall(cl.cast_message("urn:x-cast:com.google.cast.tp.connection","sender-0","receiver-0",json.dumps({"type":"CONNECT","userAgent":"probe"})))
time.sleep(0.3)
s.sendall(cl.cast_message("urn:x-cast:com.google.cast.receiver","sender-0","receiver-0",json.dumps({"type":"GET_STATUS","requestId":1})))
s.settimeout(2.0)
buf=b''
try:
    while True:
        d=s.recv(65536)
        if not d: break
        buf+=d
        if b'receiver_status' in buf.lower(): break
except Exception: pass
i=buf.find(b'{"requestId"')
while i>=0:
    try:
        j=json.loads(buf[i:buf.rfind(b'}')+1]); break
    except Exception:
        i=buf.find(b'{"requestId"',i+1)
apps=None
try:
    st=j['status']; apps=st.get('applications'); print('apps',json.dumps(apps)); print('vol',st.get('volume'))
except Exception as e: print('parse err',e, buf[:300])
s.close()
