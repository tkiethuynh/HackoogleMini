const host='192.168.9.96', port='9222';
const url=process.argv[2];
const targets=await (await fetch(`http://${host}:${port}/json`)).json();
const page=targets.find(t=>t.type==='page')||targets[0];
const ws=new WebSocket(page.webSocketDebuggerUrl); let id=0; const pending=new Map();
function send(m,p={},to=8000){return new Promise((res,rej)=>{const mid=++id;pending.set(mid,{res,rej});ws.send(JSON.stringify({id:mid,method:m,params:p}));setTimeout(()=>{if(pending.has(mid)){pending.delete(mid);rej(new Error('timeout '+m));}},to);});}
ws.addEventListener('message',ev=>{const m=JSON.parse(typeof ev.data==='string'?ev.data:ev.data.toString());if(m.id&&pending.has(m.id)){const p=pending.get(m.id);pending.delete(m.id);m.error?p.rej(new Error(JSON.stringify(m.error))):p.res(m.result);}});
await new Promise((res,rej)=>{ws.addEventListener('open',res);ws.addEventListener('error',rej);setTimeout(()=>rej(new Error('open timeout')),8000);});
try{
  await send('Runtime.evaluate',{expression:`(()=>{let f=document.getElementById('rf'); if(f) f.remove(); f=document.createElement('iframe'); f.id='rf'; f.style.display='none'; f.src=${JSON.stringify(url)}; document.body.appendChild(f); return 'added';})()`,returnByValue:true});
  await new Promise(r=>setTimeout(r,1500));
  const tree=await send('Page.getFrameTree');
  function find(frame, pred){ if(pred(frame)) return frame; for(const c of (frame.childFrames||[])){ const r=find(c,pred); if(r) return r;} return null; }
  const f=find(tree.frameTree, fr=>fr.url===url) || find(tree.frameTree, fr=>fr.url.startsWith('file://'));
  console.log('frame', JSON.stringify(f&&{id:f.id,url:f.url}));
  if(f){
    try{ const rc=await send('Page.getResourceContent',{frameId:f.id,url:f.url}); console.log('content', JSON.stringify(rc).slice(0,2000)); }catch(e){ console.log('rc err',e.message); }
    try{ const r=await send('Runtime.evaluate',{expression:`(()=>{let f=document.getElementById('rf'); try{return f.contentDocument.body.innerText.slice(0,2000)}catch(e){return 'ERR '+e}})()`,returnByValue:true}); console.log('eval', JSON.stringify(r.result&&r.result.value)); }catch(e){ console.log('eval err',e.message); }
  }
}catch(e){console.log(JSON.stringify({error:e.message}));}
ws.close(); process.exit(0);
