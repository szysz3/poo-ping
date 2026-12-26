# PooPing — Autonomous LoRa Ultrasonic Tank Level Monitor

[![License: GPL-3.0](https://img.shields.io/badge/License-GPL--3.0-blue.svg)](LICENSE)
[![LoRa](https://img.shields.io/badge/LoRa-868.125_MHz_SF7-informational.svg)](#system-architecture)
[![Project Page](https://img.shields.io/badge/Docs-Project_Page-lightgrey.svg)](https://szysz3.github.io/poo-ping/)

Battery-powered ultrasonic tank level sensor (`868.125 MHz` LoRa `SF7`) for septic and rainwater tanks. Designed for sub-zero outdoor operation, condensing chimneys, multi-year Li-Po runtime (`~100 µA` sleep floor), and local Home Assistant integration via a **Heltec WiFi LoRa 32 V3** USB-C gateway and Docker FastAPI backend.

<table>
  <tr>
    <td width="54%" align="center" valign="middle">
      <a href="docs/images/build_enclosure_electronics.jpg"><img src="docs/images/build_enclosure_electronics.jpg" alt="Node electronics inside PETG enclosure" /></a>
    </td>
    <td width="27%" align="center" valign="middle">
      <a href="docs/images/build_full_assembly.jpg"><img src="docs/images/build_full_assembly.jpg" alt="Complete bolted ring, PVC tripod, sensor head, and lid C-clamp assembly" /></a>
    </td>
    <td width="19%" align="center" valign="middle">
      <a href="docs/images/ha_dashboard_card.jpg"><img src="docs/images/ha_dashboard_card.jpg" alt="Live Home Assistant dashboard showing animated glassmorphic liquid septic tank card at 54.4 percent, last reading timestamp, volume, distance, and telemetry status" /></a>
    </td>
  </tr>
  <tr>
    <td valign="top">
      <strong>Node Electronics:</strong> Feather 32u4 RFM95 (<code>82 mm</code> wire antenna), Pololu 2810 MOSFET switch, <code>DFR-15088</code> ProtoBoard, <code>3×</code> flat Wago 221-413 disconnects, and IP68 <code>M12</code> gland.
    </td>
    <td valign="top">
      <strong>Mechanical Assembly:</strong> Bolted <code>360°</code> PETG rim ring, <code>120°</code> <code>Ø20 mm</code> PVC tripod, <code>84 cm</code> drop pipe, bottom <code>SEN0311</code> head, and lid C-clamp.
    </td>
    <td valign="top">
      <strong>Home Assistant Card:</strong> Custom animated liquid card (<code>54.4%</code>, <code>+5 mm</code> delta), <code>Last Reading</code> timestamp, volumes, distance, and telemetry/health status.
    </td>
  </tr>
</table>

---

## Core Engineering Highlights

| Area | Implementation |
| :--- | :--- |
| **Low-Quiescent Deep Sleep** | `VBUS`-gated USB/PLL/regulator shutdown, `<12 ms` 16× oversampled OCV, adaptive `8h → 4h → 2h` WDT sleep + cold-aware `3.32 V` hibernation (**`14–22 mos`** stock on `2500 mAh`; **`2.3–3.3 yrs`** on drop-in `5000 mAh`). |
| **Acoustic Fault Isolation** | 3-frame median + spread filter, `<120 mm` droplet rejection (`q=2`), **wet-eye isolation (`q=5 acoustic_blind`)** separating damped piezo eyes from wiring/power faults (`q=3`), and 2-wake spike confirmation. |
| **Condensation Control (`-20 °C`)** | `50 mm` closed-cell XPS thermal baffle held by a single PETG pipe collar + anti-capillary **proud-horn cup** (`1.2 mm` proud tips, `45°` bevels, `+3.2 mm` drip eave). |
| **Irregular-Chimney Rig** | Bolted `360°` rim ring (`9× 40°` PETG arcs, `0` supports, `0` zip-ties) with `3×` radial `M5×35` brick-centering bolts fitting `56.5–62 cm` chimneys while the concrete lid slides off freely. |
| **Field Serviceability** | `Plastik 70`-coated `DFR-15088` ProtoBoard with **`3×` flat `Wago 221-413`** quick-disconnects — flip 3 levers and slide the box off its keyholes while the sensor stays sealed in the tank. |
| **Multi-Tank API & HA** | Single USB-C gateway serves multiple nodes (`septic`, `rainwater`). `tanks.json` hot-reloads without restart; `/api/homeassistant/package` outputs ready-to-use Home Assistant YAML. |

---

## System Architecture

```mermaid
flowchart LR
    subgraph TANK["Outdoor Tank Node(s)"]
        N["Feather 32u4 RFM95<br/>Pololu 2810 + SEN0311<br/>1S Li-Po"]
    end

    subgraph GW["Indoor USB-C Gateway"]
        H["Heltec WiFi LoRa 32 V3<br/>SX1262 + 0.96″ OLED<br/>Auto-RX Watchdog"]
    end

    subgraph SRV["Linux Host (Docker / systemd)"]
        B["FastAPI Backend<br/>pooping_backend.py<br/>Hot-Reload tanks.json"]
    end

    subgraph HA["Home Assistant"]
        D["Fill %, Volumes,<br/>OLS mV/day, Alerts"]
    end

    N -- "868.125 MHz LoRa SF7<br/>110 ms ToA · 14 dBm (-71 dBm RSSI)<br/>Adaptive 8h → 4h → 2h sleep" --> H
    H -- "USB-C 9600 8N1 JSON<br/>+ Live RSSI & SNR" --> B
    B -- "REST API (/api/pooping)<br/>+ Auto YAML Package" --> D
```

---

## Engineering Schematics

> See [`DEV_SETUP.md`](DEV_SETUP.md) for all 8 schematics and the 10-step bring-up procedure, or the concise overview on the [Project Page](https://szysz3.github.io/poo-ping/).

<table>
  <tr>
    <td width="50%" valign="top">
      <a href="docs/images/chimney_architecture.jpg"><img src="docs/images/chimney_architecture.jpg" alt="4-Season Chimney and Thermal Vault Architecture" /></a>
      <br /><strong>4-Season Chimney Architecture:</strong> Bolted wind-seal ring, 50 mm XPS thermal baffle (~90% less lid heat loss), and warm isothermal vault.
    </td>
    <td width="50%" valign="top">
      <a href="docs/images/sensor_cup_cross_section.jpg"><img src="docs/images/sensor_cup_cross_section.jpg" alt="Proud-Horn Ultrasonic Sensor Cup Cross-Section" /></a>
      <br /><strong>Anti-Capillary Proud-Horn Cup:</strong> <code>5.2 mm</code> base holds aluminum piezo tips <code>1.2 mm</code> proud with <code>45°</code> self-draining bevels and a <code>+3.2 mm</code> drip eave.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <a href="docs/images/05_bolted_ring_assembly.jpg"><img src="docs/images/05_bolted_ring_assembly.jpg" alt="1-Piece Bolted 360 Degree Ring and C-Clamp Gate" /></a>
      <br /><strong>Bolted 360° Ring &amp; C-Clamp Gate:</strong> Nine <code>40°</code> arcs bolt into one rigid <code>Ø680 mm</code> wheel with an unbroken <code>0°</code> gate arch and <code>3×</code> radial brick-centering bolts.
    </td>
    <td width="50%" valign="top">
      <a href="docs/images/08_wago_enclosure_wiring.png"><img src="docs/images/08_wago_enclosure_wiring.png" alt="1:1 Enclosure Millimeter Budget with Flat Wago 221-413" /></a>
      <br /><strong>1-Finger Flat Wago Quick-Disconnect:</strong> Exact 1:1 enclosure millimeter budget with <code>3×</code> flat <code>Wago 221-413</code> blocks (all levers facing straight up) for 30-second indoor recharging.
    </td>
  </tr>
</table>

---

## Quick Start — 1-Click Backend Install

Plug the flashed **Heltec WiFi LoRa 32 V3** ([`pooping_gateway.ino`](firmware/pooping_gateway/pooping_gateway.ino)) into any Linux host (Ubuntu/Debian, Mini PC, Raspberry Pi, or NAS) via USB-C and clone this repo.

> **LAN-Only Note:** The REST API binds to port `8000` with no authentication for frictionless local Home Assistant polling — keep it on your private LAN / VLAN and do not expose port `8000` directly to the public internet.

### Option 1: Docker Compose (Recommended)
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

1. **Add REST Sensors (zero copy/paste indentation issues):**
   Run on Home Assistant's Terminal/SSH add-on (or paste `http://<YOUR_SERVER_IP>:8000/api/homeassistant/package` at the bottom of `/config/configuration.yaml` — if you already have a `rest:` block, omit the top `rest:` line):
   ```bash
   # Option A — separate package file (in /config/configuration.yaml add:
   #   homeassistant:
   #     packages: !include_dir_named packages
   # )
   mkdir -p /config/packages
   curl -s http://<YOUR_SERVER_IP>:8000/api/homeassistant/package -o /config/packages/pooping.yaml

   # Option B — direct append (if /config/configuration.yaml does not already have a `rest:` key):
   printf "\n" >> /config/configuration.yaml
   curl -s http://<YOUR_SERVER_IP>:8000/api/homeassistant/package >> /config/configuration.yaml
   ```
   Then run **Developer Tools → YAML → Check Configuration** and **Restart Home Assistant** *(first-time `rest:` setup needs a full restart; afterwards just reload RESTful Entities)*.
2. **Install the Custom Animated Liquid Card (`custom:pooping-septic-card`):**
   * Copy [`homeassistant/www/pooping-septic-card.js`](homeassistant/www/pooping-septic-card.js) to `/config/www/pooping-septic-card.js` on Home Assistant.
   * Register it under **Settings → Dashboards → `⋮` → Resources → `+ Add Resource`**: URL `/local/pooping-septic-card.js`, type **JavaScript Module**.
3. **Add the Dashboard (Responsive 3-Column Layout: Animated Tank Card & Level + Telemetry & Alerts + 7-Day Charts):**
   * **Single tab inside an existing multi-tab dashboard (safe — never touches other tabs):** copy [`homeassistant/pooping_tab_card.yaml`](homeassistant/pooping_tab_card.yaml) (`pbcopy < homeassistant/pooping_tab_card.yaml`) → open your tab → **Edit (top-right pencil) → Tab pencil → `⋮` → Edit in YAML** → paste & **Save**.
   * **Standalone sidebar dashboard:** create a blank `PooPing` dashboard under *Settings → Dashboards* → **Edit → `⋮` → Raw configuration editor** → paste [`homeassistant/pooping_dashboard.yaml`](homeassistant/pooping_dashboard.yaml) & **Save**.
4. **2-Decimal Battery Voltage (`4.07 V`):** Home Assistant defaults `device_class: voltage` to whole numbers (`4 V`). Click **`Battery Voltage`** on your dashboard → **⚙️ (Gear)** → **Display precision → `4.07`** → **Update**.
5. **Optional Push Alerts:** See [`homeassistant/dashboard_and_automations.yaml`](homeassistant/dashboard_and_automations.yaml) for mobile alerts (`≥ 85%` full, rapid fill / leak, `≤ 15%` low battery, sensor cleaning needed, level outdated, stale/offline).

---

## Configuring Tanks & Adding a 2nd Tank (e.g. Rainwater for Plants)

Edit **`./data/tanks.json`** (Docker Compose) or **`/opt/pooping/tanks.json`** (native `systemd`) anytime — **changes hot-reload automatically** with zero restart (fill %, liters, and remaining space update on the next API call):

```json
{
  "default_tank": "septic",
  "tanks": {
    "septic": {
      "name": "PooPing Septic",
      "dist_empty_mm": 1720,
      "dist_full_mm": 220,
      "capacity_liters": 10000,
      "rapid_fill_alert_mm": 120,
      "max_jump_up_mm": 550,
      "riser_bypass_margin_mm": 0,
      "fouling_alert_cycles": 3,
      "stale_after_seconds": 68400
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
      "stale_after_seconds": 68400
    }
  }
}
```

To add a second node on a rainwater tank:
1. Change `#define NODE_ID "rainwater"` in [`firmware/pooping_node/pooping_node.ino`](firmware/pooping_node/pooping_node.ino) and flash the second Feather.
2. Add the `"rainwater"` block to `./data/tanks.json` (or `/opt/pooping/tanks.json`, see [`backend/tanks.example.json`](backend/tanks.example.json)).
3. Re-fetch `http://<YOUR_SERVER_IP>:8000/api/homeassistant/package` — both tanks now share the same single Heltec V3 gateway and backend!

---

## Power Management & Battery Life

[`firmware/pooping_node/pooping_node.ino`](firmware/pooping_node/pooping_node.ino) (`DEV_MODE 0`) uses adaptive WDT deep sleep (`8 h` `<70%` → `4 h` `70–83%` → `2 h` `≥83%` / anomaly, plus `24 h` low-battery hibernate below `3.42 V`, or `3.32 V` below `0 °C`), `VBUS`-gated USB/PLL shutdown, scoped 16× oversampled OCV reads, and `SF7` @ `14 dBm` LoRa TX (`~110 ms` air-time).

* **4-season average current:** `~140–200 µA` stock Feather (`~69–108 µA` with optional `BAS16` diode + `1 MΩ` divider + BOD fuse off).
* **Diagnostics:** Backend computes rolling `battery_mv_per_day` via OLS; see [`DEV_SETUP.md` Step 8](DEV_SETUP.md#step-8-sleep-current-fault-isolation-mcp73831-leak-test--external-li-po-charging) for sleep-current fault isolation (`MCP73831` leak check).

| Drop-In Battery (fits `cad/node_enclosure.scad`) | Cold Rating | Est. Autonomy (Stock Feather) |
| :--- | :---: | :---: |
| `2,500 mAh` 1S Li-Po (under-PCB tray) | `-10 °C` | `~14–22 months` |
| `LP105085` `5,000 mAh` 1S Li-Po (under-PCB tray) | `-20 °C` | `~2.3–3.3 years` |
| `Molicel INR18650-M35A` (`3,500 mAh` + 1S PCM) | `-40 °C` | `~1.7–2.4 years` |
| `ER26500M` `6,500 mAh` `3.6 V Li-SOCl2` *(primary, diode req.; **not supported yet**, see below)* | `-55 °C` | `~4.0 years` (theoretical) |

> **Li-SOCl2 cells:** the firmware hibernate cutoff (`3.42 V`) and the backend battery curve are tuned for Li-Po. A `3.6 V` primary cell reads as `~7%` and, after the diode drop, can fall below the cutoff and keep the node in `24 h` hibernation.

---

## Telemetry Reference: Statuses, Signal Quality & REST API

Endpoints served by [`backend/pooping_backend.py`](backend/pooping_backend.py) on port `8000`:
* `GET /api/pooping` — default tank telemetry JSON (`septic`)
* `GET /api/tanks` — all configured tanks map + `gateway_ok`
* `GET /api/tanks/{tank_id}` — single tank telemetry JSON
* `GET /api/homeassistant/package` — auto-generated Home Assistant `rest:` YAML for all tanks
* `GET /health` — liveness & serial gateway status

<details>
<summary><strong>Click to expand full Telemetry Reference Tables (Quality Codes, Statuses, Sensor Health & JSON Schema)</strong></summary>

### 1. Firmware Quality Code (`q`) → `signal_quality`

| Firmware `q` | Firmware `d` | Backend `signal_quality` | Meaning |
| :-: | :-: | :--- | :--- |
| **`0`** | `120..4499` mm | `ok` | Clean 3-frame median with spread `≤ 80 mm` (`MAX_SPREAD_MM`). |
| **`1`** | `120..4499` mm | `noisy_spread` | Valid echoes received, but max–min spread across the 3-frame burst exceeded `80 mm` (turbulence, foam, or condensation jitter). |
| **`2`** | `-2` | `close_fouling` | Median echo `< 120 mm` (`MIN_VALID_DIST_MM`) — droplet or spiderweb directly on the ultrasonic eyes (rejected so it never fakes `100% FULL`). |
| **`3`** | `-1` | `timeout` | Zero valid UART frames received from `SEN0311` across both bursts (power/wiring/disconnected sensor fault). |
| **`4`** | `-1` | `low_battery_hibernate` | Resting battery voltage dropped below **`3.42 V`** (`3.32 V` when `< 0 °C`) for 2 consecutive wakes — node skipped ultrasonic sensing and entered `24 h` hibernation to protect the Li-Po cell. |
| **`5`** | `-3` | `acoustic_blind` | Valid-checksum `0x0000`/out-of-range frames received from `SEN0311` — proves Pololu 2810, cable, and sensor MCU are alive, isolating the fault strictly to water droplets/frost/foam damping the ultrasonic eyes. |

### 2. Backend `status` (`sensor.pooping_septic_status`)

| `status` value | Source / Precedence | Meaning & Behavior |
| :--- | :--- | :--- |
| **`ok`** | Packet (`q = 0`) | Clean reading accepted; `distance_mm`, `fill_percent`, and volumes updated. |
| **`ok_noisy`** | Packet (`q = 1`) | Reading accepted, but acoustic spread was `> 80 mm` and jump wasn't suspicious. Increments `consecutive_errors`. |
| **`suspect_spike`** | Backend filter | Sudden upward level jump (`> 550 mm` when clean, or `> 120 mm` when noisy) held for 1 cycle (`pending_spike_mm`) until confirmed by the next wake. Preserves last good `distance_mm`. |
| **`close_fouling`** | Packet (`q = 2`) | Echo `< 120 mm` (droplet/cobweb on eyes). Preserves last good `distance_mm` and increments `consecutive_errors`. |
| **`acoustic_blind`** | Packet (`q = 5`) | Sensor UART & power healthy, but piezo eyes damped by droplets/frost/foam (`0x0000` frames). Preserves last good `distance_mm` and increments `consecutive_errors`. |
| **`sensor_error`** | Packet (`q = 3` or invalid `d`) | Zero valid UART frames received (wiring/power/sensor fault). Preserves last good `distance_mm` and increments `consecutive_errors`. |
| **`low_battery_hibernate`** | Packet (`q = 4`) | Node conserving battery in `24 h` sleep (`< 3.42 V`, or `< 3.32 V` below `0 °C`). Preserves last good `distance_mm` and does **not** increment `consecutive_errors`. |
| **`waiting_for_first_packet`** | Initial boot | Backend started with no saved `last_state.json` and hasn't received a packet yet. |
| **`serial_error: <msg>`** | USB error (before 1st packet) | USB serial port to Heltec V3 could not be opened before any packet was received. |
| **`gateway_disconnected`** | USB error (after 1st packet) | Heltec V3 USB-C port disconnected/errored while last packet is still fresh (`gateway_ok = false`, `binary_sensor...gateway_connected = off`). |
| **`stale`** | **Highest override** | No packet received within `stale_after_seconds` (dynamically `2.4×` the node's `next_wake_hours`: `4.8 h` / `9.6 h` / `19.2 h` / `57.6 h`). Triggers `pooping_septic_stale_alert`. |

### 3. Backend `sensor_health` (`sensor.pooping_septic_sensor_health`)

| `sensor_health` value | Meaning |
| :--- | :--- |
| **`unknown`** | No packets received yet. |
| **`healthy`** | Last measurement was clean (`q = 0`, resetting `consecutive_errors = 0`). Also preserved during `low_battery_hibernate`. |
| **`noisy`** | `1–2` consecutive `ok_noisy` (`q = 1`) cycles. |
| **`suspect_spike`** | `1–2` consecutive unconfirmed upward jump rejections. |
| **`degraded`** | `1–2` consecutive `close_fouling` (`q = 2`), `acoustic_blind` (`q = 5`), or `sensor_error` (`q = 3`) cycles. |
| **`needs_cleaning`** | **`≥ 3` consecutive** error, fouling, noisy, or spike cycles (`fouling_alert_cycles`). Flips `binary_sensor.pooping_septic_sensor_cleaning_needed` to **`on`**. |

### 4. Key Diagnostic JSON Fields

| JSON Field | Source | Meaning |
| :--- | :--- | :--- |
| `distance_mm`, `fill_percent`, `volume_liters`, `remaining_liters` | Computed | Latest accepted level reading & tank volumes from `tanks.json` calibration (`1720 / 220 mm`, `10,000 L`). Held on `sensor_error` / `close_fouling` / `low_battery_hibernate`. |
| `battery_v`, `battery_percent` | Firmware `v` (16× ADC) | Resting 3-decimal Li-Po open-circuit voltage (`V`) and temperature-independent 1S Li-Po lookup `%`. |
| `battery_mv_per_day` | Backend OLS slope | Rolling linear-regression battery drain rate (`mV/day`, populated after ≥ 3 wakes spanning ≥ 24 h). `< 3 mV/day` at steady temp = zero hardware leak. |
| `enclosure_temp_c` | Firmware `t` | Internal ATmega32u4 die temperature (`°C`, calibrated via `TEMP_OFFSET_C`). |
| `sample_spread_mm` | Firmware `s` | Max − min ultrasonic spread (`mm`) across the 3-frame burst (`null` on timeout/fouling). |
| `rssi_dbm`, `snr_db` | Heltec V3 gateway | Received `868.125 MHz` LoRa signal strength (`dBm`) & signal-to-noise ratio (`dB`). |
| `last_update`, `last_level_at`, `level_outdated` | Backend | Time of the last packet, time of the last **accepted level reading**, and a flag set when that reading is older than `19 h`. Packets keep arriving while the sensor is blind or the node hibernates, so only `last_level_at` tells you how old the level is. |
| `level_change_mm`, `rapid_fill_alert`, `pending_spike_mm` | Backend filter | Delta vs previous accepted reading, rapid-inflow alert flag (`≥ 120 mm` per wake cycle; the threshold grows with elapsed time after gaps over `9 h`, and a return to the level before a false far echo is ignored), and unconfirmed jump held for 1-cycle confirmation. |
| `wake_count`, `unexpected_reboots` | Firmware `c` / Backend | Monotonic boot-session wake counter; if `c` resets to `1` unexpectedly, `unexpected_reboots` increments (spots brownouts or manual resets). |
| `next_wake_hours`, `stale_after_seconds` | Firmware `n` / Backend | Node's scheduled next deep sleep (`8` / `4` / `2` / `24 h`) and dynamic staleness deadline (`2.4×` `next_wake_hours`). |
| `gateway_ok`, `serial_error` | Backend serial thread | Live USB-C connection state to the Heltec V3 gateway (`false` + error string if unplugged). |

</details>

---

## 3D-Printed Hardware & Core BOM

All parts are parametric OpenSCAD and print in **PETG with zero supports** (`0.20 mm` layers, `25–30%` Gyroid). Export all 14 individual binary STLs locally via Docker OpenSCAD (`stl/` is gitignored):

```bash
./export_stl.sh            # All 14 production STLs (node + ring + baffle + gateway)
```

* **Electronics:** Adafruit Feather 32u4 RFM95 (`868 MHz`), DFRobot `SEN0311` (`A02YYUW`), Pololu 2810 MOSFET switch, `DFR-15088` ProtoBoard, `3×` Wago 221-413, `2×` IP68 `M12×1.5` glands, Heltec WiFi LoRa 32 V3 gateway.
* **CAD Modules:** [`cad/node_enclosure.scad`](cad/node_enclosure.scad) (enclosure, lid, solar canopy, C-arm, PVC tripod hub & threaded sensor head), [`cad/rim_ring.scad`](cad/rim_ring.scad) (9-segment bolted `360°` rim ring), [`cad/sensor_cup_and_baffle.scad`](cad/sensor_cup_and_baffle.scad) (proud-horn cup & `Ø96 mm` XPS pipe flange), and [`cad/gateway_case.scad`](cad/gateway_case.scad) (snap-fit Heltec V3 case).
* **Full wiring, soldering map, fasteners, and assembly:** see [`DEV_SETUP.md`](DEV_SETUP.md).

---

## Repository Map

| Path | Purpose |
| :--- | :--- |
| [`docs/index.html`](docs/index.html) & `docs/images/` | Minimalist technical GitHub Pages overview, real hardware build photos, and 8 engineering schematics |
| [`firmware/pooping_node/pooping_node.ino`](firmware/pooping_node/pooping_node.ino) | Feather 32u4 RFM95 node firmware (`SF7`, 3-frame median, `q = 5 acoustic_blind`, `8 s` WDT, cold-aware `3.32 V` hibernate, adaptive `8h/4h/2h` sleep) |
| [`firmware/pooping_gateway/pooping_gateway.ino`](firmware/pooping_gateway/pooping_gateway.ino) | Heltec WiFi LoRa 32 V3 USB-C gateway firmware (`SF7`, RadioLib v8 + OLED + boot/RX auto-recovery) |
| [`backend/pooping_backend.py`](backend/pooping_backend.py) | FastAPI multi-tank REST API (hot-reloading `tanks.json`, `q = 5 acoustic_blind`, dynamic staleness, 1S Li-Po OCV, HA YAML generator) |
| [`backend/tests/`](backend/tests/) | Backend test suite: `pip install -r backend/requirements-dev.txt && pytest backend/tests` |
| [`backend/tanks.json`](backend/tanks.json) / [`tanks.example.json`](backend/tanks.example.json) | Production tank calibration (`1720 / 220 mm` on 84 cm PVC tripod, `10,000 L`) & 2-tank rainwater example |
| [`docker-compose.yml`](docker-compose.yml) / [`backend/Dockerfile`](backend/Dockerfile) | 1-command Docker Compose deployment (USB hot-plug safe, persistent `./data/` volume) |
| [`backend/install_backend.sh`](backend/install_backend.sh) / [`pooping.service`](backend/pooping.service) | Alternative 1-click native Ubuntu `systemd` installer & unit template |
| [`homeassistant/configuration.yaml`](homeassistant/configuration.yaml) | Static REST sensor reference (12 sensors + 5 binary sensors) |
| [`homeassistant/www/pooping-septic-card.js`](homeassistant/www/pooping-septic-card.js) | Zero-dependency glassmorphic animated liquid Lovelace card (`custom:pooping-septic-card`) |
| [`homeassistant/pooping_dashboard.yaml`](homeassistant/pooping_dashboard.yaml) / [`pooping_tab_card.yaml`](homeassistant/pooping_tab_card.yaml) | Responsive 3-column Sections dashboard & single-tab view |
| [`homeassistant/dashboard_and_automations.yaml`](homeassistant/dashboard_and_automations.yaml) | Mobile push notification automations (`≥85%`, rapid fill, low battery, cleaning, level outdated, stale) |
| [`cad/`](cad/) | Parametric OpenSCAD sources: [`node_enclosure.scad`](cad/node_enclosure.scad), [`rim_ring.scad`](cad/rim_ring.scad), [`sensor_cup_and_baffle.scad`](cad/sensor_cup_and_baffle.scad), [`gateway_case.scad`](cad/gateway_case.scad) |
| [`export_stl.sh`](export_stl.sh) | 1-command Docker OpenSCAD exporter (strictly **1 model → 1 STL**: `./export_stl.sh`, `./export_stl.sh node`, `./export_stl.sh ring`, `./export_stl.sh baffle`, `./export_stl.sh gateway`) → 14 `.stl` files in `./stl/` |
| [`DEV_SETUP.md`](DEV_SETUP.md) & `docs/images/` | Step-by-step wiring, ProtoBoard soldering & `Plastik 70`, sleep-current diagnostics, bolted ring & XPS/cup assembly with engineering diagrams |
| [`LICENSE`](LICENSE) | GNU General Public License v3.0 (GPL-3.0) — strong copyleft keeping all code, CAD, and derivative works open source |

---

## License

This project — including its firmware, FastAPI backend, Home Assistant configurations, documentation, and parametric OpenSCAD CAD models — is licensed under the **[GNU General Public License v3.0 (GPL-3.0)](LICENSE)**. You are free to use, modify, build, and share it, provided that any distributed modifications or derivative works are also released under GPL-3.0 with full source code.
