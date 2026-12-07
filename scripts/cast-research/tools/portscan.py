#!/usr/bin/env python3
"""Fast TCP connect scanner (asyncio) — no nmap on this box."""
import asyncio, sys, json, argparse
p=argparse.ArgumentParser(); p.add_argument("host"); p.add_argument("--ports",default="1-65535")
p.add_argument("--concurrency",type=int,default=800); p.add_argument("--timeout",type=float,default=1.2)
a=p.parse_args()
ranges=[]
for part in a.ports.split(','):
    if '-' in part: s,e=part.split('-'); ranges += range(int(s),int(e)+1)
    else: ranges.append(int(part))
ports=sorted(set(ranges)); found={}
sem=asyncio.Semaphore(a.concurrency)
async def probe(pt):
    async with sem:
        try:
            _,w=await asyncio.wait_for(asyncio.open_connection(a.host,pt),a.timeout)
            found[pt]=True; w.close(); print(f"OPEN {pt}",flush=True)
        except Exception: pass
async def main():
    await asyncio.gather(*[probe(x) for x in ports])
asyncio.run(main())
print(json.dumps(sorted(found)),flush=True)
