#!/usr/bin/env node
const host='192.168.9.96', port='9222';
const url=process.argv[2];
const targets=await (await fetch(`http://${host}:${port}/json/list`)).json();
const page=targets.find(t=>t.type==='page')||targets[0];
if(!page){ console.log('NO TARGET'); process.exit(0); }
const ws=new WebSocket(page.webSocketDebuggerUrl); let id=0; const pending=new Map();
function send(m,p={}){return new Promise((res,rej)=>{const mid=++id;pending.set(mid,{res,rej});ws.send(JSON.stringify({id:mid,method:m,params:p}));});}
ws.addEventListener('message',ev=>{const m=JSON.parse(typeof ev.data==='string'?ev.data:ev.data.toString());if(m.id&&pending.has(m.id)){const p=pending.get(m.id);pending.delete(m.id);m.error?p.rej(new Error(JSON.stringify(m.error))):p.res(m.result);}});
await new Promise((res,rej)=>{ws.addEventListener('open',res);ws.addEventListener('error',rej);setTimeout(()=>rej(new Error('open timeout')),8000);});
try{
  ws.send(JSON.stringify({id:++id,method:'Page.navigate',params:{url}}));
  await new Promise(r=>setTimeout(r,100));
  const r=await send('Runtime.evaluate',{expression:'JSON.stringify({href:location.href,text:document.body?document.body.innerText.slice(0,5000):null})',returnByValue:true});
  console.log(r.result&&r.result.value);
}catch(e){console.error('ERR',e.message);}
ws.close(); process.exit(0);
