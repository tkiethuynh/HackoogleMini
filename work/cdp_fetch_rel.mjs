#!/usr/bin/env node
const host='192.168.9.96', port='9222';
const dir=process.argv[2], file=process.argv[3];
const targets=await (await fetch(`http://${host}:${port}/json`)).json();
const page=targets.find(t=>t.type==='page')||targets[0];
const ws=new WebSocket(page.webSocketDebuggerUrl); let id=0; const pending=new Map();
function send(m,p={}){return new Promise((res,rej)=>{const mid=++id;pending.set(mid,{res,rej});ws.send(JSON.stringify({id:mid,method:m,params:p}));});}
ws.addEventListener('message',ev=>{const m=JSON.parse(typeof ev.data==='string'?ev.data:ev.data.toString());if(m.id&&pending.has(m.id)){const p=pending.get(m.id);pending.delete(m.id);m.error?p.rej(new Error(JSON.stringify(m.error))):p.res(m.result);}});
await new Promise((res,rej)=>{ws.addEventListener('open',res);ws.addEventListener('error',rej);setTimeout(()=>rej(new Error('open timeout')),8000);});
try{
  await send('Page.navigate',{url:dir}); await new Promise(r=>setTimeout(r,300));
  const expr=`(async()=>{ try{ const r=await fetch(${JSON.stringify(file)}); return JSON.stringify({status:r.status,text:(await r.text()).slice(0,200000)}); }catch(e){ return JSON.stringify({err:String(e)}); } })()`;
  const r=await send('Runtime.evaluate',{expression:expr,returnByValue:true,awaitPromise:true});
  console.log(r.result&&r.result.value);
}catch(e){console.error('ERR',e.message);}
ws.close(); process.exit(0);
