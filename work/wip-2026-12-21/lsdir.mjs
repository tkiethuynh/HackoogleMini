const host='192.168.9.96', port='9222';
const url=process.argv[2], wait=parseInt(process.argv[3]||'1200');
const targets=await (await fetch(`http://${host}:${port}/json`)).json();
const page=targets.find(t=>t.type==='page')||targets[0];
const ws=new WebSocket(page.webSocketDebuggerUrl); let id=0; const pending=new Map();
function send(m,p={},to=15000){return new Promise((res,rej)=>{const mid=++id;pending.set(mid,{res,rej});ws.send(JSON.stringify({id:mid,method:m,params:p}));setTimeout(()=>{if(pending.has(mid)){pending.delete(mid);rej(new Error('timeout '+m));}},to);});}
ws.addEventListener('message',ev=>{const s=typeof ev.data==='string'?ev.data:ev.data.toString();const m=JSON.parse(s);if(m.id&&pending.has(m.id)){const p=pending.get(m.id);pending.delete(m.id);m.error?p.rej(new Error(JSON.stringify(m.error))):p.res(m.result);}});
await new Promise((res,rej)=>{ws.addEventListener('open',res);ws.addEventListener('error',rej);setTimeout(()=>rej(new Error('open timeout')),8000);});
try{
  await send('Page.navigate',{url});
  await new Promise(r=>setTimeout(r,wait));
  const r=await send('Runtime.evaluate',{expression:'[...document.querySelectorAll("a")].map(a=>a.getAttribute("href")||a.textContent).join("\\n")',returnByValue:true});
  console.log(JSON.stringify({url,links:(r.result&&r.result.value||'').split('\n').filter(Boolean)}));
}catch(e){console.log(JSON.stringify({url,error:e.message}));}
ws.close(); process.exit(0);
