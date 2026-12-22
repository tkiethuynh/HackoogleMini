const host='192.168.9.96', port='9222';
const want=process.argv[2];
const t=(await (await fetch(`http://${host}:${port}/json`)).json()).find(x=>x.type==='page');
const ws=new WebSocket(t.webSocketDebuggerUrl); let id=0; const p=new Map();
function send(m,pr={},to=20000){return new Promise((r,j)=>{const i=++id;p.set(i,{r,j});ws.send(JSON.stringify({id:i,method:m,params:pr}));setTimeout(()=>{if(p.has(i)){p.delete(i);j(new Error('to '+m))}},to)})}
ws.addEventListener('message',e=>{const m=JSON.parse(typeof e.data==='string'?e.data:e.data.toString());if(m.id&&p.has(m.id)){const q=p.get(m.id);p.delete(m.id);m.error?q.j(new Error(JSON.stringify(m.error))):q.r(m.result)}});
await new Promise((r,j)=>{ws.addEventListener('open',r);ws.addEventListener('error',j);setTimeout(()=>j(new Error('open to')),8000)});
try{
  await send('Page.navigate',{url:want});
  await new Promise(r=>setTimeout(r,1600));
  const r=await send('Runtime.evaluate',{expression:'document.documentElement.outerHTML',returnByValue:true});
  const html=String(r.result&&r.result.value||'');
  const names=[...html.matchAll(/addRow\("([^"]+)"/g)].map(m=>m[1]);
  console.log(JSON.stringify({want,at:(await send('Runtime.evaluate',{expression:'location.href',returnByValue:true})).result.value,len:html.length,count:names.length,names}));
}catch(e){console.log(JSON.stringify({want,error:e.message}))}
ws.close(); process.exit(0);
