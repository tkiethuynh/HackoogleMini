const host='192.168.9.96', port='9222';
const targets=await (await fetch(`http://${host}:${port}/json`)).json();
const page=targets.find(t=>t.type==='page')||targets[0];
const ws=new WebSocket(page.webSocketDebuggerUrl); let id=0; const pending=new Map();
function send(m,p={}){return new Promise((res,rej)=>{const mid=++id;pending.set(mid,{res,rej});ws.send(JSON.stringify({id:mid,method:m,params:p}));setTimeout(()=>{if(pending.has(mid)){pending.delete(mid);rej(new Error('timeout'));}},15000);});}
ws.addEventListener('message',ev=>{const m=JSON.parse(typeof ev.data==='string'?ev.data:ev.data.toString());if(m.id&&pending.has(m.id)){const p=pending.get(m.id);pending.delete(m.id);m.error?p.rej(new Error(JSON.stringify(m.error))):p.res(m.result);}});
await new Promise((res,rej)=>{ws.addEventListener('open',res);ws.addEventListener('error',rej);setTimeout(()=>rej(new Error('open timeout')),8000);});
try{
  await send('Network.enable');
  await send('Page.enable');
  const r=await send('Page.navigate',{url:process.argv[2]});
  await new Promise(r=>setTimeout(r,4000));
  const b=await send('Network.getResponseBody',{requestId:r.loaderId||''});
  console.log(JSON.stringify(b).slice(0,200));
  if(process.argv[3]) (await import('fs')).writeFileSync(process.argv[3], Buffer.from(b.body,b.base64Encoded?'base64':'utf8'));
}catch(e){console.log('ERR',e.message);}
ws.close();process.exit(0);
