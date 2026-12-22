#!/usr/bin/env node
const host='192.168.9.96', port='9222';
const url=process.argv[2];
const targets=await (await fetch(`http://${host}:${port}/json`)).json();
const page=targets.find(t=>t.type==='page')||targets[0];
const ws=new WebSocket(page.webSocketDebuggerUrl); let id=0; const pending=new Map();
function send(m,p={}){return new Promise((res,rej)=>{const mid=++id;pending.set(mid,{res,rej});ws.send(JSON.stringify({id:mid,method:m,params:p}));});}
ws.addEventListener('message',ev=>{const m=JSON.parse(typeof ev.data==='string'?ev.data:ev.data.toString());if(m.id&&pending.has(m.id)){const p=pending.get(m.id);pending.delete(m.id);m.error?p.rej(new Error(JSON.stringify(m.error))):p.res(m.result);}});
await new Promise((res,rej)=>{ws.addEventListener('open',res);ws.addEventListener('error',rej);setTimeout(()=>rej(new Error('open timeout')),8000);});
try{
  await send('Page.navigate',{url});
  let last=null;
  for(let i=0;i<20;i++){
    await new Promise(r=>setTimeout(r,100));
    try{
      const r=await send('Runtime.evaluate',{expression:'JSON.stringify({href:location.href,ready:document.readyState,ctype:document.contentType,text:document.body?document.body.innerText.slice(0,200000):null,html:document.documentElement?document.documentElement.outerHTML.slice(0,200000):null})',returnByValue:true});
      const v=r.result&&r.result.value;
      if(v){ last=JSON.parse(v); if(last.href===url && (last.ready==='complete') && ((last.text&&last.text.length>0)||(last.html&&last.html.length>100))){ console.log(v); process.exit(0); } }
    }catch(e){}
  }
  if(last && last.href===url){ console.log(JSON.stringify(last)); process.exit(0); }
  console.log('MISMATCH');
}catch(e){console.error('ERR',e.message);}
ws.close(); process.exit(0);
