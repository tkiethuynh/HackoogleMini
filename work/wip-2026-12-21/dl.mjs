const host='192.168.9.96', port='9222';
const src=process.argv[2], name=process.argv[3], dir=process.argv[4]||'/data/chrome';
const targets=await (await fetch(`http://${host}:${port}/json`)).json();
const page=targets.find(t=>t.type==='page')||targets[0];
const ws=new WebSocket(page.webSocketDebuggerUrl); let id=0; const pending=new Map();
function send(m,p={},to=25000){return new Promise((res,rej)=>{const mid=++id;pending.set(mid,{res,rej});ws.send(JSON.stringify({id:mid,method:m,params:p}));setTimeout(()=>{if(pending.has(mid)){pending.delete(mid);rej(new Error('timeout '+m));}},to);});}
ws.addEventListener('message',ev=>{const s=typeof ev.data==='string'?ev.data:ev.data.toString();const m=JSON.parse(s);if(m.id&&pending.has(m.id)){const p=pending.get(m.id);pending.delete(m.id);m.error?p.rej(new Error(JSON.stringify(m.error))):p.res(m.result);}});
await new Promise((res,rej)=>{ws.addEventListener('open',res);ws.addEventListener('error',rej);setTimeout(()=>rej(new Error('open timeout')),8000);});
try{
  await send('Browser.setDownloadBehavior',{behavior:'allow',downloadPath:dir});
  const r=await send('Runtime.evaluate',{expression:`(async()=>{const b=await (await fetch(${JSON.stringify(src)})).blob();const a=document.createElement('a');a.href=URL.createObjectURL(b);a.download=${JSON.stringify(name)};document.body.appendChild(a);a.click();return b.size})()`,awaitPromise:true,returnByValue:true});
  console.log(JSON.stringify({size:r.result&&r.result.value}));
  await new Promise(r=>setTimeout(r,3000));
}catch(e){console.log(JSON.stringify({error:e.message}));}
ws.close(); process.exit(0);
