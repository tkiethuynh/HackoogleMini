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
function mk(v){ return {a:v}; }
var x = mk(1); var o = mk(2); var z = mk(3);
function foo(y) { x = y; }
foo(o);
z.b = 1;
function d1(){ for (let i=0;i<5000;i++) foo(o); }
function d2(){ for (let i=0;i<5000;i++) foo(o); }
function d3(){ for (let i=0;i<5000;i++) foo(o); }
function d4(){ for (let i=0;i<5000;i++) foo(o); }
function d5(){ for (let i=0;i<5000;i++) foo(o); }
function d6(){ for (let i=0;i<5000;i++) foo(o); }
function d7(){ for (let i=0;i<5000;i++) foo(o); }
function d8(){ for (let i=0;i<5000;i++) foo(o); }
function d9(){ for (let i=0;i<5000;i++) foo(o); }
function d10(){ for (let i=0;i<5000;i++) foo(o); }
function d11(){ for (let i=0;i<5000;i++) foo(o); }
function d12(){ for (let i=0;i<5000;i++) foo(o); }
d1();d2();d3();d4();d5();d6();d7();d8();d9();d10();d11();d12();
x.b=1; x.c=2; x.d=3; x.e=4; x.f=5; x.g=6; x.h=7; x.i=8; x.j=9;
function bar() { return x.j; }
function e1(){ var s=0; for (let i=0;i<5000;i++) s+=bar(); return s; }
function e2(){ var s=0; for (let i=0;i<5000;i++) s+=bar(); return s; }
function e3(){ var s=0; for (let i=0;i<5000;i++) s+=bar(); return s; }
function e4(){ var s=0; for (let i=0;i<5000;i++) s+=bar(); return s; }
function e5(){ var s=0; for (let i=0;i<5000;i++) s+=bar(); return s; }
function e6(){ var s=0; for (let i=0;i<5000;i++) s+=bar(); return s; }
function e7(){ var s=0; for (let i=0;i<5000;i++) s+=bar(); return s; }
function e8(){ var s=0; for (let i=0;i<5000;i++) s+=bar(); return s; }
function e9(){ var s=0; for (let i=0;i<5000;i++) s+=bar(); return s; }
function e10(){ var s=0; for (let i=0;i<5000;i++) s+=bar(); return s; }
function e11(){ var s=0; for (let i=0;i<5000;i++) s+=bar(); return s; }
function e12(){ var s=0; for (let i=0;i<5000;i++) s+=bar(); return s; }
e1();e2();e3();e4();e5();e6();e7();e8();e9();e10();e11();e12();
var before = bar();
var o2 = mk(9);
foo(o2);
var after = bar();
JSON.stringify({before:String(before), after:String(after), o2j:String(o2.j), x_is_o2:(x===o2), xa:String(x.a)});
`;
const w=await send('Page.createIsolatedWorld',{frameId, worldName:'t15'+Date.now()});
const r=await send('Runtime.evaluate',{expression:expr,returnByValue:true,contextId:w.executionContextId});
console.log(r.result&&r.result.value);
ws.close();process.exit(0);
