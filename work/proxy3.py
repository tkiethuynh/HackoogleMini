import socket, ssl, threading, time, struct, os, sys, select, re
ROOT="/home/tkiethuynh/mitm"
LOG=os.path.join(ROOT,"mitm.log")
CERT=os.path.join(ROOT,"chain.pem"); KEY=os.path.join(ROOT,"key.pem")
def log(msg):
    with open(LOG,"a") as f: f.write("%s %s\n"%(time.strftime("%H:%M:%S"),msg))
def orig_dst(sock):
    try:
        data=sock.getsockopt(socket.SOL_IP, 80, 16)
        port=struct.unpack("!H", data[2:4])[0]; ip=data[4:8]
        return socket.inet_ntoa(ip), port
    except Exception: return None, None
def read_until(sock, marker):
    buf=b""
    while marker not in buf:
        d=sock.recv(65536)
        if not d: break
        buf+=d
    return buf
def read_http_request(sock):
    buf=read_until(sock,b"\r\n\r\n")
    if b"\r\n\r\n" not in buf: return None,None,None,None
    head,rest=buf.split(b"\r\n\r\n",1)
    lines=head.split(b"\r\n")
    first=lines[0].decode("latin1","replace")
    parts=first.split()
    method=parts[0] if parts else ""
    path=parts[1] if len(parts)>1 else ""
    clen=0
    for l in lines[1:]:
        if l.lower().startswith(b"content-length:"):
            try: clen=int(l.split(b":",1)[1].strip())
            except: pass
    body=rest
    while len(body)<clen:
        d=sock.recv(clen-len(body))
        if not d: break
        body+=d
    return (head+b"\r\n\r\n", method, path, body[:clen])
def read_http_response(sock):
    buf=read_until(sock,b"\r\n\r\n")
    if b"\r\n\r\n" not in buf: return None,None
    head,rest=buf.split(b"\r\n\r\n",1)
    lines=head.split(b"\r\n")
    clen=None; chunked=False
    for l in lines[1:]:
        ll=l.lower()
        if ll.startswith(b"content-length:"):
            try: clen=int(l.split(b":",1)[1].strip())
            except: pass
        if ll.startswith(b"transfer-encoding:") and b"chunked" in ll: chunked=True
    body=rest
    if chunked:
        while True:
            try:
                out=b""; i=0
                while True:
                    j=body.find(b"\r\n",i)
                    if j<0: raise ValueError("need more")
                    size=int(body[i:j].split(b";")[0],16)
                    i=j+2
                    if size==0:
                        if len(body)<i+2: raise ValueError("need more")
                        return head+b"\r\n\r\n", out
                    if len(body)<i+size+2: raise ValueError("need more")
                    out+=body[i:i+size]; i+=size+2
            except ValueError:
                d=sock.recv(65536)
                if not d: return head+b"\r\n\r\n", body
                body+=d
    else:
        if clen is not None:
            while len(body)<clen:
                d=sock.recv(65536)
                if not d: break
                body+=d
            body=body[:clen]
        else:
            while True:
                d=sock.recv(65536)
                if not d: break
                body+=d
    return head+b"\r\n\r\n", body
def serve_bytes(tls, body, ctype):
    hdr=b"HTTP/1.1 200 OK\r\nContent-Type: "+ctype.encode()+b"\r\nContent-Length: "+str(len(body)).encode()+b"\r\nConnection: close\r\n\r\n"
    tls.sendall(hdr+body)
def handle_intercept(tls, host):
    req=read_http_request(tls)
    if not req[0]: tls.close(); return
    head,method,path,body=req
    log("REQ %s %s %s len=%d"%(host,method,path,len(body)))
    if host=="clients3.google.com" and "baseconfig" in path and os.path.isfile(os.path.join(ROOT,"baseconfig_mod.bin")):
        data=open(os.path.join(ROOT,"baseconfig_mod.bin"),"rb").read()
        serve_bytes(tls,data,"application/protobuf"); log("SERVED baseconfig_mod %d bytes"%len(data)); tls.close(); return
    if host=="tools.google.com" and path.startswith("/service/update2/json"):
        body=open(os.path.join(ROOT,"omaha.json"),"rb").read()
        serve_bytes(tls,body,"application/json; charset=utf-8"); log("SERVED omaha_offer %d bytes"%len(body)); tls.close(); return
    if host=="tools.google.com" and path.split("?")[0]=="/ota.zip":
        data=open(os.path.join(ROOT,"ota.zip"),"rb").read()
        serve_bytes(tls,data,"application/zip"); log("SERVED ota.zip %d bytes"%len(data)); tls.close(); return
    try:
        up=socket.create_connection((host,443),timeout=10)
        uctx=ssl._create_unverified_context(); uctx.set_alpn_protocols(["http/1.1"])
        uptls=uctx.wrap_socket(up,server_hostname=host)
        uptls.sendall(head+body)
        rhead,rbody=read_http_response(uptls)
        uptls.close()
    except Exception as e:
        log("UPERR %s %s"%(host,e)); tls.close(); return
    if rhead is None: tls.close(); return
    if "baseconfig" in path:
        open(os.path.join(ROOT,"baseconfig_device.bin"),"wb").write(rbody)
        log("SAVED baseconfig %d bytes"%len(rbody))
    lines=rhead.split(b"\r\n")
    status=lines[0]
    newlines=[status]
    for l in lines[1:]:
        if not l: continue
        if l.lower().startswith(b"transfer-encoding:"): continue
        if l.lower().startswith(b"content-length:"): continue
        newlines.append(l)
    newlines.append(b"Content-Length: %d"%len(rbody))
    tls.sendall(b"\r\n".join(newlines)+b"\r\n\r\n"+rbody)
    tls.close()
def relay(a,b,label):
    try:
        ca=0; cb=0
        while True:
            r,_,_=select.select([a,b],[],[],30)
            if not r: break
            for s in r:
                d=s.recv(65536)
                if not d: return
                if s is a and ca<8:
                    log("C2S %s#%d %r"%(label, ca, d[:800])); ca+=1
                elif s is b and cb<8:
                    log("S2C %s#%d %r"%(label, cb, d[:800])); cb+=1
                (b if s is a else a).sendall(d)
    except Exception: pass
    finally:
        try: a.close()
        except: pass
        try: b.close()
        except: pass
def handle_tls(conn, addr):
    od_ip,od_port=orig_dst(conn)
    ctx=ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    ctx.load_cert_chain(CERT,KEY)
    ctx.set_alpn_protocols(["http/1.1"])
    sni=[None]
    def cb(sock, name, c):
        sni[0]=name
        log("SNI %s from %s orig=%s:%s"%(name, addr[0], od_ip, od_port))
    ctx.sni_callback=cb
    try:
        tls=ctx.wrap_socket(conn, server_side=True)
    except Exception as e:
        log("TLSERR %s %s"%(addr[0],e)); conn.close(); return
    host=sni[0] or od_ip
    if host in ("clients3.google.com","tools.google.com"):
        handle_intercept(tls, host); return
    try:
        up=socket.create_connection((host,443),timeout=10)
        uctx=ssl._create_unverified_context(); uctx.set_alpn_protocols(["http/1.1"])
        uptls=uctx.wrap_socket(up, server_hostname=host)
    except Exception as e:
        log("UPERR %s %s"%(host,e)); tls.close(); return
    relay(tls, uptls, host)
def handle_http(conn, addr):
    od_ip,od_port=orig_dst(conn)
    try:
        up=socket.create_connection((od_ip or "192.168.9.1", od_port or 80),timeout=10)
    except Exception as e:
        log("HTTPUPERR %s"%e); conn.close(); return
    relay(conn, up, "http:%s"%(od_ip or "?"))
def serve(port, fn):
    s=socket.socket(); s.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1); s.bind(("0.0.0.0",port)); s.listen(64)
    log("listen %d"%port)
    while True:
        c,a=s.accept()
        threading.Thread(target=fn,args=(c,a),daemon=True).start()
if __name__=="__main__":
    threading.Thread(target=serve,args=(9443,handle_tls),daemon=True).start()
    threading.Thread(target=serve,args=(9080,handle_http),daemon=True).start()
    while True: time.sleep(60)
