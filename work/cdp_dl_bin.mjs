#!/usr/bin/env node
import fs from 'fs';
const host='192.168.9.96', port='9222';
const path=process.argv[2], name=process.argv[3], file=process.argv[4];
const b64=fs.readFileSync(file).toString('base64');
const targets=await (await fetch(`http://${host}:${port}/json`)).json();
const page=targets.find(t=>t.type==='page')||targets[0];
const ws=new WebSocket(page.webSocketDebuggerUrl); let id=0; const pending=new Map();
function send(m,p={}){return new Promise((res,rej)=>{const mid=++id;pending.set(mid,{res,rej});ws.send(JSON.stringify({id:mid,method:m,params:p}));});}
ws.addEventListener('message',ev=>{const m=JSON.parse(typeof ev.data==='string'?ev.data:ev.data.toString());if(m.id&&pending.has(m.id)){const p=pending.get(m.id);pending.delete(m.id);m.error?p.rej(new Error(JSON.stringify(m.error))):p.res(m.result);}});
await new Promise((res,rej)=>{ws.addEventListener('open',res);ws.addEventListener('error',rej);setTimeout(()=>rej(new Error('open timeout')),8000);});
try{
  await send('Page.setDownloadBehavior',{behavior:'allow',downloadPath:path});
  const expr=`(()=>{ const a=document.createElement('a'); a.href='data:application/octet-stream;base64,${b64}'; a.download=${JSON.stringify(name)}; document.body.appendChild(a); a.click(); return 'clicked'; })()`;
  const r=await send('Runtime.evaluate',{expression:expr,returnByValue:true});
  console.log(JSON.stringify(r));
  await new Promise(r=>setTimeout(r,1500));
}catch(e){console.error('ERR',e.message);}
ws.close(); process.exit(0);
