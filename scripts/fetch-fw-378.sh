#!/usr/bin/env bash
# Reproducibly query Google's Omaha v2 update endpoint for Google Home Mini 1st gen
# (product_name=mushroom, board=joplin-b4, H0A) and download + verify the signed OTA zip.
#
# Usage:
#   bash scripts/fetch-fw-378.sh                 # fetch & verify into target/ (fw-3.78.540761.zip or fw-<board>-<ver>.zip)
#   bash scripts/fetch-fw-378.sh --check         # query Omaha only (no download)
#   bash scripts/fetch-fw-378.sh --out FILE      # write OTA zip to FILE
#   bash scripts/fetch-fw-378.sh --beta          # query using beta app-id
#
# Omaha parameters verified from /bin/cast_receiver.sh inside the official 540761 rootfs:
#   --omaha-prod-app-id="{6117439b-1508-4065-9e69-2a006d8f7730}"
#   --omaha-beta-app-id="{2d48982d-9e85-4967-ae79-d90741e5a523}"
#   board="joplin-b4", track="stable-channel"

set -euo pipefail

OMAHA_URL="https://tools.google.com/service/update2"
APP_ID="{6117439b-1508-4065-9e69-2a006d8f7730}"
BOARD="joplin-b4"
TRACK="stable-channel"
CURRENT_VERSION="0"
CHECK_ONLY=0
OUT_FILE=""

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TARGET_DIR="${REPO_ROOT}/target"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --check)
      CHECK_ONLY=1
      shift
      ;;
    --out)
      OUT_FILE="${2:?--out requires a file path}"
      shift 2
      ;;
    --beta)
      APP_ID="{2d48982d-9e85-4967-ae79-d90741e5a523}"
      shift
      ;;
    --track)
      TRACK="${2:?--track requires a channel name}"
      shift 2
      ;;
    --board)
      BOARD="${2:?--board requires a board name}"
      shift 2
      ;;
    -h|--help)
      sed -n '2,15p' "$0"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

REQ_XML="<?xml version=\"1.0\" encoding=\"UTF-8\"?>
<o:gupdate xmlns:o=\"http://www.google.com/update2/request\" version=\"GoogleTvEureka-0.1.0.0\" updaterversion=\"GoogleTvEureka-0.1.0.0\" protocol=\"2.0\" ismachine=\"1\">
  <o:os version=\"3.8.13\" platform=\"Linux\" sp=\"\"></o:os>
  <o:app appid=\"${APP_ID}\" version=\"${CURRENT_VERSION}\" lang=\"en-US\" track=\"${TRACK}\" board=\"${BOARD}\" hardware_class=\"\">
    <o:updatecheck targetversionprefix=\"\"></o:updatecheck>
  </o:app>
</o:gupdate>"

echo "[*] Querying Omaha: ${OMAHA_URL} (appid=${APP_ID}, board=${BOARD}, track=${TRACK})"
RESP_XML="$(curl -sS --fail -X POST "${OMAHA_URL}" -H 'Content-Type: text/xml' -d "${REQ_XML}")"

eval "$(python3 - "${RESP_XML}" << 'PYEOF'
import shlex, sys, xml.etree.ElementTree as ET

root = ET.fromstring(sys.argv[1])
uc = next((el for el in root.iter() if el.tag.endswith("updatecheck")), None)
if uc is None:
    print("STATUS=missing")
    sys.exit(0)

status = uc.attrib.get("status", "")
print(f"STATUS={shlex.quote(status)}")
for key in ("DisplayVersion", "codebase", "hash_sha256", "size"):
    print(f"{key.upper()}={shlex.quote(uc.attrib.get(key, ''))}")
PYEOF
)"

if [[ "${STATUS}" != "ok" || -z "${CODEBASE}" ]]; then
  echo "[!] Omaha returned status=${STATUS:-unknown} (no update URL)" >&2
  echo "${RESP_XML}" >&2
  exit 1
fi

echo "[+] DisplayVersion : ${DISPLAYVERSION}"
echo "[+] Codebase URL   : ${CODEBASE}"
echo "[+] Expected Size  : ${SIZE} bytes"
echo "[+] Expected SHA256: ${HASH_SHA256}"

if [[ "${CHECK_ONLY}" -eq 1 ]]; then
  exit 0
fi

mkdir -p "${TARGET_DIR}"
if [[ -z "${OUT_FILE}" ]]; then
  if [[ "${BOARD}" == "joplin-b4" && "${DISPLAYVERSION}" == "540761" ]]; then
    OUT_FILE="${TARGET_DIR}/fw-3.78.540761.zip"
  else
    OUT_FILE="${TARGET_DIR}/fw-${BOARD}-${DISPLAYVERSION}.zip"
  fi
fi

echo "[*] Downloading to ${OUT_FILE}..."
curl -L --fail -o "${OUT_FILE}" "${CODEBASE}"

ACTUAL_SIZE="$(stat -c '%s' "${OUT_FILE}")"
ACTUAL_SHA256="$(sha256sum "${OUT_FILE}" | awk '{print $1}')"

echo "[*] Verifying size and SHA256..."
if [[ -n "${SIZE}" && "${ACTUAL_SIZE}" != "${SIZE}" ]]; then
  echo "[!] Size mismatch: got ${ACTUAL_SIZE}, expected ${SIZE}" >&2
  exit 1
fi
if [[ -n "${HASH_SHA256}" && "${ACTUAL_SHA256}" != "${HASH_SHA256}" ]]; then
  echo "[!] SHA256 mismatch: got ${ACTUAL_SHA256}, expected ${HASH_SHA256}" >&2
  exit 1
fi

echo "[+] Verified OK: ${OUT_FILE} (${ACTUAL_SIZE} bytes, sha256=${ACTUAL_SHA256})"
