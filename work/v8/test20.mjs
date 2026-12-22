const host='192.168.9.96', port='9222';
const targets=await (await fetch(`http://${host}:${port}/json`)).json();
const page=targets.find(t=>t.type==='page')||targets[0];
const ws=new WebSocket(page.webSocketDebuggerUrl); let id=0; const pending=new Map();
function send(m,p={}){return new Promise((res,rej)=>{const mid=++id;pending.set(mid,{res,rej});ws.send(JSON.stringify({id:mid,method:m,params:p}));setTimeout(()=>{if(pending.has(mid)){pending.delete(mid);rej(new Error('timeout'));}},60000);});}
ws.addEventListener('message',ev=>{const m=JSON.parse(typeof ev.data==='string'?ev.data:ev.data.toString());if(m.id&&pending.has(m.id)){const p=pending.get(m.id);pending.delete(m.id);m.error?p.rej(new Error(JSON.stringify(m.error))):p.res(m.result);}});
await new Promise((res,rej)=>{ws.addEventListener('open',res);ws.addEventListener('error',rej);setTimeout(()=>rej(new Error('open timeout')),8000);});
const ft=await send('Page.getFrameTree');
const frameId=ft.frameTree.frame.id;
const expr=`
function mk(v){ return {a:v}; }
var x = mk(1); var o = mk(2); var z = mk(3);
function foo(y) { x = y; }
foo(o);
z.b = 1;
var warm = new Array(60000).fill(0);
warm.forEach(function(){ foo(o); });
x.b = 1; x.c = 2; x.d = 3; x.e = 4; x.f = 5; x.g = 6; x.h = 7; x.i = 8; x.j = 9;
function bar() { return x.j; }
warm.forEach(function(){ bar(); });
var before = bar();
var o2 = mk(9);
var fill = [];
for (var i=0;i<60;i++) fill.push({a: 0x4141+i});
foo(o2);
var after = bar();
JSON.stringify({before:String(before), after:String(after), xj:String(x.j), isO2:(x===o2)});
`;
const w=await send('Page.createIsolatedWorld',{frameId, worldName:'t20'+Date.now()});
const r=await send('Runtime.evaluate',{expression:expr,returnByValue:true,contextId:w.executionContextId});
console.log(r.result&&r.result.value);
ws.close();process.exit(0);
