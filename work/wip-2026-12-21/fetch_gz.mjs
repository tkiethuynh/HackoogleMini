const host='192.168.9.96', port='9222';
const targets=await (await fetch(`http://${host}:${port}/json`)).json();
const page=targets.find(t=>t.type==='page')||targets[0];
const ws=new WebSocket(page.webSocketDebuggerUrl); let id=0; const pending=new Map();
function send(m,p={},to=15000){return new Promise((res,rej)=>{const mid=++id;pending.set(mid,{res,rej});ws.send(JSON.stringify({id:mid,method:m,params:p}));setTimeout(()=>{if(pending.has(mid)){pending.delete(mid);rej(new Error('timeout '+m));}},to);});}
ws.addEventListener('message',ev=>{const m=JSON.parse(typeof ev.data==='string'?ev.data:ev.data.toString());if(m.id&&pending.has(m.id)){const p=pending.get(m.id);pending.delete(m.id);m.error?p.rej(new Error(JSON.stringify(m.error))):p.res(m.result);}});
await new Promise((res,rej)=>{ws.addEventListener('open',res);ws.addEventListener('error',rej);setTimeout(()=>rej(new Error('open timeout')),8000);});
try{
  await send('Page.navigate',{url:'file:///data/chrome/minidumps/'});
  await new Promise(r=>setTimeout(r,1500));
  const expr=`(async()=>{try{let r=await fetch('file:///data/chrome/minidumps/chromium-renderer-minidump-cd2e18c56e3ddcc7.dmp.txt.gz');let b=await r.arrayBuffer();let ds=new DecompressionStream('gzip');let t=await new Response(new Blob([b]).stream().pipeThrough(ds)).text();return t.slice(0,3000);}catch(e){return 'ERR '+e}})()`;
  const r=await send('Runtime.evaluate',{expression:expr,returnByValue:true,awaitPromise:true});
  console.log(r.result&&r.result.value);
}catch(e){console.log('ERR',e.message);}
ws.close(); process.exit(0);
