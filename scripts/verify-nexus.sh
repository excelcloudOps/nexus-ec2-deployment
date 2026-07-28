#!/usr/bin/env bash
set -Eeuo pipefail

NEXUS_PORT="${NEXUS_PORT:-8081}"
DATA_DIR="${DATA_DIR:-/opt/sonatype-work/nexus3}"

echo "=== Nexus service status ==="
sudo systemctl --no-pager --full status nexus | sed -n '1,15p' || true

echo
echo "=== Listening port ==="
sudo ss -lntp | grep ":${NEXUS_PORT}" || true

echo
echo "=== Local HTTP test ==="
curl --fail --silent --show-error \
  "http://127.0.0.1:${NEXUS_PORT}/" \
  >/dev/null
echo "Nexus is responding on port ${NEXUS_PORT}."

echo
echo "=== Initial admin password ==="
if [[ -f "${DATA_DIR}/admin.password" ]]; then
  echo "Available at: ${DATA_DIR}/admin.password"
else
  echo "The initial password file is no longer present or setup is complete."
fi
