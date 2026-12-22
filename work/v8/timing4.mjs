const host='192.168.9.96', port='9222';
const targets=await (await fetch(`http://${host}:${port}/json`)).json();
const page=targets.find(t=>t.type==='page')||targets[0];
const ws=new WebSocket(page.webSocketDebuggerUrl); let id=0; const pending=new Map();
function send(m,p={}){return new Promise((res,rej)=>{const mid=++id;pending.set(mid,{res,rej});ws.send(JSON.stringify({id:mid,method:m,params:p}));setTimeout(()=>{if(pending.has(mid)){pending.delete(mid);rej(new Error('timeout'));}},30000);});}
ws.addEventListener('message',ev=>{const m=JSON.parse(typeof ev.data==='string'?ev.data:ev.data.toString());if(m.id&&pending.has(m.id)){const p=pending.get(m.id);pending.delete(m.id);m.error?p.rej(new Error(JSON.stringify(m.error))):p.res(m.result);}});
await new Promise((res,rej)=>{ws.addEventListener('open',res);ws.addEventListener('error',rej);setTimeout(()=>rej(new Error('open timeout')),8000);});
const expr=`(()=>{
function foo(y) { x = y; }
var arr0=new Array(10); arr0.fill(1); arr0.a=1;
var arr1=new Array(10); arr1.fill(2); arr1.a=1;
var arr2=new Array(10); arr2.fill(3); arr2.a=1;
var x=arr0;
var out=[];
for(let i=0;i<30000;i++){
  var t0=performance.now();
  foo(arr1);
  var t1=performance.now();
  var d=t1-t0;
  if(d>0.4) out.push(i+':'+d.toFixed(1));
}
return out.join(' ');
})()`;
const ft=await send('Page.getFrameTree');
const w=await send('Page.createIsolatedWorld',{frameId:ft.frameTree.frame.id, worldName:'timing4'+Date.now()});
const r=await send('Runtime.evaluate',{expression:expr,returnByValue:true,contextId:w.executionContextId});
console.log(r.result&&r.result.value);
ws.close();process.exit(0);
