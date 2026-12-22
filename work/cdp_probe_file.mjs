#!/usr/bin/env node
const host='192.168.9.96', port='9222';
const targets=await (await fetch(`http://${host}:${port}/json`)).json();
const page=targets.find(t=>t.type==='page')||targets[0];
const ws=new WebSocket(page.webSocketDebuggerUrl); let id=0; const pending=new Map();
function send(m,p={}){return new Promise((res,rej)=>{const mid=++id;pending.set(mid,{res,rej});ws.send(JSON.stringify({id:mid,method:m,params:p}));});}
ws.addEventListener('message',ev=>{const m=JSON.parse(typeof ev.data==='string'?ev.data:ev.data.toString());if(m.id&&pending.has(m.id)){const p=pending.get(m.id);pending.delete(m.id);m.error?p.rej(new Error(JSON.stringify(m.error))):p.res(m.result);}});
await new Promise((res,rej)=>{ws.addEventListener('open',res);ws.addEventListener('error',rej);setTimeout(()=>rej(new Error('open timeout')),8000);});
try{
  const url='file:///proc/version';
  await send('Page.navigate',{url}); await new Promise(r=>setTimeout(r,1500));
  const tree=await send('Page.getResourceTree');
  console.log('tree', JSON.stringify(tree).slice(0,500));
  const frameId=tree.frameTree.frame.id;
  try{ const rc=await send('Page.getResourceContent',{frameId,url}); console.log('resourceContent', JSON.stringify(rc).slice(0,1000)); }catch(e){ console.log('rc err', e.message); }
  try{ const snap=await send('Page.captureSnapshot',{format:'mhtml'}); console.log('snapshot', (snap.data||'').slice(0,1000)); }catch(e){ console.log('snap err', e.message); }
  try{ const r=await send('Runtime.evaluate',{expression:'JSON.stringify({body:document.body?document.body.innerText:null,html:document.documentElement.outerHTML})',returnByValue:true}); console.log('eval', r.result&&r.result.value); }catch(e){ console.log('eval err', e.message); }
}catch(e){console.error('ERR',e.message);}
ws.close(); process.exit(0);
