#!/bin/bash
URL="$1"; OUT="${2:-/tmp/read_one.out}"
for i in 1 2 3; do
  python3 /home/ubuntu/ws/HackoogleMini/work/ensure_receiver.py >/dev/null 2>&1
  node /home/ubuntu/ws/HackoogleMini/work/cdp_read_one.mjs "$URL" > "$OUT" 2>/dev/null
  if grep -q '"href"' "$OUT"; then exit 0; fi
  sleep 1
done
exit 1
