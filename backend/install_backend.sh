#!/usr/bin/env bash
# PooPing 1-Click Backend Installer & Updater for Linux (Ubuntu / Debian)
#
# Usage:
#   bash backend/install_backend.sh
#   bash backend/install_backend.sh --port /dev/serial/by-id/usb-Silicon_Labs_... --http-port 8000
#
# Safe to re-run anytime after `git pull`: updates code & service while preserving
# your calibrated /opt/pooping/tanks.json and /opt/pooping/last_state.json!

set -euo pipefail

INSTALL_DIR="/opt/pooping"
SERVICE_NAME="pooping.service"
HTTP_PORT="8000"
SERIAL_PORT_ARG=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --port)
      SERIAL_PORT_ARG="$2"
      shift 2
      ;;
    --http-port)
      HTTP_PORT="$2"
      shift 2
      ;;
    -h|--help)
      echo "Usage: bash backend/install_backend.sh [--port /dev/serial/by-id/...] [--http-port 8000]"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_USER="${SUDO_USER:-$USER}"

echo "=== PooPing Backend 1-Click Installer ==="
echo "  User        : ${TARGET_USER}"
echo "  Install dir : ${INSTALL_DIR}"

# 1. Auto-detect persistent USB serial path (prefers Silicon Labs CP2102 Heltec V3)
detect_serial_port() {
  if [[ -n "${SERIAL_PORT_ARG}" ]]; then
    echo "${SERIAL_PORT_ARG}"
    return
  fi
  if [[ -d /dev/serial/by-id ]]; then
    local cp210x
    cp210x="$(ls -1 /dev/serial/by-id/*Silicon_Labs* /dev/serial/by-id/*CP210* 2>/dev/null | head -n 1 || true)"
    if [[ -n "${cp210x}" ]]; then
      echo "${cp210x}"
      return
    fi
    local first_usb
    first_usb="$(ls -1 /dev/serial/by-id/* 2>/dev/null | head -n 1 || true)"
    if [[ -n "${first_usb}" ]]; then
      echo "${first_usb}"
      return
    fi
  fi
  echo "/dev/ttyUSB0"
}

SERIAL_PORT="$(detect_serial_port)"
echo "  Serial port : ${SERIAL_PORT}"
if [[ ! -e "${SERIAL_PORT}" ]]; then
  echo "  [NOTE] ${SERIAL_PORT} is not plugged in right now — service will auto-connect once Heltec V3 is plugged in."
fi

# 2. Ensure python3-venv is available (Debian/Ubuntu ship the venv module without ensurepip, so check for that)
if ! python3 -c 'import ensurepip' >/dev/null 2>&1; then
  echo "[INFO] Installing python3-venv..."
  sudo apt-get update -qq && sudo apt-get install -y python3-venv
fi

# 3. Grant serial dialout group to target user
if ! id -nG "${TARGET_USER}" | grep -qw dialout; then
  echo "[INFO] Adding ${TARGET_USER} to dialout group..."
  sudo usermod -aG dialout "${TARGET_USER}"
fi

# 4. Prepare /opt/pooping & copy backend files (preserving existing tanks.json!)
sudo mkdir -p "${INSTALL_DIR}"
sudo chown -R "${TARGET_USER}:${TARGET_USER}" "${INSTALL_DIR}"

cp "${SCRIPT_DIR}/pooping_backend.py" "${INSTALL_DIR}/pooping_backend.py"
cp "${SCRIPT_DIR}/tanks.example.json" "${INSTALL_DIR}/tanks.example.json"

if [[ ! -f "${INSTALL_DIR}/tanks.json" ]]; then
  cp "${SCRIPT_DIR}/tanks.json" "${INSTALL_DIR}/tanks.json"
  echo "[OK] Created initial ${INSTALL_DIR}/tanks.json (edit anytime — hot-reloads automatically!)."
else
  echo "[OK] Preserved existing ${INSTALL_DIR}/tanks.json."
fi

# 5. Create / update virtual environment
if [[ ! -d "${INSTALL_DIR}/venv" ]]; then
  echo "[INFO] Creating Python venv in ${INSTALL_DIR}/venv..."
  python3 -m venv "${INSTALL_DIR}/venv"
fi
echo "[INFO] Installing/updating Python dependencies (fastapi, uvicorn, pyserial)..."
"${INSTALL_DIR}/venv/bin/pip" install -q --upgrade fastapi uvicorn pyserial

# 6. Install systemd service
SERVICE_PATH="/etc/systemd/system/${SERVICE_NAME}"
sudo tee "${SERVICE_PATH}" >/dev/null <<EOF
[Unit]
Description=PooPing Multi-Tank LoRa REST Backend
After=network-online.target
Wants=network-online.target

[Service]
User=${TARGET_USER}
SupplementaryGroups=dialout
WorkingDirectory=${INSTALL_DIR}
Environment="SERIAL_PORT=${SERIAL_PORT}"
Environment="TANKS_CONFIG=${INSTALL_DIR}/tanks.json"
Environment="STATE_FILE=${INSTALL_DIR}/last_state.json"
ExecStart=${INSTALL_DIR}/venv/bin/uvicorn pooping_backend:app --host 0.0.0.0 --port ${HTTP_PORT}
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

echo "[INFO] Enabling and restarting ${SERVICE_NAME}..."
sudo systemctl daemon-reload
sudo systemctl enable "${SERVICE_NAME}" >/dev/null
sudo systemctl restart "${SERVICE_NAME}"

# 7. Wait for backend health & auto-generate Home Assistant package YAML with real LAN IP
LAN_IP="$(hostname -I 2>/dev/null | awk '{print $1}')"
LAN_IP="${LAN_IP:-127.0.0.1}"

echo "[INFO] Waiting for API on http://127.0.0.1:${HTTP_PORT}/health ..."
for _ in $(seq 1 15); do
  if curl -fsS "http://127.0.0.1:${HTTP_PORT}/health" >/dev/null 2>&1; then
    break
  fi
  sleep 0.5
done

echo ""
echo "=== Live Health Check ==="
curl -fsS "http://127.0.0.1:${HTTP_PORT}/health" | python3 -m json.tool

HA_OUT="${INSTALL_DIR}/homeassistant_pooping.yaml"
curl -fsS "http://127.0.0.1:${HTTP_PORT}/api/homeassistant/package?host=${LAN_IP}:${HTTP_PORT}" > "${HA_OUT}"

echo ""
echo "=== Done! ==="
echo "  REST API (default tank) : http://${LAN_IP}:${HTTP_PORT}/api/pooping"
echo "  REST API (all tanks)    : http://${LAN_IP}:${HTTP_PORT}/api/tanks"
echo "  Edit tank calibration   : nano ${INSTALL_DIR}/tanks.json  (hot-reloads automatically!)"
echo "  Service logs            : journalctl -u ${SERVICE_NAME} -f"
echo ""
echo "=== 1-Step Home Assistant Setup ==="
echo "  Ready-to-use YAML generated at: ${HA_OUT}"
echo "  Option A (Home Assistant Packages — cleanest):"
echo "    Copy ${HA_OUT} to /config/packages/pooping.yaml in Home Assistant"
echo "    (ensure configuration.yaml has:"
echo "       homeassistant:"
echo "         packages: !include_dir_named packages)"
echo "  Option B (Quickest copy-paste):"
echo "    Open http://${LAN_IP}:${HTTP_PORT}/api/homeassistant/package in your browser"
echo "    and paste into Home Assistant's configuration.yaml, then click Reload RESTful Entities!"
