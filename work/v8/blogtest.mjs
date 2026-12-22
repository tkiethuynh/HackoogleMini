const host='192.168.9.96', port='9222';
const targets=await (await fetch(`http://${host}:${port}/json`)).json();
const page=targets.find(t=>t.type==='page')||targets[0];
const ws=new WebSocket(page.webSocketDebuggerUrl); let id=0; const pending=new Map();
function send(m,p={}){return new Promise((res,rej)=>{const mid=++id;pending.set(mid,{res,rej});ws.send(JSON.stringify({id:mid,method:m,params:p}));setTimeout(()=>{if(pending.has(mid)){pending.delete(mid);rej(new Error('timeout'));}},30000);});}
ws.addEventListener('message',ev=>{const m=JSON.parse(typeof ev.data==='string'?ev.data:ev.data.toString());if(m.id&&pending.has(m.id)){const p=pending.get(m.id);pending.delete(m.id);m.error?p.rej(new Error(JSON.stringify(m.error))):p.res(m.result);}});
await new Promise((res,rej)=>{ws.addEventListener('open',res);ws.addEventListener('error',rej);setTimeout(()=>rej(new Error('open timeout')),8000);});
const ft=await send('Page.getFrameTree');
const frameId=ft.frameTree.frame.id;
function mk(N){
return `
var x = {a:1}; var o = {a:2}; var z = {a:3};
function foo(y) { x = y; }
for (let i=0;i<${N};i++) { if (i==${N-2}) z.b=1; foo(x); }
x.b = 1;
function bar() { return x.b; }
for (let i=0;i<20000;i++) bar();
var before = bar();
foo(o);
var after = bar();
JSON.stringify({before:String(before), after:String(after), o_b:String(o.b), x_is_o:(x===o), xa:String(x.a)});
`;}
for (const N of [19321, 15000, 20000, 25000]){
  const w=await send('Page.createIsolatedWorld',{frameId, worldName:'b'+N+Date.now()});
  const r=await send('Runtime.evaluate',{expression:mk(N),returnByValue:true,contextId:w.executionContextId});
  console.log(N, r.result&&r.result.value);
}
ws.close();process.exit(0);
