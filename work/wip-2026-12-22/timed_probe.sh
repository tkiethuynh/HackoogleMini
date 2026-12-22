#!/bin/bash
# timed_probe.sh <name> <exploit.js> — measures time from eval start to cdp death
NAME="$1"; JS="$2"; H=192.168.9.96
pre=$(curl -s -m 4 -o /dev/null -w "%{http_code}" http://$H:9222/json)
if [ "$pre" != "200" ]; then
  timeout 25 python3 /tmp/cast_relaunch.py >/dev/null 2>&1
  for i in 1 2 3 4 5 6; do sleep 2; pre=$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://$H:9222/json); [ "$pre" = "200" ] && break; done
fi
[ "$pre" != "200" ] && { echo "[$NAME] ABORT pre=$pre"; exit 2; }
t0=$(date +%s.%N)
( timeout 60 node /tmp/cdp_eval.mjs "$(cat $JS)" >/tmp/tp.$$.out 2>&1 ) &
NP=$!
# poll cdp every 0.2s; report first moment it goes non-200
first_bad=""
for i in $(seq 1 300); do
  c=$(curl -s -m 1 -o /dev/null -w "%{http_code}" http://$H:9222/json 2>/dev/null)
  if [ "$c" != "200" ]; then first_bad=$c; break; fi
  sleep 0.2
done
t1=$(date +%s.%N)
wait $NP 2>/dev/null
el=$(python3 -c "print('%.2f'%($t1-$t0))")
echo "[$NAME] died_after=${el}s first_bad=${first_bad:-never} out=$(tail -1 /tmp/tp.$$.out 2>/dev/null | head -c 160)"
