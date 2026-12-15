<div align="center">

<a href="https://szysz3.github.io/poo-ping/">
  <img src="docs/assets/hero-banner.svg" alt="PooPing — Autonomous LoRa Septic & Rainwater Tank Level Monitor" width="100%" />
</a>

<br />

<p>
  <a href="https://szysz3.github.io/poo-ping/"><img src="https://img.shields.io/badge/Interactive_Landing_Page-Live_Simulator-10b981?style=for-the-badge&logo=githubpages&logoColor=white" alt="Interactive Project Page" /></a>
  <img src="https://img.shields.io/badge/LoRa-868.125_MHz_SF7-22d3ee?style=for-the-badge&logo=radio&logoColor=0b1118" alt="868.125 MHz LoRa SF7" />
  <img src="https://img.shields.io/badge/Deep_Sleep-~100_µA_(14–42_mo)-34d399?style=for-the-badge" alt="100 uA Deep Sleep" />
  <img src="https://img.shields.io/badge/Home_Assistant-Auto_YAML-18bcf2?style=for-the-badge&logo=homeassistant&logoColor=white" alt="Home Assistant Ready" />
  <img src="https://img.shields.io/badge/OpenSCAD-14_Zero--Support_STLs-f59e0b?style=for-the-badge&logo=openscad&logoColor=0b1118" alt="14 Zero-Support OpenSCAD STLs" />
  <img src="https://img.shields.io/badge/Docker-1--Click_Deploy-2496ed?style=for-the-badge&logo=docker&logoColor=white" alt="Docker Compose Ready" />
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-GPL--3.0_Copyleft-a78bfa?style=for-the-badge" alt="GNU GPL-3.0 License" /></a>
</p>

<h3>Stop lifting a 57 kg concrete lid to check your septic or rainwater tank.</h3>

<p>
  <strong>Battery-powered ultrasonic telemetry</strong> engineered for <code>-20 °C</code> winters and <code>100% RH</code> condensing vaults — streaming over <code>868.125 MHz</code> LoRa to a USB-C <strong>Heltec V3</strong> gateway, a hot-reloading multi-tank <strong>FastAPI Docker</strong> backend, and <strong>auto-generated Home Assistant</strong> dashboards.
</p>

<p>
  <a href="#quick-start--1-click-backend-install"><strong>Quick Start</strong></a> ·
  <a href="#2-minute-home-assistant-setup"><strong>Home Assistant</strong></a> ·
  <a href="#4-season-engineering-showcase"><strong>Blueprints</strong></a> ·
  <a href="#power-management--battery-life-2500-mah-li-po"><strong>Power Budget</strong></a> ·
  <a href="#3d-printing--hardware-bom-bambu-lab-a1-0-supports"><strong>3D CAD &amp; BOM</strong></a> ·
  <a href="DEV_SETUP.md"><strong>10-Step Bring-Up Guide</strong></a>
</p>

</div>

---

## Why PooPing?

Most DIY tank sensors die in their first winter from breadboard oxidation, concrete-lid condensation dripping onto the ultrasonic eyes, or unexpected multi-milliamp sleep leaks. **PooPing v4.1** solves every one of them:

| Highlight | Real-World Engineering |
| :--- | :--- |
| **~100 µA Silicon Deep Sleep** | `VBUS`-gated USB/PLL/regulator shutdown, `<12 ms` 16× oversampled OCV, adaptive `8h → 4h → 2h` sleep + cold-aware `3.32 V` hibernation (**`14–22 mos`** stock; **`2.3–4+ yrs`** with drop-in battery or diode mod). |
| **Zero-False-Alarm Acoustic Filtering** | 3-frame median + spread check, `<120 mm` droplet rejection (`q=2`), **wet-eye fault isolation (`q=5 acoustic_blind`)** that proves cable/MCU health separately from `q=3 timeout`, and 2-wake spike confirmation. |
| **4-Season Isothermal Vault (`-20 °C`)** | `50 mm` closed-cell XPS thermal baffle held on a single PETG pipe flange cuts concrete-lid heat loss by ~90%, paired with the anti-capillary **v4 proud-horn cup** (`1.2 mm` proud tips + `+3.2 mm` drip eave). |
| **Fits Irregular Brick Chimneys** | **v4.1 1-piece bolted `360°` rim ring** (`9× 40°` PETG arcs, `0` supports, `0` zip-ties) with `3×` radial `M5×35` brick-centering jacking bolts fits uneven `56.5–62 cm` chimneys while the `57 kg` lid slides off freely. |
| **30-Second Tank-Side Service** | `Plastik 70`-coated `DFR-15088` ProtoBoard with **`3×` flat-mounted `Wago 221-413`** quick-disconnects — flip 3 levers with one finger and carry the electronics box indoors to charge while the sensor stays in the tank. |
| **Multi-Tank & 2-Min Home Assistant** | One Heltec V3 USB-C gateway serves multiple tanks (e.g. `septic` + `rainwater`). Edit `tanks.json` live with zero restart and fetch `/api/homeassistant/package` for instant entities & alerts. |

---

## System Architecture

```mermaid
flowchart LR
    subgraph TANK["Outdoor Tank Node(s) — -20 °C Rated"]
        N["Feather 32u4 RFM95<br/>Pololu 2810 + SEN0311<br/>2500–5000 mAh Li-Po"]
    end

    subgraph GW["Indoor USB-C Gateway"]
        H["Heltec WiFi LoRa 32 V3<br/>SX1262 + 0.96″ OLED<br/>Auto-RX Watchdog"]
    end

    subgraph SRV["Linux Host (Docker / systemd)"]
        B["FastAPI Backend<br/>pooping_backend.py<br/>Hot-Reload tanks.json"]
    end

    subgraph HA["Home Assistant"]
        D["Gauge, 7-Day Graphs,<br/>OLS mV/day Diagnostics,<br/>Push Alerts"]
    end

    N -- "868.125 MHz LoRa SF7<br/>110 ms ToA · 14 dBm (-71 dBm RSSI)<br/>Adaptive 8h → 4h → 2h sleep" --> H
    H -- "USB-C 9600 8N1 JSON<br/>+ Live RSSI & SNR" --> B
    B -- "REST API (/api/pooping)<br/>+ Auto YAML Package" --> D
```

---

## 4-Season Engineering Showcase

> Explore all 9 interactive high-res blueprints and the live tank telemetry simulator on the **[Interactive PooPing Landing Page](https://szysz3.github.io/poo-ping/)**.

<table>
  <tr>
    <td width="50%" valign="top">
      <a href="docs/images/01_chimney_before_after.jpg"><img src="docs/images/01_chimney_before_after.jpg" alt="4-Season Chimney Architecture Before and After" /></a>
      <br /><strong>4-Season Chimney Hardening:</strong> Eliminates concrete-lid rainout with the bolted wind-seal ring, 50 mm XPS thermal baffle (~90% less heat loss), and warm isothermal vault.
    </td>
    <td width="50%" valign="top">
      <a href="docs/images/02_sensor_cup_v4.jpg"><img src="docs/images/02_sensor_cup_v4.jpg" alt="Old v3 vs New v4 Proud-Horn Sensor Cup" /></a>
      <br /><strong>Anti-Capillary v4 Proud-Horn Cup:</strong> Drops base height to <code>5.2 mm</code> so aluminum piezo tips sit <code>1.2 mm</code> proud with <code>45°</code> self-draining bevels and a <code>+3.2 mm</code> drip eave.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <a href="docs/images/05_bolted_ring_assembly.jpg"><img src="docs/images/05_bolted_ring_assembly.jpg" alt="1-Piece Bolted 360 Degree Ring and C-Clamp Gate" /></a>
      <br /><strong>v4.1 Bolted 360° Ring &amp; C-Clamp Gate:</strong> Nine <code>40°</code> arcs bolt into one rigid <code>Ø680 mm</code> wheel with an unbroken <code>0°</code> gate arch and <code>3×</code> radial brick-centering bolts.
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
2. **Add the Dashboard (Gauge + Telemetry + 7-Day Fill & Battery Graphs):**
   * **Single tab inside an existing multi-tab dashboard (safe — never touches other tabs):** copy [`homeassistant/pooping_tab_card.yaml`](homeassistant/pooping_tab_card.yaml) (`pbcopy < homeassistant/pooping_tab_card.yaml`) → open your tab → **Edit → `+ Add Card` → `Manual`** → paste & **Save**.
   * **Standalone sidebar dashboard:** create a blank `PooPing` dashboard under *Settings → Dashboards* → **Edit → `⋮` → Raw configuration editor** → paste [`homeassistant/pooping_dashboard.yaml`](homeassistant/pooping_dashboard.yaml) & **Save**.
3. **2-Decimal Battery Voltage (`4.07 V`):** Home Assistant defaults `device_class: voltage` to whole numbers (`4 V`). Click **`Battery Voltage`** on your dashboard → **⚙️ (Gear)** → **Display precision → `4.07`** → **Update**.
4. **Optional Push Alerts:** See [`homeassistant/dashboard_and_automations.yaml`](homeassistant/dashboard_and_automations.yaml) for mobile alerts (`≥ 85%` full, rapid fill / leak, `≤ 15%` low battery, sensor cleaning needed, stale/offline).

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

## Power Management & Battery Life (`2500 mAh` Li-Po)

[`firmware/pooping_node/pooping_node.ino`](firmware/pooping_node/pooping_node.ino) (`DEV_MODE 0`) implements **adaptive `8h → 4h → 2h` deep sleep** (`8 h` when `<70%` full, `4 h` at `70–83%`, `2 h` at `≥83%` / rapid rise / anomaly, plus **`24 h` low-battery hibernate** below `3.42 V` [`3.32 V` below `0 °C` to prevent false winter-ESR hibernation] so the Li-Po never hits `2.4 V` PCM cutoff), **`8 s` hardware WDT** guarding both sensor bursts and LoRa TX, alongside full silicon-level shutdown:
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

### Cold-Weather Voltage Drop, `MCP73831` Hardware Leak Fix & Drop-In Battery Upgrades

* **Normal cold relaxation:** Moving a freshly charged Li-Po from `+22 °C` indoors to sub-zero outdoors (`-4 °C`) naturally drops `battery_v` by `~25–40 mV` over the first night. Check `battery_mv_per_day` over `24–48 h` at steady outdoor temperature (`< 3 mV/day` = healthy, zero leak).
* **Verified `MCP73831` hardware leak fix (live node):** A damaged onboard `MCP73831` Li-Po charger IC (upper 5-pin `SOT-23-5` left of `RST`) back-feeds `~3.8 V` onto `USB` and draws `~4.9 mA` even with `EN` shorted to `GND`. Desoldering the faulty `MCP73831` dropped sleep current immediately from **`4.9 mA` → `0.10 mA`** (verified `3.996 V → 3.996 V`, `0.000 V` overnight drop at `-4 °C → -2 °C`). **Note:** with `MCP73831` removed, Micro-USB still flashes/powers the Feather normally, but **does not charge the Li-Po** — unplug the JST battery and recharge externally at `4.20 V` CC/CV (`0.5–1.0 A` limit; see [`DEV_SETUP.md`](DEV_SETUP.md#step-8-sleep-current-fault-isolation-mcp73831-leak-test--external-li-po-charging)).

If you want effortless **`2–4+ year`** winter headroom inside the **exact already-printed `case_v2.scad` / `case_v3.scad` enclosure** (`92 × 56 × 15.5 mm` under-PCB floor tray, `28.4 mm` headroom above PCB):

| Drop-In Battery Option | Fit in `case_v3.scad` | Cold Rating | Autonomy (Stock Feather) | Notes |
| :--- | :--- | :---: | :---: | :--- |
| **`Akyga AKY0156` (`2,500 mAh`, current)** | Under-PCB tray (`85×50×4.7 mm`) | `-10 °C` | `~14–21 mos` from `100%` | Must start at `100%` (`4.20 V`) for comfortable `1 yr+` margin |
| **`LP105085` `5,000 mAh` 1S Li-Po** | **Exact under-PCB tray (`85×50×10 mm`)** | `-10 to -20 °C` | **`~2.3–3.3 years`** | Easiest `2×` plug-and-play swap; zero CAD/code/charger changes |
| **`Molicel INR18650-M35A` (`3,500 mAh`) + `1S` PCM** | Above PCB (`Ø18.5×67 mm`) | **`-40 °C`** | **`~1.7–2.4 years`** | Best sub-zero rechargeable (`10×` lower cold impedance) |
| **`Fanso / Saft ER26500M` (`6,500 mAh` `3.6 V Li-SOCl2`)** | Above PCB (`Ø26.2×50 mm`) | **`-55 °C`** | **`~4.0 years`** | Non-rechargeable; **requires** series `1N5819` USB charge-blocking diode |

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
| `battery_mv_per_day` | Backend OLS slope | Rolling linear-regression battery drain rate (`mV/day`, populated after ≥ 3 wakes spanning ≥ 6 h). `< 3 mV/day` at steady temp = zero hardware leak. |
| `enclosure_temp_c` | Firmware `t` | Internal ATmega32u4 die temperature (`°C`, calibrated via `TEMP_OFFSET_C`). |
| `sample_spread_mm` | Firmware `s` | Max − min ultrasonic spread (`mm`) across the 3-frame burst (`null` on timeout/fouling). |
| `rssi_dbm`, `snr_db` | Heltec V3 gateway | Received `868.125 MHz` LoRa signal strength (`dBm`) & signal-to-noise ratio (`dB`). |
| `level_change_mm`, `rapid_fill_alert`, `pending_spike_mm` | Backend filter | Delta vs previous accepted reading, rapid-inflow alert flag (`≥ 120 mm`), and unconfirmed jump held for 1-cycle confirmation. |
| `wake_count`, `unexpected_reboots` | Firmware `c` / Backend | Monotonic boot-session wake counter; if `c` resets to `1` unexpectedly, `unexpected_reboots` increments (spots brownouts or manual resets). |
| `next_wake_hours`, `stale_after_seconds` | Firmware `n` / Backend | Node's scheduled next deep sleep (`8` / `4` / `2` / `24 h`) and dynamic staleness deadline (`2.4×` `next_wake_hours`). |
| `gateway_ok`, `serial_error` | Backend serial thread | Live USB-C connection state to the Heltec V3 gateway (`false` + error string if unplugged). |

</details>

---

## 3D Printing & Hardware BOM (Bambu Lab A1, 0 Supports)

Generate all **14 individual binary STLs** locally in one command using Docker OpenSCAD (`stl/` is gitignored to keep the repo lightweight):
```bash
./export_stl.sh            # Exports all 14 individual production STLs into ./stl/
```

Print in **white or light-grey PETG** (**1 model → 1 STL file**, arrange/duplicate freely in your slicer, **0 supports**, `0.20 mm` layers [`0.16 mm` on `case_v3_pvc_head.stl` for crisp `M12×1.5` threads], `Aligned` seam, `4–5` wall loops, `6` top/bottom, `25–30%` **Gyroid** [never Grid], `Arachne`, flow `0.96–0.98`, outer wall `60–80 mm/s`, fan `30–40%` [`60–70%` overhangs], `245–255 °C` nozzle, `75–80 °C` Textured PEI bed, **`5 mm` Outer brim only**):

* **Base Node & PVC Tripod ([`case_v3.scad`](case_v3.scad) — 6 individual STLs):** calibrated for a **`75 cm × 54.1 mm`** concrete lid over an **irregular `58–60 cm` brick chimney** (`75–85 mm` brick rim shelf, `11.0 mm` uniform lid seat height):
  * `stl/case_v3_enclosure.stl` (`1×`) + `stl/case_v3_lid.stl` (`1×`) — outdoor electronics housing
  * `stl/case_v3_shield.stl` (`1×`) + `stl/case_v3_c_arm.stl` (`1×`) — snap-on solar canopy + `5.0 mm` Cat5e UTP lid-mounted C-clamp arm
  * `stl/case_v3_pvc_hub.stl` (`1×`) + `stl/case_v3_pvc_head.stl` (`1×`) — `120°` 3-way PVC hub + bottom `4.0°` sensor head with direct printed `M12×1.5` female thread for a standard IP68 `M12×1.5` bottom gland. Uses **one `2 m` `Ø20 mm` PVC-U electrical conduit pipe** cut to **`2× 24.7 cm` plain spokes + `1× 24.0–24.5 cm` cable spoke (Spoke A) + `1× 84.0 cm` vertical drop** (`57 kg` lid slides off freely!).
* **v4.1 Universal Regulated 1-Piece Bolted `360°` Rim Ring + Integrated Saddles ([`case_v4_ring.scad`](case_v4_ring.scad) — 4 individual STLs via `./export_stl.sh ring`, `0` supports):** built for irregular **`56.5–62 cm` brick chimneys** with an undersized **`Ø560 mm` inner drop skirt**, a full-height closed **`10.4 mm` sandwich `Ø680 mm` outer wind-seal flange** (`40–50 mm` brick overlap all `360°`, `0.6 mm` relief below the `11.0 mm` saddle feet), **`3×` radial `M5×35` brick-wall centering screws** (1 per Saddle-Arc at `120°` via top-dropped trapped `M5` nut slots), and **`9× 40°` bolted arcs** (`9× M5×16` bolts + captive hex nuts + flat `Z = 0` shear keys):
  * `stl/case_v4_ring_saddle_arc_a.stl` (`1×`, `40°` w/ cable exit + regulator), `stl/case_v4_ring_saddle_arc_plain.stl` (`2×`, `160°` & `280°` + regulators), `stl/case_v4_ring_gate_arc.stl` (`1×`, `0°` arched `46 mm` C-clamp gate), `stl/case_v4_ring_plain_arc.stl` (`5×`, closed `10.4 mm` sandwich plain arcs).
* **v4 Sensor & XPS Upgrades ([`case_v4_upgrades.scad`](case_v4_upgrades.scad) — 2 individual STLs via `./export_stl.sh upgrades`, `0` supports, `~75 g` PETG — assembly & cutaways in [`DEV_SETUP.md` Step 10](DEV_SETUP.md#step-10-installing-the-v4-4-season-upgrades-case_v4_upgradesscad--50-mm-xps-disc)):**
  * `stl/case_v4_upgrades_sensor_cup_v4.stl` (`1×`, `5.2 mm` base → `1.2 mm` proud piezo tips, `45°` bevels, `+3.2 mm` top drip-breaker eave, zero `0.425 mm` capillary ring; reuses existing `2× M5×25`) + `stl/case_v4_upgrades_xps_flange.stl` (`1×`, `Ø96 mm` pipe collar at `Z = -14 cm` holding a simple 2-cut **`Ø555–560 × 50 mm`** closed-cell XPS disc right below `pvc_tripod_hub`).
* **Indoor Gateway ([`gateway_case.scad`](gateway_case.scad) — 2 individual STLs via `./export_stl.sh gateway`, ~25 g, 0 screws):** `stl/gateway_case_base.stl` (`1×`) + `stl/gateway_case_lid.stl` (`1×`).
* **Fasteners & Sealing (`53` hardware pieces, `0` zip-ties needed!):**
  * Box, Lid, C-Clamp & Sensor Cup (`20` pcs): `6×` M3 heat-set inserts (`M3×4`/`M3×5`: `4×` lid + `2×` diagonal ProtoBoard), `4× M3×10` (lid), `2× M3×6` or `M3×8` (ProtoBoard), `2× M5×16` pan-head + `2× M5` nuts (keyhole), `2× M5×25` + `2× M5` nuts (sensor cup v4) + `1×` IP68 `M12×1.5` cable gland (`3–6.5 mm`).
  * `120°` PVC Tripod (`17` pcs): `6× M5×25` + `6× M5` nuts (split pinch clamps on `3` integrated Saddle-Arcs + `3` hub spokes), `2× M5×35` + `2× M5` nuts (anti-drop vertical through-pins), **`1×` IP68 `M12×1.5` cable gland (`3–6.5 mm`)** for bottom of `pvc_bottom_sensor_head`, and **`~1.5 m` Cat5e UTP (`5.0 mm` OD)** extension.
  * v4.1 Universal Regulated Bolted Rim Ring (`case_v4_ring.scad`): **`9× M5×16` + `9× M5` nuts** (circumferential ring joints) + **`3× M5×35` (or `M5×40`) + `3× M5` nuts** (radial `120°` brick-centering jacking screws; `0` zip-ties!).
  * v4 4-Season Upgrade Plate (`case_v4_upgrades.scad`): **`1× M5×25` + `1× M5` nut** (`Ø96 mm` XPS pipe flange) + `1×` `50 mm` closed-cell XPS board cut to **`Ø555–560 mm`** (`Ø21 mm` center hole).

---

## Troubleshooting & Maintenance

| Symptom | Most Likely Cause | Fix |
| :--- | :--- | :--- |
| **`status: "acoustic_blind"` (`q = 5`)** (`battery_v` steady, UART & sensor MCU confirmed alive!) | Condensation droplets, frost, or thick foam damping the `SEN0311` piezo eyes. | Dry/wipe the eyes and install the v4 condensation upgrades (`case_v4_ring` bolted rim ring + `Ø555–560 × 50 mm` XPS disc + `sen0311_front_cup_v4` — see [`DEV_SETUP.md` Steps 9–10](DEV_SETUP.md#step-9-printing--bolting-the-v41-universal-regulated-360-rim-ring--integrated-saddles-case_v4_ringscad)). |
| **`status: "sensor_error"` / `signal_quality: "timeout"` (`q = 3`)** | Zero UART frames received — cold-shrunk/oxidized breadboard jumper on `RX` (`Pin 0`) / `VOUT` / `GND`, Pololu switch bumped, or loose wire. | Verify Pololu slide switch is **`Off`**, check `D5 → ON` & `RX` wire, and migrate off the breadboard onto soldered **`DFR-15088`** + `X7R` caps + masked `Plastik 70` (see [`DEV_SETUP.md`](DEV_SETUP.md#step-7-soldering-the-permanent-dfr-15088-protoboard--plastik-70-conformal-coating)). |
| **Battery drains `> 5 mV/day` at steady temp or sleep current `> 0.3 mA`** | Blown/shorted onboard `MCP73831` charger IC (measure `GND→USB` with USB unplugged: `~3.8 V` = shorted) or uncleaned solder flux bridging `BAT`/`A9`. | Run the 60 s `EN→GND` leak test in [`DEV_SETUP.md`](DEV_SETUP.md#step-8-sleep-current-fault-isolation-mcp73831-leak-test--external-li-po-charging) and scrub `DFR-15088` with `99% IPA`. |
| **Arduino IDE can't find Feather port when reflashing** | Production firmware (`DEV_MODE 0`) shuts down the ATmega32u4 USB peripheral during deep sleep. | Click **Upload** in Arduino IDE, then **single-tap `RESET`** on the Feather right as compiling switches to `Uploading...` (re-opens the 8 s Caterina bootloader). |
| **`status: "gateway_disconnected"`** | Heltec V3 USB-C cable bumped or serial device re-enumerated. | Re-seat USB-C on your host — Docker auto-reconnects within 5 s (pin `SERIAL_PORT` via `/dev/serial/by-id/...` in `.env`). |

---

## Final Pre-Deployment Checklist

<details>
<summary><strong>Click to expand the 5-Step Production Deployment & Recharge Checklist</strong></summary>

1. **Solder, IPA-clean, safely conformal-coat `DFR-15088` ProtoBoard & mount the `3×` flat `Wago 221-413` quick-disconnects** per [`DEV_SETUP.md`](DEV_SETUP.md#step-7-soldering-the-permanent-dfr-15088-protoboard--plastik-70-conformal-coating) (Pololu slide switch permanently **`Off`**; scrub solder flux with `99% IPA`; **mask all female headers, `2× 2-pin` ARK terminals, Micro-USB, JST socket, `RST` button, and Pololu switch** before spraying `Plastik 70`; stick the `3×` 3-pin `Wago 221-413` blocks flat side-by-side onto `Cols O..T` after curing; optional `-20 °C` `X7R` buffer caps `C1`/`C2` can be added anytime).
2. **Flash both node & gateway (`SF7`):**
   * Flash [`pooping_gateway.ino`](firmware/pooping_gateway/pooping_gateway.ino) to the **Heltec V3** (`868.125 MHz, SF7`).
   * In [`pooping_node.ino`](firmware/pooping_node/pooping_node.ino), verify `TEMP_OFFSET_C` and `#define DEV_MODE 0`, click **Upload**, and **single-tap `RESET`** right as compiling switches to `Uploading...`.
3. **Verify sleep current (15 s):** Unplug Micro-USB and measure battery `+` lead in **`mA` range** *(never `µA`, whose shunt resistance browns out the Feather during TX)* → on battery-only boot (`VBUS=0`), it reads & transmits immediately in `~1.5 s` and settles at **`~0.10–0.16 mA`** at `20 °C`.
4. **Mount unified v4.1 regulated bolted ring + PVC tripod + v4 upgrades & verify reading:** Bolt the `9× 40°` [`case_v4_ring.scad`](case_v4_ring.scad) arcs (`9× M5×16`) into one rigid `Ø680 mm` (`Ø560 mm` inner skirt) wheel with the `3` PVC spokes (`24.7 / 24.5 cm`), attach `sen0311_front_cup_v4` and `Ø96 mm` XPS pipe flange + `Ø555–560 × 50 mm` XPS disc (`Z = -9..-14 cm`), lower the single unified rig into the irregular `58–60 cm` chimney with the `0°` gate aligned to `c_clamp_arm`, turn the `3×` radial `M5×35` brick-centering bolts outward until they lightly kiss the brick wall, and confirm `/api/pooping` reads true liquid depth with low `sample_spread_mm` and `"next_wake_hours": 8` (or `4`/`2`).
5. **Quick-Disconnect Case Removal & Recharging:** When Home Assistant fires `binary_sensor.pooping_septic_battery_low` (`≤ 15%` / `~3.68 V`), pop off `solar_shield`, undo `4× M3×10` lid screws, flip straight up **`Port 3`** on the `3×` flat-mounted `Wago 221-413` blocks (`Orange`, `Brown`, `Green`), loosen the `M12` gland dome nut `1` turn to slide the tank Cat5e cable out (bag the outdoor tip against rain), slide `main_enclosure` `8 mm` off its keyholes, and recharge indoors at room temperature (`> 0 °C`) — over Micro-USB on a stock Feather, or **unplug the JST battery and charge externally at `4.20 V` CC/CV (`0.5–1.0 A`)** on a Feather whose `MCP73831` has been removed.

</details>

---

## Repository Map

| Path | Purpose |
| :--- | :--- |
| [`docs/index.html`](docs/index.html) & `docs/assets/` | Interactive GitHub Pages landing page (live telemetry simulator, blueprint lightbox, power budget calculator) & custom README hero banner |
| [`firmware/pooping_node/pooping_node.ino`](firmware/pooping_node/pooping_node.ino) | Feather 32u4 RFM95 node firmware (`SF7`, 3-frame median, `q = 5 acoustic_blind`, `8 s` WDT, cold-aware `3.32 V` hibernate, adaptive `8h/4h/2h` sleep) |
| [`firmware/pooping_gateway/pooping_gateway.ino`](firmware/pooping_gateway/pooping_gateway.ino) | Heltec WiFi LoRa 32 V3 USB-C gateway firmware (`SF7`, RadioLib v8 + OLED + boot/RX auto-recovery) |
| [`backend/pooping_backend.py`](backend/pooping_backend.py) | FastAPI multi-tank REST API (hot-reloading `tanks.json`, `q = 5 acoustic_blind`, dynamic staleness, 1S Li-Po OCV, HA YAML generator) |
| [`backend/tanks.json`](backend/tanks.json) / [`tanks.example.json`](backend/tanks.example.json) | Production tank calibration (`1720 / 220 mm` on 84 cm PVC tripod, `10,000 L`) & 2-tank rainwater example |
| [`docker-compose.yml`](docker-compose.yml) / [`backend/Dockerfile`](backend/Dockerfile) | 1-command Docker Compose deployment (USB hot-plug safe, persistent `./data/` volume) |
| [`backend/install_backend.sh`](backend/install_backend.sh) / [`pooping.service`](backend/pooping.service) | Alternative 1-click native Ubuntu `systemd` installer & unit template |
| [`homeassistant/configuration.yaml`](homeassistant/configuration.yaml) | Static REST sensor reference (11 sensors + 4 binary sensors) |
| [`homeassistant/pooping_dashboard.yaml`](homeassistant/pooping_dashboard.yaml) / [`pooping_tab_card.yaml`](homeassistant/pooping_tab_card.yaml) | Standalone Lovelace dashboard & single-tab card |
| [`homeassistant/dashboard_and_automations.yaml`](homeassistant/dashboard_and_automations.yaml) | Mobile push notification automations (`≥85%`, rapid fill, low battery, cleaning, stale) |
| [`case_v3.scad`](case_v3.scad) / [`case_v4_ring.scad`](case_v4_ring.scad) / [`case_v4_upgrades.scad`](case_v4_upgrades.scad) | **Base box, canopy, C-arm & tripod** (`case_v3`) + **v4.1 1-piece bolted `360°` ring w/ integrated saddles** (`case_v4_ring`, 4 STL models) + **v4 sensor cup & XPS flange** (`case_v4_upgrades`, 2 STL models) |
| [`export_stl.sh`](export_stl.sh) | 1-command Docker OpenSCAD exporter (strictly **1 model → 1 STL**: `./export_stl.sh v4`, `./export_stl.sh ring`, `./export_stl.sh upgrades`, `./export_stl.sh`) → generates 14 individual `.stl` files into `./stl/` |
| [`gateway_case.scad`](gateway_case.scad) | Zero-screw snap-fit desktop dust enclosure for Heltec V3 (internal coax bay + SMA bulkhead + OLED window) |
| [`DEV_SETUP.md`](DEV_SETUP.md) & `docs/images/` | Step-by-step wiring, ProtoBoard soldering + `-20 °C` `X7R` caps & `Plastik 70`, `MCP73831` diagnostics, v4 bolted ring & XPS/cup install with 9 engineering diagrams |
| [`LICENSE`](LICENSE) | GNU General Public License v3.0 (GPL-3.0) — strong copyleft keeping all code, CAD, and derivative works open source |

---

## License

This project — including its firmware, FastAPI backend, Home Assistant configurations, documentation, and parametric OpenSCAD CAD models — is licensed under the **[GNU General Public License v3.0 (GPL-3.0)](LICENSE)**. You are free to use, modify, build, and share it, provided that any distributed modifications or derivative works are also released under GPL-3.0 with full source code.
