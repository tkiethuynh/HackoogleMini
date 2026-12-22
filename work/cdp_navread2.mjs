#!/usr/bin/env node
const host = process.argv.includes('--host') ? process.argv[process.argv.indexOf('--host')+1] : '192.168.9.96';
const port = process.argv.includes('--port') ? process.argv[process.argv.indexOf('--port')+1] : '9222';
const url = process.argv[2];
const backIdx = process.argv.indexOf('--back');
const back = backIdx>=0 ? process.argv[backIdx+1] : null;
const targets = await (await fetch(`http://${host}:${port}/json`)).json();
const page = targets.find(t=>t.type==='page') || targets[0];
const ws = new WebSocket(page.webSocketDebuggerUrl);
let id=0; const pending=new Map();
function send(method, params={}) { return new Promise((res,rej)=>{ const mid=++id; pending.set(mid,{res,rej}); ws.send(JSON.stringify({id:mid,method,params})); }); }
ws.addEventListener('message', ev=>{ const m=JSON.parse(typeof ev.data==='string'?ev.data:ev.data.toString()); if(m.id&&pending.has(m.id)){ const p=pending.get(m.id); pending.delete(m.id); m.error?p.rej(new Error(JSON.stringify(m.error))):p.res(m.result); } });
await new Promise((res,rej)=>{ ws.addEventListener('open',res); ws.addEventListener('error',rej); setTimeout(()=>rej(new Error('open timeout')),8000); });
try {
  const nav = await send('Page.navigate',{url});
  await new Promise(r=>setTimeout(r,2000));
  const r = await send('Runtime.evaluate',{expression:`JSON.stringify({href:location.href,title:document.title,ctype:document.contentType,body:document.body?document.body.innerText.slice(0,2000):null,html:document.documentElement?document.documentElement.outerHTML.slice(0,500):null})`, returnByValue:true});
  console.log(r.result && r.result.value);
  if (back) { await send('Page.navigate',{url:back}); await new Promise(r=>setTimeout(r,1500)); }
} catch(e) { console.error('ERR', e.message); }
ws.close(); process.exit(0);
