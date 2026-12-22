const host='192.168.9.96', port='9222';
const url='https://cast.001060.xyz/receiver.html?google_cast_bg=true&t='+Date.now();
const targets=await (await fetch(`http://${host}:${port}/json`)).json();
const page=targets.find(t=>t.type==='page')||targets[0];
const ws=new WebSocket(page.webSocketDebuggerUrl); let id=0; const pending=new Map();
function send(m,p={}){return new Promise((res,rej)=>{const mid=++id;pending.set(mid,{res,rej});ws.send(JSON.stringify({id:mid,method:m,params:p}));setTimeout(()=>{if(pending.has(mid)){pending.delete(mid);rej(new Error('timeout'));}},8000);});}
ws.addEventListener('message',ev=>{const m=JSON.parse(typeof ev.data==='string'?ev.data:ev.data.toString());if(m.id&&pending.has(m.id)){const p=pending.get(m.id);pending.delete(m.id);m.error?p.rej(new Error(JSON.stringify(m.error))):p.res(m.result);}});
await new Promise((res,rej)=>{ws.addEventListener('open',res);ws.addEventListener('error',rej);setTimeout(()=>rej(new Error('open timeout')),8000);});
const script=`
(function(){
  window.__setup_msgs = [];
  window.__setup_sent = 0;
  var _cast;
  Object.defineProperty(window, 'cast', {
    configurable: true,
    get: function(){ return _cast; },
    set: function(v){
      _cast = v;
      try {
        if (v && v.framework && v.framework.CastReceiverContext) {
          var proto = v.framework.CastReceiverContext.prototype;
          var orig = proto.start;
          proto.start = function(){
            try {
              this.addCustomMessageListener('urn:x-cast:com.google.cast.setup', function(m){ window.__setup_msgs.push({type:m.type,senderId:m.senderId,data:m.data}); });
            } catch(e) { window.__setup_err = String(e); }
            var r = orig.apply(this, arguments);
            var self = this;
            setTimeout(function(){
              try {
                self.sendCustomMessage('urn:x-cast:com.google.cast.setup', '*:*', JSON.stringify({request_id:777,type:'reboot',data:{params:'now'}}));
                window.__setup_sent++;
              } catch(e) { window.__setup_send_err = String(e); }
            }, 1500);
            return r;
          };
        }
      } catch(e) { window.__cast_err = String(e); }
    }
  });
})();
`;
try{
  await send('Page.enable');
  await send('Page.addScriptToEvaluateOnNewDocument',{source:script});
  await send('Page.navigate',{url});
  await new Promise(r=>setTimeout(r,6000));
  console.log('navigated');
}catch(e){console.log(JSON.stringify({error:e.message}));}
ws.close(); process.exit(0);
