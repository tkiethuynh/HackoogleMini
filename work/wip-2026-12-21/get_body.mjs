const host='192.168.9.96', port='9222';
const url=process.argv[2];
const targets=await (await fetch(`http://${host}:${port}/json`)).json();
const page=targets.find(t=>t.type==='page')||targets[0];
const ws=new WebSocket(page.webSocketDebuggerUrl); let id=0; const pending=new Map(); let reqId=null;
function send(m,p={},to=15000){return new Promise((res,rej)=>{const mid=++id;pending.set(mid,{res,rej});ws.send(JSON.stringify({id:mid,method:m,params:p}));setTimeout(()=>{if(pending.has(mid)){pending.delete(mid);rej(new Error('timeout '+m));}},to);});}
ws.addEventListener('message',ev=>{const m=JSON.parse(typeof ev.data==='string'?ev.data:ev.data.toString());if(m.id&&pending.has(m.id)){const p=pending.get(m.id);pending.delete(m.id);m.error?p.rej(new Error(JSON.stringify(m.error))):p.res(m.result);} else if(m.method==='Network.responseReceived' && m.params.response.url===url){reqId=m.params.requestId;}});
await new Promise((res,rej)=>{ws.addEventListener('open',res);ws.addEventListener('error',rej);setTimeout(()=>rej(new Error('open timeout')),8000);});
try{
  await send('Network.enable');
  await send('Page.enable');
  await send('Page.navigate',{url});
  await new Promise(r=>setTimeout(r,2000));
  if(!reqId){console.log('no reqId'); process.exit(0);}
  const r=await send('Network.getResponseBody',{requestId:reqId});
  console.log(JSON.stringify({base64:r.base64Encoded, len:r.body.length, body:r.body.slice(0,200)}));
  if(r.base64Encoded) await import('node:fs').writeFileSync('/tmp/body.b64', r.body);
}catch(e){console.log('ERR',e.message);}
ws.close(); process.exit(0);
