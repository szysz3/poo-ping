# PooPing Implementation Plan (Production v2 — LoRa 868.125 MHz + Heltec V3 + Ubuntu Server + Home Assistant)

## 1. System Architecture & Current Progress

**PooPing** is an autonomous battery-powered septic tank level monitor ($10\text{ m}^3$ tank, $75\text{ cm} \times 54.1\text{ mm}$ concrete lid, `84 cm` PVC drop tripod putting full level at `220 mm` and empty at `1720 mm` below the ultrasonic eyes):

* **Outdoor Sensor Node:** `Adafruit Feather 32u4 RFM95` ($868.125\text{ MHz}$, $\text{SF9}$, $\text{BW }125\text{ kHz}$, $\text{CR }4/5$, $\text{SyncWord }0\text{x}12$, $14\text{ dBm}$) + `Pololu 2810` high-side MOSFET switch + `DFRobot SEN0311 / A02YYUW` ultrasonic sensor + `Akyga AKY0156` $2500\text{ mAh}$ Li-Po battery ($15\text{–}21\text{ months}$ autonomy at ~3-hour deep sleep, $\sim 110\text{–}150\ \mu\text{A}$ average, no external capacitors or resistors required).
* **Indoor Gateway & Backend (No Raspberry Pi):** `Heltec WiFi LoRa 32 V3` (`ESP32-S3` + raw SPI `SX1262` + `0.96"` OLED + `ANT0004` $868\text{ MHz}$ antenna) connected directly via **USB-C** to a **Mac Mini running Ubuntu Server**, feeding [`backend/pooping_backend.py`](backend/pooping_backend.py) (`FastAPI` REST API) and **Home Assistant**.
* **Production 3D Enclosure (`case_v2.scad`):** Simplified **8-part, 3-plate, 100% support-free PETG** design calibrated for the $75\text{ cm} \times 54.1\text{ mm}$ concrete lid with just **20 metal hardware pieces** (down from 13 parts / 6 plates / 51 pieces in v1).

### Live Project Checklist

- [x] **Step 1 — Breadboard Sensor Node Bring-Up:** Feather 32u4 RFM95 + $82\text{ mm}$ internal wire antenna + Pololu 2810 MOSFET + SEN0311 + Akyga Li-Po (corrected JST polarity) verified (`406–410 mm`, `0–4 mm` spread, `4.13 V`, `-22 dBm` peak RF burst on `868.125 MHz`).
- [x] **Step 2 — Production CAD Redesign (`case_v2.scad`):** Simplified to 3 Bambu Lab A1 plates (`plate1_box`, `plate2_canopy_skids`, `plate3_arms`), monolithic concrete-isolated C-clamp (`2.5 mm` rounded PETG corner barriers), bolt-free leveling skids, tool-less snap-on solar canopy, and built-in $4.0^\circ$ tilt backplate.
- [x] **Step 3 — Flash Heltec V3 Gateway (`pooping_gateway.ino`) & Verify End-to-End Link:** Live packets arriving on OLED & Mac Mini `/dev/ttyUSB0`.
- [x] **Step 4 — Outdoor Septic-Lid Range Test, Multi-Tank `tanks.json` & 1-Click Installer:** **`-67.0 dBm` RSSI / `+10.5 dB` SNR** from outside on the concrete lid (`-71 dBm` on PVC tripod, `>55 dB` margin — simple internal `82 mm` wire antenna cleared!), calibrated `tanks.json` (`1720 / 220 mm`, `10,000 L`, `stale_after_seconds: 32400`, realistic 1S Li-Po curve), `backend/install_backend.sh` 1-click installer, and auto-generated Home Assistant package + dashboard/alerts.
- [ ] **Step 5 — Print `case_v2.scad` (3 Plates in Light/White PETG) + `gateway_case.scad`** *(CURRENT STEP!)*
- [ ] **Step 6 — Final `DFR-15088` ProtoBoard Soldering & Deep-Sleep Current Check** (`~0.11–0.16 mA` in **`mA` range**).
- [ ] **Step 7 — Flash Production Firmware (`#define DEV_MODE 0` + `TEMP_OFFSET_C` + updated gateway)**, run `docker compose up -d --build` on Mac Mini, mount on septic lid, verify real chimney reading, and copy `http://<MAC_MINI_IP>:8000/api/homeassistant/package` into Home Assistant.

---

## 2. Production Bill of Materials (BOM)

### Electronics & RF Hardware

| Component | SKU / Part No. | Role in System | Notes |
| :--- | :--- | :--- | :--- |
| Adafruit Feather 32u4 RFM95 | ADA-13280 | Node MCU & $868\text{ MHz}$ TX | Uses soldered $82\text{ mm}$ solid-core wire in `ANT` hole (upgradeable to U.FL `UCC-03865` + `ANT0004` only if outdoor RSSI requires it) |
| Pololu 2810 MOSFET Switch | PLL-04852 (`psw04a`, LV) | High-side sensor power cutoff | Mechanical slide switch permanently `Off`; controlled via Feather `D5 → ON` |
| DFRobot SEN0311 (`A02YYUW`) | SEN0311 | Ultrasonic level sensor | `Red→UTP Orange (VOUT)`, `Black→UTP Brown (GND)`, `Yellow→UTP Blue (floating RX)`, `White→UTP Green (TX → Feather RX)` |
| Akyga Li-Po $2500\text{ mAh}$ | AKY0156 | Primary node battery | JST-PH polarity verified/corrected (`Right/+ = RED`, `Left/- = BLACK` on Feather) |
| Capacitors *(Not installed / optional)* | — | Not soldered on current build | Node runs directly off `Akyga AKY0156` + Feather `AP2112K-3.3` at `14 dBm` TX (if ever added later, put bulk low-leakage cap on `BAT` only, not `100 µF` on `Pololu VOUT`) |
| ProtoBoard ($78 \times 58\text{ mm}$) | DFR-15088 | Node carrier PCB | Snaps screwlessly into `case_v2.scad`'s internal cradle |
| Female Pin Header & 4-pin ARK | JUS-20029 / KAB-09443 | Modular sockets & sensor terminal | Clamps `24 AWG` Cat5e UTP wires cleanly into ARK |
| Cat5e UTP Cable (`~1.5 m`, `5.0 mm` OD) | Standard Cat5e UTP | PVC tripod cable extension | Soldered + adhesive heat-shrink splice sits dry *inside* `84 cm` PVC pipe above bottom M12 gland |
| IP68 M12×1.5 Cable Glands (**`2×`**) | KAB-08513 (`3.0–6.5 mm`) | Hermetic box + bottom PVC seal | `1×` on $+X$ wall of `main_enclosure` (`5 mm` UTP) + `1×` threaded directly into bottom of `pvc_bottom_sensor_head` (`4.2 mm` `SEN0311` lead, no locknut needed!) |
| **Heltec WiFi LoRa 32 V3 (`868 MHz`)** | ESP32-S3 + SX1262 + OLED | **USB-C LoRa Gateway on Mac Mini** | Replaces incompatible Ebyte E22-900T22S dongle; uses `RadioLib` + `U8g2` |
| U.FL / IPEX 1.0 → SMA Pigtail + Whip | ANT0004 | Gateway $868\text{ MHz}$ antenna | Snaps onto Heltec V3's `IPEX 1.0` jack |

### Mechanical Fasteners & Sealing (`case_v2.scad` — Only 20 Metal Pieces!)

* **M3 (Enclosure Lid ONLY — 1 single screw length!):**
  * **$4\times$ M3 brass heat-set inserts** (`JUS-22039`) → 4 top corners of `main_enclosure`
  * **$4\times \text{M3} \times 10\text{ mm}$ A2/A4 stainless screws** → waterproof lid
* **M5 (All structural joints — A4 / 316 marine stainless recommended under lid):**
  * **$6\times$ M5 stainless hex nuts** (`DIN 934`)
  * **$2\times \text{M5} \times 16\text{ mm}$ pan-head screws** ($\le \varnothing 10\text{ mm}$ head) → inline keyhole box mount on `c_clamp_arm`
  * **$2\times \text{M5} \times 20\text{ mm}$ bolts + M5 washers** → $2\times$ under-lid telescoping arm splice
  * **$2\times \text{M5} \times 25\text{ mm}$ bolts + M5 washers** → clamps `sen0311_front_cup` directly onto `sensor_arm`'s $4.0^\circ$ tilted sealed backplate
* **Zero-Screw Assemblies:** `2×` spring-clip leveling C-skids, snap-on `solar_shield`, screwless `DFR-15088` ProtoBoard cradle, internal $82\text{ mm}$ wire antenna clips, and all concrete-isolated cable channels require **zero fasteners**.
* **Sealing & Thermal Supplies:**
  * White or light-grey **PETG** filament (`0.20 mm` layers, `6` walls, `6` top/bottom, `25%` Gyroid, flow `0.98`, fan `30–40%`, `5 mm` outer brim).
  * $\varnothing 2.4\text{ mm}$ NBR/EPDM O-ring cord (or printable TPU gasket via `part_to_render = "gasket"`).
  * **Neutral-cure (oxime/alkoxy) sanitary silicone** (never acetic/vinegar-cure) for `sen0311_front_cup`'s $360^\circ$ groove and cable strain-relief boss.
  * Conformal coating (e.g., Plastik 70) for the bottom solder traces of `DFR-15088`.
  * Optional: closed-cell PE foam inside `enclosure_lid` bays + reflective aluminum foil tape on top of `enclosure_lid` under `solar_shield`.

---

## 3. Critical Technical Safeguards (Already Implemented & Verified)

1. **Zero Phantom Powering & Zero Floating UTP (`pooping_node.ino`):** Calls `Serial1.end()`, gates `USART1`, sets `D0 = INPUT` and `D1 = OUTPUT LOW` before cutting `SENSOR_PWR` (`D5 = LOW`), then clamps `D0 = OUTPUT LOW` inside `enterDeepSleep()` once `SEN0311` is unpowered (restoring `D0 = INPUT` before powering the sensor on the next wake).
2. **Verified Battery Polarity:** On Feather 32u4 (Micro-USB left), **Right pin (`BAT`) = `+` RED**, **Left pin (`GND`) = `-` BLACK** (Akyga AKY0156 pins swapped and multimeter-verified at `4.13 V`).
3. **RF Interoperability (`RFM95 SX1276` ↔ `Heltec V3 SX1262`):**
   * Both sides run raw LoRa on **`868.125 MHz`**, `BW 125 kHz`, `SF 9`, `CR 4/5`, `Preamble 8`, `CRC ON` (`setCRC(2)`), and private sync word (`0x12` on RFM95 ↔ `RADIOLIB_LORA_SYNC_WORD_PRIVATE` [`0x12`, mapped to `0x1424` on SX1262] via `RadioLib` on Heltec V3).
   * Never power either radio without an $868\text{ MHz}$ antenna attached.
4. **Condensation, $\text{H}_2\text{S}$ Fouling & Rapid-Fill Protection:**
   * Hardware: $4.0^\circ$ built-in tilt on `pvc_bottom_sensor_head` sheds droplets away from the rubber boot; rubber transducer bezels compress $0.2\text{ mm}$ against front counterbores. *(Deploy uncoated first; if needed later, use plastic-safe Rain-X Plastic Water Repellent only — never glass Rain-X with acetone!)*
   * Firmware (`pooping_node.ino`): 5-sample median + spread (`s`) burst (sliding 4-byte UART frame parser) with 1× `400 ms` retry; echoes `< 120 mm` (`MIN_VALID_DIST_MM`) report `d = -2, q = 2` (`close_fouling`) instead of fake `100% FULL`.
   * Backend (`pooping_backend.py`): accepts clean rises up to `max_jump_up_mm = 550 mm` (optional `riser_bypass_margin_mm`, currently `0` for the PVC tripod), fires `binary_sensor.pooping_septic_rapid_fill_alert` immediately on any clean rise $\ge 120\text{ mm}$ in 3 hours (running toilet / open tap), flags `binary_sensor.pooping_septic_sensor_cleaning_needed` after `3` consecutive fouled/error cycles (`9 h`), and marks status `stale` after `32400 s` (`9 h`, leaving safe margin for AVR WDT RC drift + 1 missed packet).
5. **100% Concrete-Isolated `5.0 mm` Cat5e UTP Cable Routing (`case_v2.scad`):**
   * `c_clamp_arm` uses a recessed side snap-in conduit adapted for **`5.0 mm` Cat5e UTP** (`6.2 × 9.0 mm` channel, `2.2 mm` unbroken PETG barrier around both sharp $90^\circ$ concrete corners, `2.6 mm` outer PETG armor, `8` single-sided outer-wall snap clips with `5.00 mm` CAD clear throat — keeping exact `11.0 mm` wall height flush with all `3×` Rim Saddles!).

---

## 4. ProtoBoard (`DFR-15088`) Final Point-to-Point Wiring (With Cat5e UTP Extension)

| Source Point | Destination Point | Purpose |
| :--- | :--- | :--- |
| Li-Po Battery `+` (Red) / `-` (Black) | Feather `JST BAT` (`Right = +`, `Left = -`) | Primary power (no external capacitors/resistors soldered) |
| Feather `3V` | Pololu 2810 `VIN` | MOSFET switch input |
| Feather `GND` | Pololu `GND` + ARK Pin `2` (`SEN0311` Black → **UTP Brown**) | Common ground |
| Feather `D5` | Pololu 2810 `ON` | Digital power gate (slide switch `Off`; driven `LOW` in firmware from start of `setup()` and held `LOW` in sleep) |
| Pololu 2810 `VOUT` | ARK Pin `1` (`SEN0311` Red → **UTP Orange**) | Switched $3.3\text{ V}$ to SEN0311 `VCC` |
| Unconnected isolated pad | ARK Pin `3` (`SEN0311` Yellow → **UTP Blue**) | Floating = Averaging Mode (clip/tape 4 white-striped UTP wires) |
| Feather `RX` (`Pin 0`) | ARK Pin `4` (`SEN0311` White → **UTP Green**) | $9600\text{ bps}$ UART frames |

---

## 5. Firmware, Backend & Home Assistant Files

* **Node Firmware:** [`firmware/pooping_node/pooping_node.ino`](firmware/pooping_node/pooping_node.ino) — transmits `NODE_ID` (`"septic"` by default; set `"rainwater"` for a 2nd tank); set to **`#define DEV_MODE 0` (production)** — 3-hour deep sleep, full ATmega32u4 USB/PLL/UHWCON/ADMUX/ACSR/DIDR2 shutdown, `14 dBm` winter-safe TX + 8 s WDT guard.
* **Gateway Firmware (Heltec V3):** [`firmware/pooping_gateway/pooping_gateway.ino`](firmware/pooping_gateway/pooping_gateway.ino) — receives $868.125\text{ MHz}$ packets via `RadioLib` v8, displays live metrics on the $0.96"$ OLED, and emits `9600 8N1` JSON with `"rssi"` and `"snr"` over USB-C.
* **Ubuntu Server Backend (Docker Compose or `systemd`):** [`docker-compose.yml`](docker-compose.yml) + [`backend/Dockerfile`](backend/Dockerfile) + [`backend/pooping_backend.py`](backend/pooping_backend.py) + [`backend/tanks.json`](backend/tanks.json) (`1720 / 220 mm` for `84 cm` PVC tripod drop, `10,000 L`, hot-reloads on edit) — run `docker compose up -d --build` on the Mac Mini (auto-seeds `./data/tanks.json`, supports USB hot-plug via USB-serial cgroup rules without `privileged: true`; or use `bash backend/install_backend.sh` for native `systemd`).
* **Home Assistant:** Auto-generated `rest:` config at `http://<SERVER_IP>:8000/api/homeassistant/package` (static reference in [`homeassistant/configuration.yaml`](homeassistant/configuration.yaml)), ready-to-import standalone dashboard ([`homeassistant/pooping_dashboard.yaml`](homeassistant/pooping_dashboard.yaml)), single-tab multi-dashboard card ([`homeassistant/pooping_tab_card.yaml`](homeassistant/pooping_tab_card.yaml) — safe `+ Add Card → Manual`), plus mobile alerts in [`homeassistant/dashboard_and_automations.yaml`](homeassistant/dashboard_and_automations.yaml) — exposes **11 sensors** (`Fill Level`, `Volume`, `Remaining Space`, `Distance`, `Battery Voltage` [set Display precision → `4.07` via ⚙️], `Battery Level`, `Enclosure Temperature`, `LoRa Signal` [RSSI + SNR], `Status`, `Sensor Health`, `Level Change`) and **3 binary sensors** (`Rapid Fill Alert`, `Sensor Cleaning Needed`, `Battery Low`).

---

## 6. 3D Printing (`case_v2.scad`) — 3 Support-Free Plates for Bambu Lab A1

Open [`case_v2.scad`](case_v2.scad) in OpenSCAD or MakerWorld Parametric Model Maker, export STL for each plate, click **Split → To Objects** in Bambu Studio, and print in light/white PETG (**0 supports**, `0.20 mm` layers [`0.16 mm` on `plate3_pvc_tripod` / `pvc_head`], `Aligned` seam, `5–6` walls, `6` top/bottom, `25–30%` **Gyroid**, flow `0.96–0.98`, outer wall `60–80 mm/s`, fan `30–40%`, `75–80 °C` Textured PEI, `5 mm` **Outer brim only**):

1. **`plate1_box` (`208 × 196 mm`):** `main_enclosure` + `enclosure_lid` + `sen0311_front_cup`
2. **`plate2_canopy_c_arm` (`237 × 207 mm`):** tool-less snap-on `solar_shield` + streamlined **`5.0 mm` Cat5e UTP `c_clamp_arm`** (`6.2 × 9.0 mm` channel, `5.00 mm` snap-clip throat, `115 mm` bottom leg with cable exit at `82–98 mm` beside Saddle A, exact **`lid_seat_height = 11.0 mm`** uniform with all `3×` Rim Saddles; separate C-skids & `sensor_arm` retired!)
3. **`plate3_pvc_tripod` (`224 × 241 mm`, ~180 g PETG, 0 supports — default render):** `3× chimney_rim_saddle` (`60 × 34 × 11.0 mm` feet tied to shared `lid_seat_height = 11.0 mm`, fitting the `70 mm` brick shelf of your `Ø61 cm` chimney so the `57 kg` lid rests uniformly on `c_clamp_arm` + `3×` saddles!) + `1× pvc_tripod_hub` (`120°` 3-way hub) + `1× pvc_bottom_sensor_head` (`4.0°` tilted backplate matching existing `sen0311_front_cup`, PVC barrel offset `-52 mm` behind the `14.5 mm` rubber boot with a built-in **printed `M12×1.5` female thread** on a `Ø26 mm` mirror-flat `Z = 0` O-ring pad — screw a standard IP68 `KAB-08513` M12 gland straight in with zero locknut to seal the `84 cm` PVC pipe & internal UTP splice dry against `100% RH / H2S`!). Uses ONE `2 m` Castorama `AKS Zielonka RLM 20` / `RL 20` (`Ø20 mm`) pipe cut to **`2× 27.0 cm` plain spokes + `1× 26.0 cm` cable spoke (Spoke A, `~1 cm` shorter to leave room for the stiff `5 mm` UTP curve behind Saddle A's exit port) + `1× 84.0 cm` vertical drop** (`6× M5×25` pinch bolts + `2× M5×35` anti-drop vertical through-pins + `8× M5` nuts + `1×` IP68 M12×1.5 gland).
4. *(Optional)* **`gasket`:** printable TPU 95A lid gasket if not using $\varnothing 2.4\text{ mm}$ O-ring cord.
5. **`gateway_case.scad` (`78.6 × 80.8 mm` plate, ~25 g, 0 screws):** compact 2-part snap-fit desktop dust enclosure for the Heltec WiFi LoRa 32 V3 (internal coax bay + `+X` SMA bulkhead mount, `-X` USB-C relief slot for your 1 m USB-C cable, beveled OLED window, LED & RST/PRG pinholes, dust-resistant side cooling louvers).
