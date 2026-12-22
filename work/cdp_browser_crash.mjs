#!/usr/bin/env node
const host='192.168.9.96', port='9222';
const v=await (await fetch(`http://${host}:${port}/json/version`)).json();
const ws=new WebSocket(v.webSocketDebuggerUrl); let id=0; const pending=new Map();
function send(m,p={}){return new Promise((res,rej)=>{const mid=++id;pending.set(mid,{res,rej});ws.send(JSON.stringify({id:mid,method:m,params:p}));});}
ws.addEventListener('message',ev=>{const m=JSON.parse(typeof ev.data==='string'?ev.data:ev.data.toString());if(m.id&&pending.has(m.id)){const p=pending.get(m.id);pending.delete(m.id);m.error?p.rej(new Error(JSON.stringify(m.error))):p.res(m.result);}});
await new Promise((res,rej)=>{ws.addEventListener('open',res);ws.addEventListener('error',rej);setTimeout(()=>rej(new Error('open timeout')),8000);});
try{ const r=await send('Browser.crash'); console.log('crash sent', JSON.stringify(r)); }catch(e){ console.log('crash err', e.message); }
ws.close(); process.exit(0);
