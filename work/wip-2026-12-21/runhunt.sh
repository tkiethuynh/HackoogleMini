#!/bin/bash
# Resilient hunt wrapper. Recovery ladder:
#   1) plain STOP+LAUNCH (usually enough: byte[+24] survives, only observers_ was lost)
#   2) only if that fails twice: temporarily enable the mido MITM connectivity edge, recover,
#      then immediately revert it (it breaks Peter's Assistant/voice).
DEADLINE=$(cat /tmp/hunt_deadline 2>/dev/null || echo 0)
LOG=/tmp/hunter.log
mitm_on(){ ssh -o BatchMode=yes -o ConnectTimeout=8 root@192.168.9.72 \
  'nft -f /home/tkiethuynh/mitm/snap/mini_mitm.203852.nft 2>/dev/null; cd /home/tkiethuynh/mitm && setsid nohup python3 arp_spoof.py >/dev/null 2>&1 & sleep 1; L=/home/tkiethuynh/mitm/mitm.log; n0=$(grep -c FAIL_CONN $L); touch /home/tkiethuynh/mitm/fail_conn; for i in $(seq 1 20); do sleep 1; n=$(grep -c FAIL_CONN $L); [ $((n-n0)) -ge 4 ] && break; done; rm -f /home/tkiethuynh/mitm/fail_conn' >/dev/null 2>&1; }
mitm_off(){ ssh -o BatchMode=yes -o ConnectTimeout=8 root@192.168.9.72 \
  'nft delete table ip mini_mitm 2>/dev/null; pkill -f arp_spoof.py 2>/dev/null' >/dev/null 2>&1; }
while [ "$(date +%s)" -lt "$DEADLINE" ]; do
  node /tmp/hunter.mjs 200000 >> "$LOG" 2>&1
  echo "$(date +%H:%M:%S) hunter exited rc=$?" >> "$LOG"
  [ -f /tmp/HIT.json ] && break
  ok=0
  for try in 1 2 3; do
    if curl -s -m 3 -o /dev/null http://192.168.9.96:9222/json; then ok=1; break; fi
    timeout 30 python3 /tmp/cast_relaunch.py >/dev/null 2>&1
    sleep 2
  done
  if [ "$ok" -eq 0 ]; then
    echo "$(date +%H:%M:%S) [wrapper] plain relaunch failed, using MITM edge" >> "$LOG"
    mitm_on
    timeout 30 python3 /tmp/cast_relaunch.py >/dev/null 2>&1
    sleep 2
    mitm_off
    echo "$(date +%H:%M:%S) [wrapper] MITM reverted" >> "$LOG"
  fi
  sleep 3
done
echo "$(date +%H:%M:%S) wrapper done (deadline reached)" >> "$LOG"
