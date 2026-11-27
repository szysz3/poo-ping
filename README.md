# PooPing — Autonomous LoRa Septic & Rainwater Tank Level Monitor

Battery-powered ultrasonic tank level sensor (`868.125 MHz` LoRa) sending live telemetry directly to an **Ubuntu Server (Mac Mini)** via a **Heltec WiFi LoRa 32 V3** USB-C gateway, with **1-click backend deployment**, **hot-reloading multi-tank `tanks.json` configuration** (e.g. septic tank + rainwater plant-watering tank), and **auto-generated Home Assistant YAML**.

---

## System Overview

```text
[Tank Node(s): Feather 32u4 RFM95 + Pololu 2810 + SEN0311 + 2500mAh Li-Po]
        │  868.125 MHz LoRa (SF9, BW 125 kHz, CR 4/5, SyncWord 0x12, 14 dBm)
        │  15–21 months battery life (3-hour deep sleep, ~115–155 µA avg)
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
2. **Add the Dashboard (Gauge + Telemetry + 7-Day Fill & Battery Graphs):**
   * **Single tab inside an existing multi-tab dashboard (safe — never touches other tabs):** copy [`homeassistant/pooping_tab_card.yaml`](homeassistant/pooping_tab_card.yaml) (`pbcopy < homeassistant/pooping_tab_card.yaml`) → open your tab → **Edit → `+ Add Card` → `Manual`** → paste & **Save**.
   * **Standalone sidebar dashboard:** create a blank `PooPing` dashboard under *Settings → Dashboards* → **Edit → `⋮` → Raw configuration editor** → paste [`homeassistant/pooping_dashboard.yaml`](homeassistant/pooping_dashboard.yaml) & **Save**.
3. **2-Decimal Battery Voltage (`4.07 V`):** Home Assistant defaults `device_class: voltage` to whole numbers (`4 V`). Click **`Battery Voltage`** on your dashboard → **⚙️ (Gear)** → **Display precision → `4.07`** → **Update**.
4. **Optional Push Alerts:** See [`homeassistant/dashboard_and_automations.yaml`](homeassistant/dashboard_and_automations.yaml) for mobile alerts (`≥ 85%` full, rapid fill / leak, `≤ 15%` low battery, sensor cleaning needed).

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
      "stale_after_seconds": 32400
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
      "stale_after_seconds": 32400
    }
  }
}
```

To add a second node on a rainwater tank:
1. Change `#define NODE_ID "rainwater"` in [`firmware/pooping_node/pooping_node.ino`](firmware/pooping_node/pooping_node.ino) and flash the second Feather.
2. Add the `"rainwater"` block to `./data/tanks.json` (or `/opt/pooping/tanks.json`, see [`backend/tanks.example.json`](backend/tanks.example.json)).
3. Re-fetch `http://<YOUR_SERVER_IP>:8000/api/homeassistant/package` — both tanks now share the same single Heltec V3 gateway and backend!

---

## Power Management & Winter Battery Life (`2500 mAh` Li-Po)

[`firmware/pooping_node/pooping_node.ino`](firmware/pooping_node/pooping_node.ino) (`DEV_MODE 0`) wakes once every **~3 hours** (`1350 × 8 s` WDT cycles, ~3.0–3.5 h depending on AVR WDT RC oscillator drift) and applies full ATmega32u4 silicon-level power shutdown:
* **Full USB hardware shutdown** (`USBDevice.detach()` + `UDCON` detach + `UDIEN`/`USBINT` clear + `FRZCLK` + `PLLCSR`/`PLLFRQ` PLL off + `USBCON` `USBE`/`OTGPADE`/`VBUSTE` off + `UHWCON` pad regulator off + `power_usb_disable()`).
* **Resting OCV & ambient temp first:** Reads battery voltage (`A9`) and on-chip temperature *before* powering the ultrasonic sensor so winter load sag and MCU self-heating do not skew telemetry, then immediately turns off the `2.56 V` bandgap (`ADMUX = (1 << REFS0)`).
* **Analog Comparator off** (`ACSR = (1 << ACD)`) + **Digital Input Buffers disabled** on `A0–A5` and critically on `A9/VBAT` (`DIDR2 |= (1 << ADC12D)`) to stop mid-rail CMOS shoot-through + clean `SPCR.SPE`/`PRSPI` + `MISO` pull-up + `PRADC`/`ADEN` gating across all `1350` WDT sleep ticks.
* **Zero sensor phantom power & zero floating UTP:** `Serial1.end()`, `power_usart1_disable()`, `D0=INPUT` & unused `D1=OUTPUT LOW`, then `Pololu 2810` cuts sensor `VCC` (`<0.1 µA` off-state); once discharged, `enterDeepSleep()` clamps `D0=OUTPUT LOW` during 3-hour sleep (no external resistors or capacitors required).
* **Winter-safe `14 dBm` LoRa TX (`~65–85 mA` peak total on `PA_BOOST`)** reduces cold-weather Li-Po voltage sag vs `17–20 dBm` (`~100–130 mA`) while keeping `>55 dB` link margin (`-71 dBm` verified on PVC tripod), plus an **8-second hardware Watchdog** around blocking LoRa TX and **15-minute deep-sleep retry** if `LoRa.begin()` ever fails after a cold reset.

| Component / Mode | Current Draw | Notes |
| :--- | :---: | :--- |
| Feather 32u4 LDO (`AP2112K`) + `A9` `200 kΩ` divider + `MCP73831` | `~75–90 µA` | Hardware floor of unmodified Feather 32u4 |
| ATmega32u4 `PWR_DOWN` + 8 s WDT + factory `2.6 V` BOD (`0xCB`) + RFM95 sleep | `~25–30 µA` | ATmega32u4 BOD is fuse-controlled (`~20 µA`); USB/PLL/ACSR/ADMUX/DIDR2/SPI/D0 gated |
| `Pololu 2810` OFF (no external capacitors/resistors soldered) | `<1 µA` | `D5` driven `OUTPUT LOW` during sleep |
| Active sensing (`2 s @ 20 mA`) + LoRa TX (`0.29 s @ 75 mA`) / 3 h | `~6 µA` avg | Negligible vs. sleep floor (even constant timeouts stay `<15 µA`) |
| **Total Expected Average** | **`~110–150 µA`** | **`~15–21 months`** realistic life (`1900 mAh` winter/self-discharge derated; verify with bench meter in `mA` range!) |

---

## 3D Printing & Hardware BOM (Bambu Lab A1, 0 Supports)

Print in **white or light-grey PETG** on Bambu Lab A1 (**Split to Objects**, **0 supports**, `0.20 mm` layers [`0.16 mm` on `plate3_pvc_tripod` / `pvc_head` for crisp `M12×1.5` threads], `Aligned` seam, `5–6` wall loops, `6` top/bottom, `25–30%` **Gyroid** [never Grid], `Arachne`, flow `0.96–0.98`, outer wall `60–80 mm/s`, fan `30–40%` [`60–70%` overhangs], `245–255 °C` nozzle, `75–80 °C` Textured PEI bed, **`5 mm` Outer brim only**):
* **[`case_v2.scad`](case_v2.scad)** — 3 clean support-free plates calibrated for a **`75 cm × 54.1 mm`** concrete lid over a **`61 cm`** concrete chimney (`70 mm` brick rim shelf), resting uniformly on **4 identical `11.0 mm` PETG pads** (`lid_seat_height = 11.0` shared by `c_clamp_arm` + `3× chimney_rim_saddle` — no separate leveling C-skids!):
  * **`plate1_box` (`208 × 196 mm`):** `main_enclosure` + `enclosure_lid` + `sen0311_front_cup`.
  * **`plate2_canopy_c_arm` (`237 × 207 mm`):** snap-on `solar_shield` + streamlined **`5.0 mm` Cat5e UTP `c_clamp_arm`** (`6.2 × 9.0 mm` channel, `5.00 mm` snap clips, `115 mm` bottom leg exiting right beside Saddle A at `82–98 mm`, exact `11.0 mm` brick seat).
  * **`plate3_pvc_tripod` (`224 × 241 mm`, default render):** `3× chimney_rim_saddle` (`60×34×11 mm`, `30°` beveled tops, built-in `Y = 17 mm` spoke stop) + `1× pvc_tripod_hub` (`120°` 3-way hub) + `1× pvc_bottom_sensor_head` (`4.0°` tilt, pipe offset `-52 mm` behind rubber boot with **direct printed `M12×1.5` female thread** for an IP68 `KAB-08513` bottom gland — seals the PVC pipe & internal UTP splice dry against `100% RH / H2S`, mates with existing `sen0311_front_cup`). Uses **one `2 m` Castorama `AKS Zielonka RLM 20` / `RL 20` (`Ø20 mm`) PVC-U pipe** cut to **`2× 27.0 cm` plain spokes + `1× 26.0 cm` cable spoke (Spoke A — `~1 cm` shorter for the UTP curve behind Saddle A's exit port) + `1× 84.0 cm` vertical drop** (`57 kg` lid sits directly on the `3×` `11 mm` saddles + `c_clamp_arm` and slides off freely!).
* **[`gateway_case.scad`](gateway_case.scad)** — 1 mini plate (`both`, ~25 g, 0 screws) for the Heltec V3 beside your Mac Mini.
* **Fasteners & Sealing (`33` pieces total):**
  * Box, Lid, C-Clamp & Sensor Cup (`16` pcs): `4×` M3 inserts (`JUS-22039`), `4× M3×10`, `2× M5×16` pan-head + `2× M5` nuts (keyhole), `2× M5×25` + `2× M5` nuts (sensor cup) + `1×` IP68 `M12×1.5` gland (`KAB-08513`).
  * `120°` PVC Tripod (`plate3_pvc_tripod`, `17` pcs): `6× M5×25` + `6× M5` nuts (split pinch clamps on 3 saddles + 3 hub spokes), `2× M5×35` + `2× M5` nuts (anti-drop through-pins at top & bottom of `84 cm` vertical pipe), **`1×` IP68 `M12×1.5` gland (`KAB-08513`)** for bottom of `pvc_bottom_sensor_head` (no locknut needed), and **`~1.5 m` Cat5e UTP (`5.0 mm` OD)** extension (`SEN0311` Red→**Orange** `VOUT`, Black→**Brown** `GND`, White→**Green** `Feather RX`, Yellow→**Blue** unconnected; solder splice tucked dry inside vertical PVC pipe!).

---

## Final Pre-Deployment Checklist

1. **Solder & coat `DFR-15088` ProtoBoard** per [`implementation_plan.md`](implementation_plan.md) (Pololu slide switch permanently **`Off`**, no external capacitors/resistors required).
2. **Flash production firmware:** In [`pooping_node.ino`](firmware/pooping_node/pooping_node.ino), set `TEMP_OFFSET_C`, keep **`#define DEV_MODE 0`**, click **Upload**, and **single-tap `RESET`** right as compiling switches to `Uploading...` (re-enters the 8 s Caterina bootloader after USB sleep shutdown).
3. **Verify sleep current (30 s):** Measure battery `+` lead in **`mA` range** *(not `µA`, whose shunt resistance causes voltage drop during the `~65–85 mA` TX pulse)* 8 seconds after boot → confirm **`~0.11–0.16 mA`** (guarantees 15–21 months including winter).
4. **Mount PVC tripod & verify chimney reading:** Confirm `/api/pooping` reads true liquid depth with low `sample_spread_mm` (live-verified `1452 mm`, `0 mm` spread, `-71 dBm` RSSI) and update `./data/tanks.json` (`1720 / 220 mm`, hot-reloads automatically; remember Docker mounts `./data/tanks.json` in the repo root, not `backend/tanks.json`).
5. **Recharging (once every 12–18 months):** When Home Assistant fires `binary_sensor.pooping_septic_battery_low` (`≤ 15%` / `~3.68 V`), pop off the snap-on `solar_shield`, slide `main_enclosure` `8 mm` off its inline keyholes, undo the `4× M3×10` lid screws, and recharge over Micro-USB.

---

## Repository Map

| Path | Purpose |
| :--- | :--- |
| [`firmware/pooping_node/pooping_node.ino`](firmware/pooping_node/pooping_node.ino) | Feather 32u4 RFM95 node firmware (5-sample median, `NODE_ID`, `DEV_MODE 1/0`, 3h deep sleep) |
| [`firmware/pooping_gateway/pooping_gateway.ino`](firmware/pooping_gateway/pooping_gateway.ino) | Heltec WiFi LoRa 32 V3 USB-C gateway firmware (RadioLib v8 + live 0.96" OLED + RSSI/SNR) |
| [`backend/pooping_backend.py`](backend/pooping_backend.py) | FastAPI multi-tank REST API (hot-reloading `tanks.json`, liters, 1S Li-Po OCV curve, HA YAML generator) |
| [`backend/tanks.json`](backend/tanks.json) / [`tanks.example.json`](backend/tanks.example.json) | Production tank calibration (`1720 / 220 mm` on 84 cm PVC tripod, `10,000 L`) & 2-tank rainwater example |
| [`docker-compose.yml`](docker-compose.yml) / [`backend/Dockerfile`](backend/Dockerfile) | 1-command Docker Compose deployment (USB hot-plug safe, persistent `./data/` volume) |
| [`backend/install_backend.sh`](backend/install_backend.sh) | Alternative 1-click native Ubuntu `systemd` installer |
| [`homeassistant/configuration.yaml`](homeassistant/configuration.yaml) | Static REST sensor reference (11 sensors + 3 binary sensors) |
| [`homeassistant/dashboard_and_automations.yaml`](homeassistant/dashboard_and_automations.yaml) | Ready-to-paste Lovelace Dashboard card & mobile notification automations |
| [`case_v2.scad`](case_v2.scad) | **Production v2** 3-plate, 8-part, support-free PETG enclosure & concrete-isolated C-clamp (`75 cm × 54.1 mm` lid, 20 metal pieces) |
| [`gateway_case.scad`](gateway_case.scad) | Zero-screw snap-fit desktop dust enclosure for Heltec V3 (internal coax bay + SMA bulkhead + OLED window) |
| [`implementation_plan.md`](implementation_plan.md), [`DEV_SETUP.md`](DEV_SETUP.md) & [`NEXT_STEPS.md`](NEXT_STEPS.md) | Complete engineering spec, wiring tables, bench bring-up guide, and remaining deployment checklist |
