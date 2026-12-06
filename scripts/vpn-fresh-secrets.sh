#!/usr/bin/env bash
# Print a Fresh vpn_* YAML block (unencrypted) for pasting into a SOPS secrets file.
# Does not write files. Does not set vpn_dest (pick from the roster).
#
#   task vpn:xray:generate
#   bash scripts/vpn-fresh-secrets.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
XRAY_YML="${ROOT}/ansible/roles/vpn/tasks/xray.yml"

IMAGE=$(
  awk '/^[[:space:]]*image:[[:space:]]*ghcr\.io\/xtls\/xray-core:/ {
    gsub(/^[[:space:]]*image:[[:space:]]*/, "")
    print
    exit
  }' "${XRAY_YML}"
)
if [ -z "${IMAGE}" ]; then
  echo "❌ Could not read ghcr.io/xtls/xray-core image from ${XRAY_YML}" >&2
  exit 1
fi

UUID=$(python3 -c 'import uuid; print(uuid.uuid4())')
SHORT_ID=$(openssl rand -hex 8)

KEYS=$(docker run --rm --entrypoint '' "${IMAGE}" /usr/local/bin/xray x25519)
PRIVATE_KEY=$(printf '%s\n' "${KEYS}" | awk -F': ' '/^PrivateKey:/{print $2; exit}')
PUBLIC_KEY=$(printf '%s\n' "${KEYS}" | awk -F': ' '/^Password \(PublicKey\):/{print $2; exit}')

if [ -z "${PRIVATE_KEY}" ] || [ -z "${PUBLIC_KEY}" ]; then
  echo "❌ Unexpected xray x25519 output from ${IMAGE}:" >&2
  printf '%s\n' "${KEYS}" >&2
  exit 1
fi

cat <<EOF
vpn_uuid: ${UUID}
vpn_reality_private_key: ${PRIVATE_KEY}
vpn_reality_public_key: ${PUBLIC_KEY}
vpn_short_id: ${SHORT_ID}
EOF
