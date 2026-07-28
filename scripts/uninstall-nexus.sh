#!/usr/bin/env bash
set -Eeuo pipefail

# Removes Nexus application and service files.
# Persistent data is preserved unless DELETE_DATA=true is supplied.
#
# Usage:
#   sudo ./scripts/uninstall-nexus.sh
#   sudo DELETE_DATA=true ./scripts/uninstall-nexus.sh

DELETE_DATA="${DELETE_DATA:-false}"
INSTALL_ROOT="${INSTALL_ROOT:-/opt/sonatype}"
DATA_DIR="${DATA_DIR:-/opt/sonatype-work/nexus3}"

[[ "${EUID}" -eq 0 ]] || {
  echo "Run with sudo or as root." >&2
  exit 1
}

systemctl stop nexus 2>/dev/null || true
systemctl disable nexus 2>/dev/null || true

rm -f /etc/systemd/system/nexus.service
rm -f /etc/security/limits.d/nexus.conf
systemctl daemon-reload

rm -rf "${INSTALL_ROOT}"

if [[ "${DELETE_DATA}" == "true" ]]; then
  rm -rf "${DATA_DIR}"
  userdel nexus 2>/dev/null || true
  groupdel nexus 2>/dev/null || true
  echo "Nexus application and persistent data removed."
else
  echo "Nexus application removed."
  echo "Persistent data preserved at ${DATA_DIR}."
fi
