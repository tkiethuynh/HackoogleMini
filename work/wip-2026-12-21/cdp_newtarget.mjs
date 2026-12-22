const host='192.168.9.96', port='9222';
const url=process.argv[2];
async function main(){
  const r=await fetch(`http://${host}:${port}/json/new?${encodeURIComponent(url)}`,{method:'PUT'});
  console.log('new', r.status, await r.text());
}
main().catch(e=>console.log('ERR',e.message));
