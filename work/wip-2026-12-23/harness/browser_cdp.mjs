const host='192.168.9.96', port='9222';
const ver = await (await fetch(`http://${host}:${port}/json/version`)).json();
const wsurl = ver.webSocketDebuggerUrl;
console.log("browser ws:", wsurl);
const ws = new WebSocket(wsurl);
let id=0; const pending=new Map();
function send(m,p={},to=8000){return new Promise((res,rej)=>{const mid=++id;pending.set(mid,{res,rej});ws.send(JSON.stringify({id:mid,method:m,params:p}));setTimeout(()=>{if(pending.has(mid)){pending.delete(mid);rej(new Error('timeout '+m));}},to);});}
ws.addEventListener('message',ev=>{const m=JSON.parse(typeof ev.data==='string'?ev.data:ev.data.toString());if(m.id&&pending.has(m.id)){const q=pending.get(m.id);pending.delete(m.id);m.error?q.rej(new Error(JSON.stringify(m.error))):q.res(m.result);}});
await new Promise((r,j)=>{ws.addEventListener('open',r);ws.addEventListener('error',j);setTimeout(()=>j(new Error('open to')),6000);});
const expr = process.argv[2] || '1+1';
// Try to attach to browser target and run Runtime.evaluate there.
try {
  // Attempt 1: direct Runtime.evaluate on browser session
  const r = await send('Runtime.evaluate', {expression: expr, returnByValue:true, awaitPromise:true}, 6000);
  console.log("DIRECT Runtime.evaluate OK:", JSON.stringify(r.result));
} catch(e) {
  console.log("DIRECT Runtime.evaluate FAILED:", e.message);
}
ws.close(); process.exit(0);
