const host='192.168.9.96', port='9222';
const url=process.argv[2];
const back=process.argv[3]||null;
async function getTargets(){return await (await fetch(`http://${host}:${port}/json`)).json();}
async function connect(){
  const targets=await getTargets(); const page=targets.find(t=>t.type==='page')||targets[0];
  const ws=new WebSocket(page.webSocketDebuggerUrl); let id=0; const pending=new Map();
  ws.addEventListener('message',ev=>{const m=JSON.parse(typeof ev.data==='string'?ev.data:ev.data.toString());if(m.id&&pending.has(m.id)){const p=pending.get(m.id);pending.delete(m.id);m.error?p.rej(new Error(JSON.stringify(m.error))):p.res(m.result);}});
  await new Promise((res,rej)=>{ws.addEventListener('open',res);ws.addEventListener('error',rej);setTimeout(()=>rej(new Error('open timeout')),8000);});
  function send(m,p={},to=8000){return new Promise((res,rej)=>{const mid=++id;pending.set(mid,{res,rej});ws.send(JSON.stringify({id:mid,method:m,params:p}));setTimeout(()=>{if(pending.has(mid)){pending.delete(mid);rej(new Error('timeout '+m));}},to);});}
  return {ws,send,page};
}
let c=await connect();
try{
  await c.send('Page.navigate',{url});
  await new Promise(r=>setTimeout(r,2000));
  try{c.ws.close();}catch(e){}
  c=await connect();
  const r=await c.send('Runtime.evaluate',{expression:'JSON.stringify({href:location.href,ready:document.readyState,text:document.body?document.body.innerText.slice(0,200000):null})',returnByValue:true});
  console.log(r.result&&r.result.value);
  if(back){ await c.send('Page.navigate',{url:back}); await new Promise(r=>setTimeout(r,1000)); }
}catch(e){console.log(JSON.stringify({error:e.message}));}
try{c.ws.close();}catch(e){}
process.exit(0);
