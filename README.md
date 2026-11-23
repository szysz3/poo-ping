# PooPing — Autonomous LoRa Septic & Rainwater Tank Level Monitor

Battery-powered ultrasonic tank level sensor (`868.125 MHz` LoRa) sending live telemetry directly to an **Ubuntu Server (Mac Mini)** via a **Heltec WiFi LoRa 32 V3** USB-C gateway, with **1-click backend deployment**, **hot-reloading multi-tank `tanks.json` configuration** (e.g. septic tank + rainwater plant-watering tank), and **auto-generated Home Assistant YAML**.

---

## System Overview

```text
[Tank Node(s): Feather 32u4 RFM95 + Pololu 2810 + SEN0311 + 2500mAh Li-Po]
        │  868.125 MHz LoRa (SF9, BW 125 kHz, CR 4/5, SyncWord 0x12)
        │  11–16 months battery life (3-hour deep sleep, 150–300 µA)
        ▼
[Indoor Gateway: Heltec WiFi LoRa 32 V3 (SX1262 + 0.96" OLED + ANT0004)]
        │  USB-C (9600 8N1 JSON + live RSSI/SNR)
        ▼
[Ubuntu Server (Mac Mini): backend/pooping_backend.py + tanks.json]
        │  HTTP REST API (/api/pooping, /api/tanks/{id}, /api/homeassistant/package)
        ▼
[Home Assistant: Fill %, Liters, Remaining Space, Battery %, Signal, Alerts]
```

---

## Quick Start — 1-Click Backend Install (Ubuntu Server / Mac Mini)

Plug the flashed **Heltec WiFi LoRa 32 V3** (`firmware/pooping_gateway/pooping_gateway.ino`) into your Mac Mini via USB-C and pull this repo.

### Option 1: Docker Compose (Recommended — Unified with Your Other Services)
```bash
# Optional: pin persistent USB port so it never drifts across reboots:
# echo "SERIAL_PORT=$(ls /dev/serial/by-id/*Silicon_Labs* | head -n1)" > .env

docker compose up -d --build
```
* **Auto-creates `./data/tanks.json`** on first boot (edit anytime — hot-reloads automatically!) and persists `./data/last_state.json`.
* **USB hot-plug safe** (uses strict USB-serial `device_cgroup_rules` `c 188:* rmw`, no `privileged: true` needed — unplugging/replugging the Heltec V3 auto-reconnects in 5 s!).
* **Verify:** `curl -s http://localhost:8000/api/pooping | python3 -m json.tool`

### Option 2: Native `systemd` + `venv` (Non-Docker Alternative)
```bash
bash backend/install_backend.sh
```
Auto-detects `/dev/serial/by-id/...`, installs `/opt/pooping` + `pooping.service`, and saves `/opt/pooping/homeassistant_pooping.yaml`.

---

## 2-Minute Home Assistant Setup

* **Option A (Fastest — auto-generated with your server's exact IP & tanks):**
  Open `http://<YOUR_SERVER_IP>:8000/api/homeassistant/package` in a browser (or copy `/opt/pooping/homeassistant_pooping.yaml` into Home Assistant's `/config/packages/pooping.yaml`), then reload **RESTful Entities** in *Developer Tools → YAML*.
* **Option B (Dashboard + Push Alerts):**
  See [`homeassistant/dashboard_and_automations.yaml`](homeassistant/dashboard_and_automations.yaml) for a ready-to-paste Lovelace Gauge/Telemetry card and mobile push alerts (`≥ 85%` full, rapid fill / leak, `≤ 15%` low battery, sensor cleaning needed).

---

## Configuring Tanks & Adding a 2nd Tank (e.g. Rainwater for Plants)

Edit **`/opt/pooping/tanks.json`** anytime — **changes hot-reload automatically** with zero restart (fill %, liters, and remaining space update on the next API call):

```json
{
  "default_tank": "septic",
  "tanks": {
    "septic": {
      "name": "PooPing Septic",
      "dist_empty_mm": 2590,
      "dist_full_mm": 1090,
      "capacity_liters": 10000,
      "rapid_fill_alert_mm": 120,
      "max_jump_up_mm": 550,
      "riser_bypass_margin_mm": 150,
      "fouling_alert_cycles": 3,
      "stale_after_seconds": 25200
    },
    "rainwater": {
      "name": "Rainwater Tank",
      "dist_empty_mm": 1800,
      "dist_full_mm": 300,
      "capacity_liters": 5000,
      "rapid_fill_alert_mm": null,
      "max_jump_up_mm": null,
      "riser_bypass_margin_mm": 0,
      "fouling_alert_cycles": 3,
      "stale_after_seconds": 25200
    }
  }
}
```

To add a second node on a rainwater tank:
1. Change `#define NODE_ID "rainwater"` in [`firmware/pooping_node/pooping_node.ino`](firmware/pooping_node/pooping_node.ino) and flash the second Feather.
2. Add the `"rainwater"` block to `/opt/pooping/tanks.json` (see [`backend/tanks.example.json`](backend/tanks.example.json)).
3. Re-fetch `http://<YOUR_SERVER_IP>:8000/api/homeassistant/package` — both tanks now share the same single Heltec V3 gateway and backend!

---

## Repository Map

| Path | Purpose |
| :--- | :--- |
| [`firmware/pooping_node/pooping_node.ino`](firmware/pooping_node/pooping_node.ino) | Feather 32u4 RFM95 node firmware (5-sample median, `NODE_ID`, `DEV_MODE 1/0`, 3h deep sleep) |
| [`firmware/pooping_gateway/pooping_gateway.ino`](firmware/pooping_gateway/pooping_gateway.ino) | Heltec WiFi LoRa 32 V3 USB-C gateway firmware (RadioLib v8 + live 0.96" OLED + RSSI/SNR) |
| [`backend/pooping_backend.py`](backend/pooping_backend.py) | FastAPI multi-tank REST API (hot-reloading `tanks.json`, liters, 1S Li-Po OCV curve, HA YAML generator) |
| [`backend/tanks.json`](backend/tanks.json) / [`tanks.example.json`](backend/tanks.example.json) | Production tank calibration (`2590 / 1090 mm`, `10,000 L`) & 2-tank rainwater example |
| [`docker-compose.yml`](docker-compose.yml) / [`backend/Dockerfile`](backend/Dockerfile) | 1-command Docker Compose deployment (USB hot-plug safe, persistent `./data/` volume) |
| [`backend/install_backend.sh`](backend/install_backend.sh) | Alternative 1-click native Ubuntu `systemd` installer |
| [`homeassistant/configuration.yaml`](homeassistant/configuration.yaml) | Static REST sensor reference (11 sensors + 3 binary sensors) |
| [`homeassistant/dashboard_and_automations.yaml`](homeassistant/dashboard_and_automations.yaml) | Ready-to-paste Lovelace Dashboard card & mobile notification automations |
| [`case_v2.scad`](case_v2.scad) | **Production v2** 3-plate, 8-part, support-free PETG enclosure & concrete-isolated C-clamp (`75 cm × 54.1 mm` lid, 22 metal pieces) |
| [`gateway_case.scad`](gateway_case.scad) | Zero-screw snap-fit desktop dust enclosure for Heltec V3 (internal coax bay + SMA bulkhead + OLED window) |
| [`implementation_plan.md`](implementation_plan.md) & [`DEV_SETUP.md`](DEV_SETUP.md) | Complete engineering spec, wiring tables, and step-by-step bench bring-up guide |
