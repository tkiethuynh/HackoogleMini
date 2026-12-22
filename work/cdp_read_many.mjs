#!/usr/bin/env node
// usage: node cdp_read_many.mjs url1 url2 ...
const host='192.168.9.96', port='9222';
const urls=process.argv.slice(2);
const targets=await (await fetch(`http://${host}:${port}/json`)).json();
const page=targets.find(t=>t.type==='page')||targets[0];
const ws=new WebSocket(page.webSocketDebuggerUrl); let id=0; const pending=new Map();
function send(m,p={}){return new Promise((res,rej)=>{const mid=++id;pending.set(mid,{res,rej});ws.send(JSON.stringify({id:mid,method:m,params:p}));});}
ws.addEventListener('message',ev=>{const m=JSON.parse(typeof ev.data==='string'?ev.data:ev.data.toString());if(m.id&&pending.has(m.id)){const p=pending.get(m.id);pending.delete(m.id);m.error?p.rej(new Error(JSON.stringify(m.error))):p.res(m.result);}});
await new Promise((res,rej)=>{ws.addEventListener('open',res);ws.addEventListener('error',rej);setTimeout(()=>rej(new Error('open timeout')),8000);});
for(const url of urls){
  try{
    await send('Page.navigate',{url}); await new Promise(r=>setTimeout(r,900));
    const r=await send('Runtime.evaluate',{expression:'JSON.stringify({href:location.href,ctype:document.contentType,text:document.body?document.body.innerText.slice(0,20000):null,html:document.documentElement?document.documentElement.outerHTML.slice(0,20000):null})',returnByValue:true});
    console.log('=== '+url); console.log(r.result&&r.result.value);
  }catch(e){ console.log('=== '+url+' ERR '+e.message); }
}
ws.close(); process.exit(0);
