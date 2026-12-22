const host='192.168.9.96', port='9222';
const targets=await (await fetch(`http://${host}:${port}/json`)).json();
const page=targets.find(t=>t.type==='page')||targets[0];
const ws=new WebSocket(page.webSocketDebuggerUrl); let id=0; const pending=new Map();
function send(m,p={}){return new Promise((res,rej)=>{const mid=++id;pending.set(mid,{res,rej});ws.send(JSON.stringify({id:mid,method:m,params:p}));setTimeout(()=>{if(pending.has(mid)){pending.delete(mid);rej(new Error('timeout'));}},30000);});}
ws.addEventListener('message',ev=>{const m=JSON.parse(typeof ev.data==='string'?ev.data:ev.data.toString());if(m.id&&pending.has(m.id)){const p=pending.get(m.id);pending.delete(m.id);m.error?p.rej(new Error(JSON.stringify(m.error))):p.res(m.result);}});
await new Promise((res,rej)=>{ws.addEventListener('open',res);ws.addEventListener('error',rej);setTimeout(()=>rej(new Error('open timeout')),8000);});
const ft=await send('Page.getFrameTree');
const frameId=ft.frameTree.frame.id;
const expr=`
var x = {a:1}; var o = {a:2}; var z = {a:3};
function foo(y) { x = y; }
foo(o);
z.b = 1;
function d1(){ for (let i=0;i<5000;i++) foo(o); }
function d2(){ for (let i=0;i<5000;i++) foo(o); }
function d3(){ for (let i=0;i<5000;i++) foo(o); }
function d4(){ for (let i=0;i<5000;i++) foo(o); }
d1(); d2(); d3(); d4();
x.b = 1;
function bar() { return x.b; }
function e1(){ var s=0; for (let i=0;i<5000;i++) s+=bar(); return s; }
function e2(){ var s=0; for (let i=0;i<5000;i++) s+=bar(); return s; }
function e3(){ var s=0; for (let i=0;i<5000;i++) s+=bar(); return s; }
function e4(){ var s=0; for (let i=0;i<5000;i++) s+=bar(); return s; }
e1(); e2(); e3(); e4();
var before = bar();
var o2 = {a:9};
foo(o2);
var after = bar();
JSON.stringify({before:String(before), after:String(after), o2b:String(o2.b), x_is_o2:(x===o2), xa:String(x.a)});
`;
const w=await send('Page.createIsolatedWorld',{frameId, worldName:'t8'+Date.now()});
const r=await send('Runtime.evaluate',{expression:expr,returnByValue:true,contextId:w.executionContextId});
console.log(r.result&&r.result.value);
ws.close();process.exit(0);
