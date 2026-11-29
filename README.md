# PooPing — Autonomous LoRa Septic & Rainwater Tank Level Monitor

Battery-powered ultrasonic tank level sensor (`868.125 MHz` LoRa `SF7`) sending live telemetry directly to an **Ubuntu Server (Mac Mini)** via a **Heltec WiFi LoRa 32 V3** USB-C gateway, with **1-click backend deployment**, **hot-reloading multi-tank `tanks.json` configuration** (e.g. septic tank + rainwater plant-watering tank), and **auto-generated Home Assistant YAML**.

---

## System Overview

```text
[Tank Node(s): Feather 32u4 RFM95 + Pololu 2810 + SEN0311 + 2500mAh Li-Po]
        │  868.125 MHz LoRa (SF7, BW 125 kHz, CR 4/5, SyncWord 0x12, 14 dBm)
        │  Adaptive 8h → 4h → 2h deep sleep (~14–22 mos stock; ~2.3–3.5+ yrs w/ diode/fuse mod)
        ▼
[Indoor Gateway: Heltec WiFi LoRa 32 V3 (SX1262 + 0.96" OLED + ANT0004)]
        │  USB-C (9600 8N1 JSON + live RSSI/SNR + auto-RX recovery)
        ▼
[Ubuntu Server (Mac Mini): backend/pooping_backend.py + tanks.json]
        │  HTTP REST API (/api/pooping, /api/tanks/{id}, /api/homeassistant/package)
        ▼
[Home Assistant: Fill %, Liters, Remaining Space, Battery %, Signal, Alerts]
```

---

## Quick Start — 1-Click Backend Install (Ubuntu Server / Mac Mini)

Plug the flashed **Heltec WiFi LoRa 32 V3** ([pooping_gateway.ino](firmware/pooping_gateway/pooping_gateway.ino)) into your Mac Mini via USB-C and pull this repo.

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
4. **Optional Push Alerts:** See [`homeassistant/dashboard_and_automations.yaml`](homeassistant/dashboard_and_automations.yaml) for mobile alerts (`≥ 85%` full, rapid fill / leak, `≤ 15%` low battery, sensor cleaning needed, stale/offline).

---

## Configuring Tanks & Adding a 2nd Tank (e.g. Rainwater for Plants)

Edit **`./data/tanks.json`** (Docker Compose) or **`/opt/pooping/tanks.json`** (native `systemd`) anytime — **changes hot-reloads automatically** with zero restart (fill %, liters, and remaining space update on the next API call):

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

## Telemetry Reference: Statuses, Signal Quality & Sensor Health

### 1. Firmware Quality Code (`q`) → `signal_quality`

| Firmware `q` | Firmware `d` | Backend `signal_quality` | Meaning |
| :-: | :-: | :--- | :--- |
| **`0`** | `120..4499` mm | `ok` | Clean 3-frame median with spread `≤ 80 mm` (`MAX_SPREAD_MM`). |
| **`1`** | `120..4499` mm | `noisy_spread` | Valid echoes received, but max–min spread across the 3-frame burst exceeded `80 mm` (turbulence, foam, or condensation jitter). |
| **`2`** | `-2` | `close_fouling` | Median echo `< 120 mm` (`MIN_VALID_DIST_MM`) — droplet or spiderweb directly on the ultrasonic eyes (rejected so it never fakes `100% FULL`). |
| **`3`** | `-1` | `timeout` | Zero valid UART frames received from `SEN0311` across both bursts (sensor blinded by frost/foam/condensation, disconnected, or loose wire). |
| **`4`** | `-1` | `low_battery_hibernate` | Resting battery voltage dropped below **`3.42 V`** for 2 consecutive wakes — node skipped ultrasonic sensing and entered `24 h` hibernation to protect the Li-Po cell. |

### 2. Backend `status` (`sensor.pooping_septic_status`)

| `status` value | Source / Precedence | Meaning & Behavior |
| :--- | :--- | :--- |
| **`ok`** | Packet (`q = 0`) | Clean reading accepted; `distance_mm`, `fill_percent`, and volumes updated. |
| **`ok_noisy`** | Packet (`q = 1`) | Reading accepted, but acoustic spread was `> 80 mm` and jump wasn't suspicious. Increments `consecutive_errors`. |
| **`suspect_spike`** | Backend filter | Sudden upward level jump (`> 550 mm` when clean, or `> 120 mm` when noisy) held for 1 cycle (`pending_spike_mm`) until confirmed by the next wake. Preserves last good `distance_mm`. |
| **`close_fouling`** | Packet (`q = 2`) | Echo `< 120 mm` (droplet/cobweb on eyes). Preserves last good `distance_mm` and increments `consecutive_errors`. |
| **`sensor_error`** | Packet (`q = 3` or invalid `d`) | Ultrasonic timeout or invalid distance payload. Preserves last good `distance_mm` and increments `consecutive_errors`. |
| **`low_battery_hibernate`** | Packet (`q = 4`) | Node conserving battery in `24 h` sleep (`< 3.42 V`). Preserves last good `distance_mm` and does **not** increment `consecutive_errors`. |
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
| **`degraded`** | `1–2` consecutive `close_fouling` (`q = 2`) or `sensor_error` (`q = 3`) cycles. |
| **`needs_cleaning`** | **`≥ 3` consecutive** error, fouling, noisy, or spike cycles (`fouling_alert_cycles`). Flips `binary_sensor.pooping_septic_sensor_cleaning_needed` to **`on`**. |

---

## Power Management & Battery Life (`2500 mAh` Li-Po)

[`firmware/pooping_node/pooping_node.ino`](firmware/pooping_node/pooping_node.ino) (`DEV_MODE 0`) implements **adaptive `8h → 4h → 2h` deep sleep** (`8 h` when `<70%` full, `4 h` at `70–83%`, `2 h` at `≥83%` / rapid rise / anomaly, plus **`24 h` low-battery hibernate** below `3.42 V` so the Li-Po never hits `2.4 V` PCM cutoff) alongside full silicon-level shutdown:
* **`VBUS`-gated USB shutdown:** Checks `USBSTA & (1 << VBUS)` at boot — skips the `5 s` upload window immediately on battery power (`0 ms` LED/PLL waste, zero end-of-life brownout boot-loop) and shuts down `UDCON`, `UDIEN`, `USBINT`, `FRZCLK`, `PLLCSR`/`PLLFRQ`, `USBCON` (`USBE`/`OTGPADE`/`VBUSTE`), `UHWCON` (`UVREGE`), and `PRUSB`.
* **`<12 ms` scoped 16× oversampled ADC & resting OCV:** Enables `ADC` solely during `readTelemetryAdc()` *before* powering the ultrasonic sensor (averaging 16 readings to `3`-decimal `mV` resolution), transmits a monotonic `wake_count` (`"c"`) so the backend immediately spots brownout reboots and tracks live `battery_mv_per_day`, then shuts off the `2.56 V` bandgap (`ADMUX = (1 << REFS0)`) and gates `ADEN`/`PRADC`.
* **Zero shoot-through & zero floating pins:** Disables `ACSR` (`ACD=1`) and Schmitt triggers (`DIDR0=0xFF`, `DIDR1.AIN0D`, `DIDR2` `ADC8D..ADC13D` incl. mid-rail `A9/VBAT`), drives `PB0/SS` `LOW`, pulls up unused GPIOs, holds `RFM95_RST` firmly `OUTPUT HIGH` (`3.3 V = RFM95 VDD → 0.0 µA`, never floating in frost), and commands `LoRa.sleep()` even on cold-boot init retries (preventing `1.6 mA` `SX1276` `STDBY` drain).
* **Low-power 3-frame ranging & zero phantom power:** Sleeps in `LowPower.powerDown(SLEEP_500MS)` while `SEN0311` boots, idles CPU (`SLEEP_MODE_IDLE`) between `9600 bps` UART bytes across a 3-frame processed burst (`~1.2 s` total), cuts `Pololu 2810` `VOUT`, and clamps `D0=OUTPUT LOW` during sleep.
* **Winter-safe `SF7` @ `14 dBm` LoRa TX (`~110 ms` ToA vs `329 ms` at `SF9`):** Cuts TX pulse duration `3×` while keeping `>50 dB` link margin (`-71 dBm` verified on PVC tripod vs `-123 dBm` `SF7` sensitivity), sharply reducing cold Li-Po polarization sag.

| Component / Mode | Current Draw | Notes |
| :--- | :---: | :--- |
| Feather `AP2112K` (`~55 µA`) + `A9` `200 kΩ` divider (`~20 µA`) + Li-Po PCM (`~4 µA`) | `~80–95 µA` | Constant base hardware quiescent floor |
| Feather `D1` (`MBR120VLSFT1G`) reverse leakage into `VBUS` (`100 kΩ` `R1`) | `~15–40 µA` (`20 °C`)<br>`~150–400 µA` (`45–50 °C`) | Exponential Schottky thermal reverse leak in summer sun *(swapping `D1` for `BAS16` drops this to `<0.1 µA`!)* |
| ATmega32u4 `PWR_DOWN` + 8 s WDT + `2.6 V` BOD (`0xCB`) + RFM95 sleep | `~25 µA` | Drops to `~4.8 µA` if BOD fuse disabled (`efuse=0xFF`) |
| `Pololu 2810` OFF + `SEN0311` unpowered | `<0.2 µA` | `D5` & `D0` driven `OUTPUT LOW` during sleep |
| Active 3-frame sense (`1.2 s @ ~11 mA`) + `SF7` TX (`0.11 s @ 75 mA`) / `8 h` | `~0.8 µA` avg | `<1%` of sleep floor (`~3.0 µA` avg at `2 h` high-fill rate) |
| **Total 4-Season Average (Stock Feather)** | **`~140–200 µA`** | **`~14–22 months`** (`2125 mAh` to `15%` alert + `3%/yr` self-discharge) |
| **Total w/ Optional `D1` (`BAS16`) + `1 MΩ` Divider + `BOD OFF`** | **`~69–108 µA`** | **`~27–42+ months` (`2.3–3.5+ years`)** |

### Cold-Weather Voltage Drop vs. Real Leak & Drop-In Battery Upgrades (`case_v2.scad`)

Moving a freshly USB-flashed Li-Po from `+22 °C` indoors to sub-zero outdoors (`-1 °C`) naturally drops reported `battery_v` by `~25–40 mV` over the first night due to post-USB surface relaxation and cold impedance — check `battery_mv_per_day` in `/api/pooping` over `24–48 h` at steady outdoor temperature (`< 3 mV/day` = healthy, zero leak).

If you want effortless **`2–4+ year`** winter headroom inside the **exact already-printed `case_v2.scad` enclosure** (`92 × 56 × 15.5 mm` under-PCB floor tray, `28.4 mm` headroom above PCB):

| Drop-In Battery Option | Fit in `case_v2.scad` | Cold Rating | Autonomy (Stock Feather) | Notes |
| :--- | :--- | :---: | :---: | :--- |
| **`Akyga AKY0156` (`2,500 mAh`, current)** | Under-PCB tray (`85×50×4.7 mm`) | `-10 °C` | `~14–21 mos` from `100%` | Must start at `100%` (`4.20 V`) for comfortable `1 yr+` margin |
| **`LP105085` `5,000 mAh` 1S Li-Po** | **Exact under-PCB tray (`85×50×10 mm`)** | `-10 to -20 °C` | **`~2.3–3.3 years`** | Easiest `2×` plug-and-play swap; zero CAD/code/charger changes |
| **`Molicel INR18650-M35A` (`3,500 mAh`) + `1S` PCM** | Above PCB (`Ø18.5×67 mm`) | **`-40 °C`** | **`~1.7–2.4 years`** | Best sub-zero rechargeable (`10×` lower cold impedance) |
| **`Fanso / Saft ER26500M` (`6,500 mAh` `3.6 V Li-SOCl2`)** | Above PCB (`Ø26.2×50 mm`) | **`-55 °C`** | **`~4.0 years`** | Non-rechargeable; **requires** series `1N5819` USB charge-blocking diode |

---

## 3D Printing & Hardware BOM (Bambu Lab A1, 0 Supports)

Print in **white or light-grey PETG** on Bambu Lab A1 (**Split to Objects**, **0 supports**, `0.20 mm` layers [`0.16 mm` on `plate3_pvc_tripod` / `pvc_head` for crisp `M12×1.5` threads], `Aligned` seam, `5–6` wall loops, `6` top/bottom, `25–30%` **Gyroid** [never Grid], `Arachne`, flow `0.96–0.98`, outer wall `60–80 mm/s`, fan `30–40%` [`60–70%` overhangs], `245–255 °C` nozzle, `75–80 °C` Textured PEI bed, **`5 mm` Outer brim only**):
* **[`case_v2.scad`](case_v2.scad)** — 3 clean support-free plates calibrated for a **`75 cm × 54.1 mm`** concrete lid over a **`61 cm`** concrete chimney (`70 mm` brick rim shelf), resting uniformly on **4 identical `11.0 mm` PETG pads** (`lid_seat_height = 11.0` shared by `c_clamp_arm` + `3× chimney_rim_saddle`):
  * **`plate1_box` (`208 × 196 mm`):** `main_enclosure` + `enclosure_lid` + `sen0311_front_cup`.
  * **`plate2_canopy_c_arm` (`237 × 207 mm`):** snap-on `solar_shield` + streamlined **`5.0 mm` Cat5e UTP `c_clamp_arm`** (`6.2 × 9.0 mm` channel, `5.00 mm` snap clips, `115 mm` bottom leg exiting right beside Saddle A at `82–98 mm`, exact `11.0 mm` brick seat).
  * **`plate3_pvc_tripod` (`224 × 241 mm`, default render):** `3× chimney_rim_saddle` (`60×34×11 mm`, `30°` beveled tops, built-in `Y = 17 mm` spoke stop) + `1× pvc_tripod_hub` (`120°` 3-way hub) + `1× pvc_bottom_sensor_head` (`4.0°` tilt, pipe offset `-52 mm` behind rubber boot with **direct printed `M12×1.5` female thread** for an IP68 `KAB-08513` bottom gland — seals the PVC pipe & internal UTP splice dry against `100% RH / H2S`, mates with `sen0311_front_cup`). Uses **one `2 m` Castorama `AKS Zielonka RLM 20` / `RL 20` (`Ø20 mm`) PVC-U pipe** cut to **`2× 27.0 cm` plain spokes + `1× 26.0 cm` cable spoke (Spoke A — `~1 cm` shorter for the UTP curve behind Saddle A's exit port) + `1× 84.0 cm` vertical drop** (`57 kg` lid sits directly on the `3×` `11 mm` saddles + `c_clamp_arm` and slides off freely!).
* **[`gateway_case.scad`](gateway_case.scad)** — 1 mini plate (`both`, ~25 g, 0 screws) for the Heltec V3 beside your Mac Mini.
* **Fasteners & Sealing (`33` pieces total):**
  * Box, Lid, C-Clamp & Sensor Cup (`16` pcs): `4×` M3 inserts (`JUS-22039`), `4× M3×10`, `2× M5×16` pan-head + `2× M5` nuts (keyhole), `2× M5×25` + `2× M5` nuts (sensor cup) + `1×` IP68 `M12×1.5` gland (`KAB-08513`).
  * `120°` PVC Tripod (`plate3_pvc_tripod`, `17` pcs): `6× M5×25` + `6× M5` nuts (split pinch clamps on 3 saddles + 3 hub spokes), `2× M5×35` + `2× M5` nuts (anti-drop through-pins at top & bottom of `84 cm` vertical pipe), **`1×` IP68 `M12×1.5` gland (`KAB-08513`)** for bottom of `pvc_bottom_sensor_head` (no locknut needed), and **`~1.5 m` Cat5e UTP (`5.0 mm` OD)** extension (`SEN0311` Red→**Orange** `VOUT`, Black→**Brown** `GND`, White→**Green** `Feather RX`, Yellow→**Blue** unconnected; solder splice tucked dry inside vertical PVC pipe!).

---

## Final Pre-Deployment Checklist

1. **Solder, IPA-clean & conformal-coat `DFR-15088` ProtoBoard** per [`implementation_plan.md`](implementation_plan.md) (Pololu slide switch permanently **`Off`**; scrub solder flux off `BAT`/`A9` pads with `99% IPA` before `Plastik 70` coating so humid air cannot create microamp leakage paths).
2. **Flash both node & gateway (`SF7`):**
   * Flash [`pooping_gateway.ino`](firmware/pooping_gateway/pooping_gateway.ino) to the **Heltec V3** (`868.125 MHz, SF7`).
   * In [`pooping_node.ino`](firmware/pooping_node/pooping_node.ino), verify `TEMP_OFFSET_C` and `#define DEV_MODE 0`, click **Upload**, and **single-tap `RESET`** right as compiling switches to `Uploading...` (re-enters the 8 s Caterina bootloader).
3. **Verify sleep current (15 s):** Unplug Micro-USB and measure battery `+` lead in **`mA` range** *(never `µA`, whose shunt resistance browns out the Feather during TX)* → on battery-only boot (`VBUS=0`), it reads & transmits immediately in `~1.5 s` and settles at **`~0.11–0.16 mA`** at `20 °C`.
4. **Mount PVC tripod & verify chimney reading:** Confirm `/api/pooping` reads true liquid depth with low `sample_spread_mm` and `"next_wake_hours": 8` (or `4`/`2`).
5. **Recharging:** When Home Assistant fires `binary_sensor.pooping_septic_battery_low` (`≤ 15%` / `~3.68 V`), pop off `solar_shield`, slide `main_enclosure` `8 mm` off its keyholes, undo `4× M3×10` lid screws, and recharge over Micro-USB.

---

## Repository Map

| Path | Purpose |
| :--- | :--- |
| [`firmware/pooping_node/pooping_node.ino`](firmware/pooping_node/pooping_node.ino) | Feather 32u4 RFM95 node firmware (`SF7`, 3-frame median, adaptive `8h/4h/2h` + `24h` hibernate sleep) |
| [`firmware/pooping_gateway/pooping_gateway.ino`](firmware/pooping_gateway/pooping_gateway.ino) | Heltec WiFi LoRa 32 V3 USB-C gateway firmware (`SF7`, RadioLib v8 + OLED + boot/RX auto-recovery) |
| [`backend/pooping_backend.py`](backend/pooping_backend.py) | FastAPI multi-tank REST API (hot-reloading `tanks.json`, dynamic staleness, 1S Li-Po OCV, HA YAML generator) |
| [`backend/tanks.json`](backend/tanks.json) / [`tanks.example.json`](backend/tanks.example.json) | Production tank calibration (`1720 / 220 mm` on 84 cm PVC tripod, `10,000 L`) & 2-tank rainwater example |
| [`docker-compose.yml`](docker-compose.yml) / [`backend/Dockerfile`](backend/Dockerfile) | 1-command Docker Compose deployment (USB hot-plug safe, persistent `./data/` volume) |
| [`backend/install_backend.sh`](backend/install_backend.sh) / [`pooping.service`](backend/pooping.service) | Alternative 1-click native Ubuntu `systemd` installer & unit template |
| [`homeassistant/configuration.yaml`](homeassistant/configuration.yaml) | Static REST sensor reference (11 sensors + 4 binary sensors) |
| [`homeassistant/pooping_dashboard.yaml`](homeassistant/pooping_dashboard.yaml) / [`pooping_tab_card.yaml`](homeassistant/pooping_tab_card.yaml) | Standalone Lovelace dashboard & single-tab card |
| [`homeassistant/dashboard_and_automations.yaml`](homeassistant/dashboard_and_automations.yaml) | Mobile push notification automations (`≥85%`, rapid fill, low battery, cleaning, stale) |
| [`case_v2.scad`](case_v2.scad) | **Production v2** 3-plate support-free PETG enclosure, concrete-isolated C-clamp & `120°` PVC tripod (`33` hardware pcs) |
| [`gateway_case.scad`](gateway_case.scad) | Zero-screw snap-fit desktop dust enclosure for Heltec V3 (internal coax bay + SMA bulkhead + OLED window) |
| [`implementation_plan.md`](implementation_plan.md) & [`DEV_SETUP.md`](DEV_SETUP.md) | Complete engineering spec, wiring tables, and bench bring-up guide |
