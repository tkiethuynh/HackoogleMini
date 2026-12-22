#!/bin/bash
# runprobe.sh <name> <exploit.js>  — pre-flight, localStorage bracketing, run, post-check
NAME="$1"; JS="$2"
H=192.168.9.96
pre=$(curl -s -m 4 -o /dev/null -w "%{http_code}" http://$H:9222/json)
if [ "$pre" != "200" ]; then
  timeout 25 python3 /tmp/cast_relaunch.py >/dev/null 2>&1
  for i in 1 2 3 4 5 6; do sleep 2; pre=$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://$H:9222/json); [ "$pre" = "200" ] && break; done
fi
if [ "$pre" != "200" ]; then echo "[$NAME] ABORT pre-flight cdp=$pre"; exit 2; fi
# JS-side bracket: record that the probe is starting
node /tmp/ls_test.mjs "(function(){var n='$NAME';localStorage.setItem('probe_start_'+n, Date.now().toString());localStorage.setItem('probe_last','$NAME@'+Date.now());return 'ok'})()" >/dev/null 2>&1
out=$(timeout 45 node /tmp/cdp_eval.mjs "$(cat $JS)" 2>/dev/null | tail -1)
post=$(curl -s -m 4 -o /dev/null -w "%{http_code}" http://$H:9222/json)
echo "[$NAME] pre=200 post=$post out=${out:-<none>}"
