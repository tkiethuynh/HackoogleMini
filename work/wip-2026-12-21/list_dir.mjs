const host='192.168.9.96', port='9222';
const url=process.argv[2];
const wait=parseInt(process.argv[3]||'2500');
const targets=await (await fetch(`http://${host}:${port}/json`)).json();
const page=targets.find(t=>t.type==='page')||targets[0];
const ws=new WebSocket(page.webSocketDebuggerUrl); let id=0; const pending=new Map();
function send(m,p={},to=10000){return new Promise((res,rej)=>{const mid=++id;pending.set(mid,{res,rej});ws.send(JSON.stringify({id:mid,method:m,params:p}));setTimeout(()=>{if(pending.has(mid)){pending.delete(mid);rej(new Error('timeout '+m));}},to);});}
ws.addEventListener('message',ev=>{const m=JSON.parse(typeof ev.data==='string'?ev.data:ev.data.toString());if(m.id&&pending.has(m.id)){const p=pending.get(m.id);pending.delete(m.id);m.error?p.rej(new Error(JSON.stringify(m.error))):p.res(m.result);}});
await new Promise((res,rej)=>{ws.addEventListener('open',res);ws.addEventListener('error',rej);setTimeout(()=>rej(new Error('open timeout')),8000);});
try{
  await send('Page.navigate',{url});
  await new Promise(r=>setTimeout(r,wait));
  const r=await send('Runtime.evaluate',{expression:'JSON.stringify({href:location.href,html:document.documentElement?document.documentElement.outerHTML.slice(0,200000):null})',returnByValue:true});
  const d=JSON.parse(r.result.value);
  const names=[...d.html.matchAll(/addRow\("([^"]+)"/g)].map(m=>m[1]);
  console.log(JSON.stringify({href:d.href,names}));
}catch(e){console.log(JSON.stringify({error:e.message}));}
ws.close(); process.exit(0);
