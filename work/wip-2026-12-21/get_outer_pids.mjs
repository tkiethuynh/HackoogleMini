const host='192.168.9.96', port='9222';
const targets=await (await fetch(`http://${host}:${port}/json`)).json();
const page=targets.find(t=>t.type==='page')||targets[0];
const ws=new WebSocket(page.webSocketDebuggerUrl); let id=0; const pending=new Map();
function send(m,p={}){return new Promise((res,rej)=>{const mid=++id;pending.set(mid,{res,rej});ws.send(JSON.stringify({id:mid,method:m,params:p}));setTimeout(()=>{if(pending.has(mid)){pending.delete(mid);rej(new Error('timeout'));}},8000);});}
ws.addEventListener('message',ev=>{const m=JSON.parse(typeof ev.data==='string'?ev.data:ev.data.toString());if(m.id&&pending.has(m.id)){const p=pending.get(m.id);pending.delete(m.id);m.error?p.rej(new Error(JSON.stringify(m.error))):p.res(m.result);}});
await new Promise((res,rej)=>{ws.addEventListener('open',res);ws.addEventListener('error',rej);setTimeout(()=>rej(new Error('open timeout')),8000);});
try{
  await send('Page.navigate',{url:'file:///proc/'});
  await new Promise(r=>setTimeout(r,2000));
  const expr=`new Promise(res=>{let n=0;function f(){let s=document.documentElement?document.documentElement.outerHTML:'';if(s.includes('addRow')||n++>20)res(s);else setTimeout(f,200);}f();})`;
  const r=await send('Runtime.evaluate',{expression:expr,returnByValue:true,awaitPromise:true});
  const html=r.result&&r.result.value||'';
  const pids=[...html.matchAll(/addRow\("(\d+)"/g)].map(m=>parseInt(m[1]));
  console.log(JSON.stringify(pids));
}catch(e){console.log(JSON.stringify({error:e.message}));}
ws.close(); process.exit(0);
