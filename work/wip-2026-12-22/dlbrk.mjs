import fs from 'fs';
const host='192.168.9.96', port='9222';
const t=(await (await fetch(`http://${host}:${port}/json`)).json()).find(x=>x.type==='page');
const ws=new WebSocket(t.webSocketDebuggerUrl); let id=0; const p=new Map();
function send(m,pr={},to=25000){return new Promise((r,j)=>{const i=++id;p.set(i,{r,j});ws.send(JSON.stringify({id:i,method:m,params:pr}));setTimeout(()=>{if(p.has(i)){p.delete(i);j(new Error('to '+m))}},to)})}
ws.addEventListener('message',e=>{const m=JSON.parse(typeof e.data==='string'?e.data:e.data.toString());if(m.id&&p.has(m.id)){const q=p.get(m.id);p.delete(m.id);m.error?q.j(new Error(JSON.stringify(m.error))):q.r(m.result)}});
await new Promise((r,j)=>{ws.addEventListener('open',r);ws.addEventListener('error',j);setTimeout(()=>j(new Error('open')),8000)});
try{ await send('Page.enable'); }catch(e){}
try{ await send('Page.setDownloadBehavior',{behavior:'allow',downloadPath:'/cache'}); console.log('dlpath=/cache'); }catch(e){ console.log('setdl err',e.message); }
try{
  const r=await send('Runtime.evaluate',{expression:fs.readFileSync(process.argv[2],'utf8'),awaitPromise:true,returnByValue:true});
  console.log('eval:',JSON.stringify(r.result&&r.result.value));
}catch(e){ console.log('eval err:',e.message); }
ws.close(); process.exit(0);
