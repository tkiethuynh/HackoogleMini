#!/bin/bash
# batch2.sh <n> <jsfile> <label> — force-restart + liveness-gate before EVERY run.
N=$1; JS=$2; LAB=$3; surv=0; die=0; skip=0; times=""
for i in $(seq 1 $N); do
  ok=0
  for try in 1 2 3; do
    timeout 60 python3 /home/ubuntu/ws/HackoogleMini/work/force_restart.py >/dev/null 2>&1
    v=$(timeout 12 node /tmp/cdp_eval.mjs '1+1' 2>/dev/null)
    if [ "$v" = "2" ]; then ok=1; break; fi
    sleep 2
  done
  if [ "$ok" != "1" ]; then echo "  run$i SKIP (eval dead)"; skip=$((skip+1)); continue; fi
  r=$(OBS=25 timeout 90 python3 /tmp/probe_named2.py "$LAB-$i" "$JS" 2>&1 | tail -1)
  if echo "$r" | grep -q "first_bad=never"; then surv=$((surv+1)); times="$times S"
  elif echo "$r" | grep -q "first_bad="; then
    die=$((die+1)); t=$(echo "$r" | sed -n 's/.*first_bad=\([0-9.]*\).*/\1/p'); times="$times ${t}"
  else skip=$((skip+1)); times="$times ?"; fi
  echo "  $r"
  sleep 1
done
echo "[$LAB] survived=$surv died=$die skip=$skip  obs=25s  times:$times"
