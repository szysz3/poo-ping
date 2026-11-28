# PooPing Implementation Plan (Production v2 — LoRa 868.125 MHz SF7 + Heltec V3 + Ubuntu Server + Home Assistant)

## 1. System Architecture & Current Progress

**PooPing** is an autonomous battery-powered septic tank level monitor ($10\text{ m}^3$ tank, $75\text{ cm} \times 54.1\text{ mm}$ concrete lid, `84 cm` PVC drop tripod putting full level at `220 mm` and empty at `1720 mm` below the ultrasonic eyes):

* **Outdoor Sensor Node:** `Adafruit Feather 32u4 RFM95` ($868.125\text{ MHz}$, $\text{SF7}$, $\text{BW }125\text{ kHz}$, $\text{CR }4/5$, $\text{SyncWord }0\text{x}12$, $14\text{ dBm}$) + `Pololu 2810` high-side MOSFET switch + `DFRobot SEN0311 / A02YYUW` ultrasonic sensor + `Akyga AKY0156` $2500\text{ mAh}$ Li-Po battery (adaptive $8\text{h} \to 4\text{h} \to 2\text{h}$ deep sleep + $24\text{h}$ $<3.42\text{ V}$ hibernate; $14\text{–}22\text{ months}$ stock 4-season autonomy, $2.3\text{–}3.5+\text{ years}$ with `D1` low-leakage diode / fuse mod).
* **Indoor Gateway & Backend (No Raspberry Pi):** `Heltec WiFi LoRa 32 V3` (`ESP32-S3` + raw SPI `SX1262` + `0.96"` OLED + `ANT0004` $868\text{ MHz}$ antenna) connected directly via **USB-C** to a **Mac Mini running Ubuntu Server**, feeding [`backend/pooping_backend.py`](backend/pooping_backend.py) (`FastAPI` REST API) and **Home Assistant**.
* **Production 3D Enclosure & PVC Tripod (`case_v2.scad`):** **3-plate, 100% support-free PETG** design calibrated for the $75\text{ cm} \times 54.1\text{ mm}$ concrete lid over a $61\text{ cm}$ chimney (`33` hardware & sealing pieces total across enclosure, C-clamp, and $120^\circ$ $\varnothing 20\text{ mm}$ PVC drop tripod).

### Live Project Checklist

- [x] **Step 1 — Breadboard Sensor Node Bring-Up:** Feather 32u4 RFM95 + $82\text{ mm}$ internal wire antenna + Pololu 2810 MOSFET + SEN0311 + Akyga Li-Po (corrected JST polarity) verified.
- [x] **Step 2 — Production CAD Redesign (`case_v2.scad`):** 3 Bambu Lab A1 plates (`plate1_box`, `plate2_canopy_c_arm`, `plate3_pvc_tripod`), monolithic concrete-isolated `5.0 mm` UTP C-clamp, uniform `11.0 mm` lid seats across C-clamp + $3\times$ rim saddles, tool-less snap-on solar canopy, and $4.0^\circ$ tilted bottom PVC head with printed `M12×1.5` gland thread.
- [x] **Step 3 — Heltec V3 Gateway (`pooping_gateway.ino`) & End-to-End Link:** Verified `-67.0 dBm` RSSI / `+10.5 dB` SNR on concrete lid and `-71 dBm` on PVC tripod (`>50 dB` link margin even at `SF7`).
- [x] **Step 4 — Deep Battery Leak Audit & `SF7` + `8h/4h/2h` Adaptive Sleep Upgrade:** Fixed `SX1276` retry `STDBY` leak, `VBUS`-gated startup, `<12 ms` scoped ADC, `SLEEP_MODE_IDLE` 3-frame ranging, `3.42 V` deep-discharge hibernate, gateway boot/RX watchdog recovery, and dynamic backend staleness.
- [ ] **Step 5 — Final `DFR-15088` ProtoBoard Soldering, IPA Flux Scrub & Sleep Current Check** (`~0.11–0.16 mA` @ `20 °C` in **`mA` range**; optional `D1` `BAS16` swap to eliminate summer `VBUS` reverse leakage).
- [ ] **Step 6 — Reflash BOTH Gateway & Node (`SF7`, `DEV_MODE 0`)**, `git pull && docker compose up -d --build` on Mac Mini, mount on septic lid, and refresh `/config/packages/pooping.yaml` in Home Assistant.

---

## 2. Production Bill of Materials (BOM)

### Electronics & RF Hardware

| Component | SKU / Part No. | Role in System | Notes |
| :--- | :--- | :--- | :--- |
| Adafruit Feather 32u4 RFM95 | ADA-13280 | Node MCU & $868\text{ MHz}$ TX | Soldered $82\text{ mm}$ solid-core wire in `ANT` hole; optional: swap `D1` (`MBR120`) for `BAS16` to eliminate summer `VBUS` reverse leak |
| Pololu 2810 MOSFET Switch | PLL-04852 (`psw04a`, LV) | High-side sensor power cutoff | Mechanical slide switch permanently `Off`; controlled via Feather `D5 → ON` |
| DFRobot SEN0311 (`A02YYUW`) | SEN0311 | Ultrasonic level sensor | `Red→UTP Orange (VOUT)`, `Black→UTP Brown (GND)`, `Yellow→UTP Blue (floating RX)`, `White→UTP Green (TX → Feather RX)` |
| Akyga Li-Po $2500\text{ mAh}$ *(or drop-in `LP105085` $5000\text{ mAh}$ / `Molicel M35A` $-40^\circ\text{C}$)* | AKY0156 *(or `105085` / `INR18650-M35A`)* | Primary node battery | JST-PH polarity verified (`Right/+ = RED`, `Left/- = BLACK`); `LP105085` (`85×50×10 mm`) drops into the exact under-PCB tray (`2.3–3.3 yrs`), `M35A` fits above PCB (`-40 °C`) |
| Optional Ceramic Buffer Caps | $2\times 22\ \mu\text{F}$ `10V X7R` MLCC | Cold-winter TX sag buffer | Optional across `BAT` & `GND` (`<0.002 µA` leakage; never use electrolytic caps!) |
| ProtoBoard ($78 \times 58\text{ mm}$) | DFR-15088 | Node carrier PCB | Snaps screwlessly into `case_v2.scad`'s internal cradle |
| Female Pin Header & 4-pin ARK | JUS-20029 / KAB-09443 | Modular sockets & sensor terminal | Clamps `24 AWG` Cat5e UTP wires cleanly into ARK |
| Cat5e UTP Cable (`~1.5 m`, `5.0 mm` OD) | Standard Cat5e UTP | PVC tripod cable extension | Soldered + adhesive heat-shrink splice sits dry *inside* `84 cm` PVC pipe above bottom M12 gland |
| IP68 M12×1.5 Cable Glands (**`2×`**) | KAB-08513 (`3.0–6.5 mm`) | Hermetic box + bottom PVC seal | `1×` on $+X$ wall of `main_enclosure` (`5 mm` UTP) + `1×` threaded directly into bottom of `pvc_bottom_sensor_head` (`4.2 mm` `SEN0311` lead, no locknut needed!) |
| **Heltec WiFi LoRa 32 V3 (`868 MHz`)** | ESP32-S3 + SX1262 + OLED | **USB-C LoRa Gateway on Mac Mini** | Uses `RadioLib` v8 + `U8g2` (`SF7`) |
| U.FL / IPEX 1.0 → SMA Pigtail + Whip | ANT0004 | Gateway $868\text{ MHz}$ antenna | Snaps onto Heltec V3's `IPEX 1.0` jack |

### Mechanical Fasteners, PVC Pipe & Sealing (`case_v2.scad` — `33` Hardware Pieces Total)

* **Box, Lid, C-Clamp & Sensor Cup (`16` pieces):**
  * **$4\times$ M3 brass heat-set inserts** (`JUS-22039`) → 4 top corners of `main_enclosure`
  * **$4\times \text{M3} \times 10\text{ mm}$ A2/A4 stainless screws** → waterproof lid
  * **$2\times \text{M5} \times 16\text{ mm}$ pan-head screws** ($\le \varnothing 10\text{ mm}$ head) + **$2\times$ M5 hex nuts** → inline keyhole box mount on `c_clamp_arm`
  * **$2\times \text{M5} \times 25\text{ mm}$ bolts** + **$2\times$ M5 hex nuts** → clamps `sen0311_front_cup` onto `pvc_bottom_sensor_head`'s $4.0^\circ$ tilted sealed backplate
  * **$1\times$ IP68 `M12×1.5` cable gland** (`KAB-08513`, with locknut) → `+X` wall of `main_enclosure`
* **Deep-Chimney $120^\circ$ PVC Tripod (`plate3_pvc_tripod`, `17` pieces + `1× 2 m` `Ø20 mm` PVC-U pipe):**
  * **$6\times \text{M5} \times 25\text{ mm}$ A4 stainless bolts** + **$6\times$ M5 hex nuts** → split pinch clamps on `3× chimney_rim_saddle` + `3× pvc_tripod_hub` spokes
  * **$2\times \text{M5} \times 35\text{ mm}$ A4 stainless bolts** + **$2\times$ M5 hex nuts** → anti-drop vertical through-pins at top & bottom of `84 cm` vertical PVC drop pipe
  * **$1\times$ IP68 `M12×1.5` cable gland** (`KAB-08513`, no locknut needed) → threads directly into bottom of `pvc_bottom_sensor_head`
  * **$1\times 2\text{ m}$ `AKS Zielonka RLM 20` / `RL 20` (`Ø20 mm` OD) rigid PVC-U conduit** → cut to `2× 27.0 cm` plain spokes + `1× 26.0 cm` cable spoke (`Spoke A`) + `1× 84.0 cm` vertical drop
* **Sealing & Thermal Supplies:**
  * White or light-grey **PETG** filament (`0.20 mm` layers [`0.16 mm` on `plate3_pvc_tripod`], `5–6` walls, `6` top/bottom, `25–30%` Gyroid).
  * $\varnothing 2.4\text{ mm}$ NBR/EPDM O-ring cord (or printable TPU gasket via `part_to_render = "gasket"`).
  * **Neutral-cure (oxime/alkoxy) sanitary silicone** (never acetic/vinegar-cure) for `sen0311_front_cup`'s $360^\circ$ groove and cable strain-relief boss.
  * `99%` Isopropyl alcohol (scrub flux residue!) + conformal coating (`Plastik 70`) for `DFR-15088`.

---

## 3. Critical Technical Safeguards

1. **Zero Phantom Powering & Zero Floating Pins (`pooping_node.ino`):** Calls `Serial1.end()`, gates `USART1`, sets `D0 = INPUT` and `D1 = OUTPUT LOW` before cutting `SENSOR_PWR` (`D5 = LOW`), then clamps `D0 = OUTPUT LOW` in `enterDeepSleep()` once `SEN0311` is unpowered; disables Schmitt triggers via `DIDR0 = 0xFF`, `DIDR1 |= (1 << AIN0D)`, and `DIDR2` (`ADC8D..ADC13D`).
2. **Verified Battery Polarity & Deep-Discharge Guard:** On Feather 32u4 (Micro-USB left), **Right pin (`BAT`) = `+` RED**, **Left pin (`GND`) = `-` BLACK**. Below `3.42 V`, firmware skips ultrasonic load and enters `24 h` hibernation (`q = 4`, `status = "low_battery_hibernate"`) so the cell never hits `2.4 V` PCM cutoff.
3. **RF Interoperability (`RFM95 SX1276` ↔ `Heltec V3 SX1262`):**
   * Both sides run raw LoRa on **`868.125 MHz`**, `BW 125 kHz`, **`SF 7`**, `CR 4/5`, `Preamble 8`, `CRC ON` (`setCRC(2)`), and private sync word (`0x12` on RFM95 ↔ `RADIOLIB_LORA_SYNC_WORD_PRIVATE` [`0x1424`] on SX1262).
   * Never power either radio without an $868\text{ MHz}$ antenna attached.
4. **Condensation, $\text{H}_2\text{S}$ Fouling & Rapid-Fill Protection:**
   * Hardware: $4.0^\circ$ built-in tilt on `pvc_bottom_sensor_head` sheds droplets away from the rubber boot; rubber transducer bezels compress $0.2\text{ mm}$ against front counterbores.
   * Firmware (`pooping_node.ino`): 3-sample processed median + spread (`s`) burst with `370 ms` retry; echoes `< 120 mm` report `d = -2, q = 2` (`close_fouling`) instead of fake `100% FULL`.
   * Backend (`pooping_backend.py`): confirms multi-cycle surges cleanly even during continuous rapid inflow, fires `binary_sensor.pooping_septic_rapid_fill_alert` on any rise $\ge 120\text{ mm}$, flags `binary_sensor.pooping_septic_sensor_cleaning_needed` after `3` consecutive fouled/error cycles, surfaces `gateway_disconnected` immediately if USB is unplugged, and dynamically scales `stale_after_seconds` (`2.4×` reported `next_wake_hours`: `4.8 h` / `9.6 h` / `19.2 h` / `57.6 h`).

---

## 4. ProtoBoard (`DFR-15088`) Final Point-to-Point Wiring (With Cat5e UTP Extension)

| Source Point | Destination Point | Purpose |
| :--- | :--- | :--- |
| Li-Po Battery `+` (Red) / `-` (Black) | Feather `JST BAT` (`Right = +`, `Left = -`) | Primary power (optional `2× 22 µF X7R` MLCC across `BAT`/`GND`) |
| Feather `3V` | Pololu 2810 `VIN` | MOSFET switch input |
| Feather `GND` | Pololu `GND` + ARK Pin `2` (`SEN0311` Black → **UTP Brown**) | Common ground |
| Feather `D5` | Pololu 2810 `ON` | Digital power gate (slide switch `Off`; driven `LOW` in firmware from start of `setup()` and held `LOW` in sleep) |
| Pololu 2810 `VOUT` | ARK Pin `1` (`SEN0311` Red → **UTP Orange**) | Switched $3.3\text{ V}$ to SEN0311 `VCC` |
| Unconnected isolated pad | ARK Pin `3` (`SEN0311` Yellow → **UTP Blue**) | Floating = Averaging Mode (individually heat-shrink 4 white-striped UTP wires) |
| Feather `RX` (`Pin 0`) | ARK Pin `4` (`SEN0311` White → **UTP Green**) | $9600\text{ bps}$ UART frames |

---

## 5. Firmware, Backend & Home Assistant Files

* **Node Firmware:** [`firmware/pooping_node/pooping_node.ino`](firmware/pooping_node/pooping_node.ino) — `SF7`, `NODE_ID` (`"septic"`), `#define DEV_MODE 0` (`8h → 4h → 2h` adaptive deep sleep + `24h` `<3.42 V` hibernate, `VBUS`-gated USB shutdown, `<12 ms` scoped ADC, `14 dBm` TX + 8 s WDT guard).
* **Gateway Firmware (Heltec V3):** [`firmware/pooping_gateway/pooping_gateway.ino`](firmware/pooping_gateway/pooping_gateway.ino) — receives $868.125\text{ MHz}$ `SF7` packets via `RadioLib` v8, displays live metrics on the $0.96"$ OLED, auto-recovers SX1262 on boot/RX glitches, and emits `9600 8N1` JSON with `"rssi"` and `"snr"` over USB-C.
* **Ubuntu Server Backend:** [`docker-compose.yml`](docker-compose.yml) + [`backend/Dockerfile`](backend/Dockerfile) + [`backend/pooping_backend.py`](backend/pooping_backend.py) + [`backend/tanks.json`](backend/tanks.json).
* **Home Assistant:** Auto-generated `rest:` config at `http://<SERVER_IP>:8000/api/homeassistant/package` (static reference in [`homeassistant/configuration.yaml`](homeassistant/configuration.yaml)), standalone dashboard ([`homeassistant/pooping_dashboard.yaml`](homeassistant/pooping_dashboard.yaml)), single-tab card ([`homeassistant/pooping_tab_card.yaml`](homeassistant/pooping_tab_card.yaml)), and push alerts ([`homeassistant/dashboard_and_automations.yaml`](homeassistant/dashboard_and_automations.yaml)) — exposes **11 sensors** and **4 binary sensors** (`Rapid Fill Alert`, `Sensor Cleaning Needed`, `Battery Low`, `Gateway Connected`).

---

## 6. 3D Printing (`case_v2.scad` & `gateway_case.scad`)

1. **`plate1_box` (`208 × 196 mm`):** `main_enclosure` + `enclosure_lid` + `sen0311_front_cup`
2. **`plate2_canopy_c_arm` (`237 × 207 mm`):** snap-on `solar_shield` + **`5.0 mm` Cat5e UTP `c_clamp_arm`** (`lid_seat_height = 11.0 mm`)
3. **`plate3_pvc_tripod` (`224 × 241 mm`, default render):** `3× chimney_rim_saddle` (`11.0 mm` seat) + `1× pvc_tripod_hub` + `1× pvc_bottom_sensor_head` (`4.0°` tilt + printed `M12×1.5` female thread)
4. *(Optional)* **`gasket`:** printable TPU 95A lid gasket if not using $\varnothing 2.4\text{ mm}$ O-ring cord
5. **`gateway_case.scad` (`78.6 × 80.8 mm` plate, ~25 g, 0 screws):** snap-fit desktop enclosure for Heltec WiFi LoRa 32 V3
