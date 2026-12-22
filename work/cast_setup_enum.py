#!/usr/bin/env python3
import sys, json, time, struct, socket
sys.path.insert(0,'scripts/cast-research')
import cast_launch as cl
IP='192.168.9.96'
sock=cl.connect(IP)
sock.sendall(cl.cast_message("urn:x-cast:com.google.cast.tp.connection","sender-0","receiver-0",json.dumps({"type":"CONNECT","userAgent":"probe"})))
time.sleep(0.3)
def send(payload):
    ns='urn:x-cast:com.google.cast.setup'
    sock.sendall(cl.cast_message(ns,'sender-0','receiver-0',json.dumps(payload)))
    time.sleep(0.25)
    sock.settimeout(0.7)
    out=[]
    while True:
        try:
            h=sock.recv(4)
            if len(h)<4: break
            n=struct.unpack('>I',h)[0]; body=b''
            while len(body)<n:
                c=sock.recv(n-len(body))
                if not c: break
                body+=c
            out.append(body)
        except socket.timeout: break
    return out
types=['eureka_info','get_app_device_id','get_local_authorization_token','get_log_report','get_logs','get_system_property','license','supported_locales','supported_timezones','configured_networks','scan_results','offer','bluetooth/status','bluetooth/get_bonded','bluetooth/scan_results','input/status','platform_setting/get','accessory/debug','audio/get_config','audio/get_default_config','audio/get_avail_processors','thread/get_network','get_logs']
for i,t in enumerate(types):
    payload={"request_id":100+i,"type":t,"data":{}}
    res=send(payload)
    print('===',t)
    for b in res:
        # extract JSON after payload
        try:
            idx=b.index(b'{'); print(' ', b[idx:idx+600].decode('utf-8','replace'))
        except Exception: print(' ', b[:200])
sock.close()
