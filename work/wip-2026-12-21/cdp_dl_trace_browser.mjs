import { readFileSync } from 'node:fs';
const host='192.168.9.96', port='9222';
const file=process.argv[2], name=process.argv[3], path=process.argv[4]||'/data/chrome';
const b64=readFileSync(file).toString('base64');
const ver=await (await fetch(`http://${host}:${port}/json/version`)).json();
const targets=await (await fetch(`http://${host}:${port}/json`)).json();
const page=targets.find(t=>t.type==='page')||targets[0];
function connect(url){
  const ws=new WebSocket(url); let id=0; const pending=new Map(); let events=[];
  function send(m,p={}){return new Promise((res,rej)=>{const mid=++id;pending.set(mid,{res,rej});ws.send(JSON.stringify({id:mid,method:m,params:p}));setTimeout(()=>{if(pending.has(mid)){pending.delete(mid);rej(new Error('timeout '+m));}},5000);});}
  ws.addEventListener('message',ev=>{const m=JSON.parse(typeof ev.data==='string'?ev.data:ev.data.toString());if(m.id&&pending.has(m.id)){const p=pending.get(m.id);pending.delete(m.id);m.error?p.rej(new Error(JSON.stringify(m.error))):p.res(m.result);} else if(m.method==='Tracing.dataCollected'){events.push(...m.params.value);} else if(m.method && m.method.startsWith('Page.download')){console.log('EVENT',m.method,JSON.stringify(m.params));}});
  const open=new Promise((res,rej)=>{ws.addEventListener('open',res);ws.addEventListener('error',rej);setTimeout(()=>rej(new Error('open timeout')),8000);});
  return {ws,send,open,events};
}
const b=connect(ver.webSocketDebuggerUrl);
const p=connect(page.webSocketDebuggerUrl);
await Promise.all([b.open,p.open]);
try{
  await b.send('Tracing.start',{categories:'download_service',transferMode:'ReportEvents'});
  await p.send('Page.enable');
  await p.send('Page.setDownloadBehavior',{behavior:'allow',downloadPath:path});
  const expr=`(()=>{ const a=document.createElement('a'); a.href='data:application/octet-stream;base64,${b64}'; a.download=${JSON.stringify(name)}; document.body.appendChild(a); a.click(); return 'clicked'; })()`;
  const r=await p.send('Runtime.evaluate',{expression:expr,returnByValue:true,userGesture:true});
  console.log('eval', JSON.stringify(r));
  await new Promise(r=>setTimeout(r,2500));
  await b.send('Tracing.end');
  await new Promise(r=>setTimeout(r,1500));
  console.log('TRACE_COUNT',b.events.length);
  for(const e of b.events){
    if(e.name && (e.name.includes('Download')||e.name.includes('download')||e.name.includes('File'))){
      console.log('TRACE',e.name,JSON.stringify(e.args||{}));
    }
  }
}catch(e){console.error('ERR',e.message);}
b.ws.close(); p.ws.close(); process.exit(0);
