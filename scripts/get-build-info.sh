#!/usr/bin/env bash
# Query every documented eureka_info param combination to extract cast_build_date
# and Chromium version from the device's setup API.
#
# Usage (while on the setup hotspot, with --host on LAN, or via SSH tunnel):
#   bash scripts/get-build-info.sh
#   bash scripts/get-build-info.sh --host 10.42.0.100
#   bash scripts/get-build-info.sh --host 127.0.0.1 --port 18443 --http-port 18008

set -euo pipefail
HOST="192.168.255.249"
PORT="8443"
HTTP_PORT="8008"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --host) shift; HOST="${1:?--host requires an address}" ;;
    --port) shift; PORT="${1:?--port requires a port}" ;;
    --http-port) shift; HTTP_PORT="${1:?--http-port requires a port}" ;;
    *) HOST="$1" ;;
  esac
  shift
done
BASE="https://${HOST}:${PORT}"
CURL="curl -sk --max-time 10"

echo "=== Full build_info param ==="
$CURL "${BASE}/setup/eureka_info?params=build_info" | python3 -m json.tool

echo ""
echo "=== All documented params at once ==="
PARAMS="build_info,device_info,network_info,sign,opt_in,settings,version,uptime"
$CURL "${BASE}/setup/eureka_info?options=detail&params=${PARAMS}" | python3 -m json.tool

echo ""
echo "=== Port ${HTTP_PORT} (HTTP, unencrypted, post-provisioning) ==="
curl -s --max-time 5 "http://${HOST}:${HTTP_PORT}/setup/eureka_info" | python3 -m json.tool 2>/dev/null || echo "(not available on this port)"

echo ""
echo "=== /setup/version (404 expected, but try) ==="
$CURL "${BASE}/setup/version" || true
