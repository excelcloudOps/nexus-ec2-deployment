#!/usr/bin/env bash
set -Eeuo pipefail

# Native Sonatype Nexus Repository installation for Ubuntu 22.04/24.04 on EC2.
# Usage:
#   chmod +x scripts/install-nexus.sh
#   sudo ./scripts/install-nexus.sh
#
# Optional overrides:
#   sudo NEXUS_VERSION=3.94.1-06 NEXUS_PORT=8081 ./scripts/install-nexus.sh

NEXUS_VERSION="${NEXUS_VERSION:-3.94.1-06}"
NEXUS_PORT="${NEXUS_PORT:-8081}"
NEXUS_USER="${NEXUS_USER:-nexus}"
NEXUS_GROUP="${NEXUS_GROUP:-nexus}"
INSTALL_ROOT="${INSTALL_ROOT:-/opt/sonatype}"
DATA_DIR="${DATA_DIR:-/opt/sonatype-work/nexus3}"
ARCHIVE="nexus-${NEXUS_VERSION}-linux-x86_64.tar.gz"
DOWNLOAD_URL="https://download.sonatype.com/nexus/3/${ARCHIVE}"
CHECKSUM_URL="${DOWNLOAD_URL}.sha256"
INSTALL_DIR="${INSTALL_ROOT}/nexus-${NEXUS_VERSION}"
CURRENT_LINK="${INSTALL_ROOT}/nexus"

log() {
  printf '\n[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*"
}

fail() {
  printf '\nERROR: %s\n' "$*" >&2
  exit 1
}

[[ "${EUID}" -eq 0 ]] || fail "Run this script with sudo or as root."

source /etc/os-release
[[ "${ID}" == "ubuntu" ]] || fail "This script currently supports Ubuntu."

ARCH="$(uname -m)"
[[ "${ARCH}" == "x86_64" ]] || fail "This script targets x86_64 EC2 instances. Detected: ${ARCH}"

log "Installing operating-system prerequisites"
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y \
  curl \
  tar \
  gzip \
  ca-certificates \
  jq

log "Creating dedicated Nexus service account"
if ! getent group "${NEXUS_GROUP}" >/dev/null; then
  groupadd --system "${NEXUS_GROUP}"
fi

if ! id "${NEXUS_USER}" >/dev/null 2>&1; then
  useradd \
    --system \
    --gid "${NEXUS_GROUP}" \
    --home-dir "${DATA_DIR}" \
    --shell /usr/sbin/nologin \
    "${NEXUS_USER}"
fi

log "Preparing installation and data directories"
mkdir -p "${INSTALL_ROOT}" "${DATA_DIR}"
chown -R "${NEXUS_USER}:${NEXUS_GROUP}" "${DATA_DIR}"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

log "Downloading Nexus Repository ${NEXUS_VERSION}"
curl --fail --location --retry 3 --show-error \
  --output "${TMP_DIR}/${ARCHIVE}" \
  "${DOWNLOAD_URL}"

curl --fail --location --retry 3 --show-error \
  --output "${TMP_DIR}/${ARCHIVE}.sha256" \
  "${CHECKSUM_URL}"

log "Verifying the SHA-256 checksum"
(
  cd "${TMP_DIR}"
  EXPECTED="$(awk '{print $1}' "${ARCHIVE}.sha256")"
  ACTUAL="$(sha256sum "${ARCHIVE}" | awk '{print $1}')"
  [[ "${EXPECTED}" == "${ACTUAL}" ]] || fail "Checksum verification failed."
)

if [[ -d "${INSTALL_DIR}" ]]; then
  log "Nexus ${NEXUS_VERSION} is already extracted; preserving existing installation"
else
  log "Extracting Nexus"
  tar -xzf "${TMP_DIR}/${ARCHIVE}" -C "${INSTALL_ROOT}"

  EXTRACTED_DIR="$(find "${INSTALL_ROOT}" -maxdepth 1 -type d -name "nexus-${NEXUS_VERSION}*" | head -n 1)"
  [[ -n "${EXTRACTED_DIR}" ]] || fail "Unable to locate extracted Nexus directory."

  if [[ "${EXTRACTED_DIR}" != "${INSTALL_DIR}" ]]; then
    mv "${EXTRACTED_DIR}" "${INSTALL_DIR}"
  fi
fi

ln -sfn "${INSTALL_DIR}" "${CURRENT_LINK}"

log "Configuring Nexus to run as the nexus user"
cat > "${CURRENT_LINK}/bin/nexus.rc" <<EOF
run_as_user="${NEXUS_USER}"
EOF

VMOPTIONS_FILE="${CURRENT_LINK}/bin/nexus.vmoptions"
if ! grep -q '^-Dkaraf.data=' "${VMOPTIONS_FILE}"; then
  cat >> "${VMOPTIONS_FILE}" <<EOF

-Dkaraf.data=${DATA_DIR}
-Dkaraf.log=${DATA_DIR}/log
-Djava.io.tmpdir=${DATA_DIR}/tmp
EOF
fi

mkdir -p "${DATA_DIR}/etc" "${DATA_DIR}/log" "${DATA_DIR}/tmp"

PROPERTIES_FILE="${DATA_DIR}/etc/nexus.properties"
touch "${PROPERTIES_FILE}"

if grep -q '^application-port=' "${PROPERTIES_FILE}"; then
  sed -i "s/^application-port=.*/application-port=${NEXUS_PORT}/" "${PROPERTIES_FILE}"
else
  echo "application-port=${NEXUS_PORT}" >> "${PROPERTIES_FILE}"
fi

chown -R "${NEXUS_USER}:${NEXUS_GROUP}" \
  "${INSTALL_DIR}" \
  "${DATA_DIR}"

log "Configuring file-descriptor limits"
cat > /etc/security/limits.d/nexus.conf <<EOF
${NEXUS_USER} soft nofile 65536
${NEXUS_USER} hard nofile 65536
EOF

log "Creating the systemd service"
cat > /etc/systemd/system/nexus.service <<EOF
[Unit]
Description=Sonatype Nexus Repository
After=network-online.target
Wants=network-online.target

[Service]
Type=forking
User=${NEXUS_USER}
Group=${NEXUS_GROUP}
LimitNOFILE=65536
ExecStart=${CURRENT_LINK}/bin/nexus start
ExecStop=${CURRENT_LINK}/bin/nexus stop
Restart=on-abort
TimeoutStartSec=600
TimeoutStopSec=600

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable nexus.service

log "Starting Nexus Repository"
systemctl restart nexus.service

log "Waiting for Nexus to answer on port ${NEXUS_PORT}"
READY=false
for _ in $(seq 1 60); do
  if curl --silent --fail "http://127.0.0.1:${NEXUS_PORT}/" >/dev/null; then
    READY=true
    break
  fi
  sleep 5
done

if [[ "${READY}" != "true" ]]; then
  systemctl --no-pager --full status nexus.service || true
  journalctl -u nexus.service --no-pager -n 100 || true
  fail "Nexus did not become ready. Review the service logs above."
fi

PUBLIC_IP="$(curl --silent --max-time 2 http://169.254.169.254/latest/meta-data/public-ipv4 || true)"
PRIVATE_IP="$(hostname -I | awk '{print $1}')"

log "Installation completed successfully"
echo
echo "Local URL:   http://127.0.0.1:${NEXUS_PORT}"
echo "Private URL: http://${PRIVATE_IP}:${NEXUS_PORT}"
if [[ -n "${PUBLIC_IP}" ]]; then
  echo "Public URL:  http://${PUBLIC_IP}:${NEXUS_PORT}"
fi
echo
echo "Initial username: admin"
echo "Initial password file: ${DATA_DIR}/admin.password"
echo
echo "Retrieve it with:"
echo "  sudo cat ${DATA_DIR}/admin.password"
echo
echo "Useful commands:"
echo "  sudo systemctl status nexus"
echo "  sudo systemctl restart nexus"
echo "  sudo journalctl -u nexus -f"
