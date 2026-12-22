const host='192.168.9.96', port='9222';
const targets=await (await fetch(`http://${host}:${port}/json`)).json();
const page=targets.find(t=>t.type==='page')||targets[0];
const ws=new WebSocket(page.webSocketDebuggerUrl); let id=0; const pending=new Map();
function send(m,p={}){return new Promise((res,rej)=>{const mid=++id;pending.set(mid,{res,rej});ws.send(JSON.stringify({id:mid,method:m,params:p}));setTimeout(()=>{if(pending.has(mid)){pending.delete(mid);rej(new Error('timeout'));}},15000);});}
ws.addEventListener('message',ev=>{const m=JSON.parse(typeof ev.data==='string'?ev.data:ev.data.toString());if(m.id&&pending.has(m.id)){const p=pending.get(m.id);pending.delete(m.id);m.error?p.rej(new Error(JSON.stringify(m.error))):p.res(m.result);}});
await new Promise((res,rej)=>{ws.addEventListener('open',res);ws.addEventListener('error',rej);setTimeout(()=>rej(new Error('open timeout')),8000);});
try{
  await send('Page.enable');
  const ft=await send('Page.getFrameTree');
  const r=await send('Page.getResourceContent',{frameId:ft.frameTree.frame.id, url:process.argv[2]});
  console.log(JSON.stringify({len:r.content?r.content.length:0, b64:r.base64Encoded}));
  if(process.argv[3] && r.content){ const fs=await import('fs'); fs.writeFileSync(process.argv[3], Buffer.from(r.content, r.base64Encoded?'base64':'utf8')); }
}catch(e){console.log('ERR',e.message);}
ws.close();process.exit(0);
