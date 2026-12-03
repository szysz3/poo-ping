# PooPing — Development Setup & Bring-Up Guide

Step-by-step guide to wire your rig, solder the internal $82\text{ mm}$ wire antenna, flash development firmware (`SF7`), and test LoRa + backend reception directly on your **Ubuntu Server** (no Raspberry Pi needed).

---

## Step 1: Solder the Internal $82\text{ mm}$ Wire Antenna (Do This First!)

> **Never power up the Feather with LoRa enabled without an antenna attached** — reflected RF power can damage the RFM95 transmitter.

1. Cut **`84 mm`** of insulated `22–24 AWG` solid-core wire (e.g., one strand from a Cat5e cable or a male breadboard jumper wire).
2. Strip **`2 mm`** of insulation off **one end** so **`82 mm`** of insulated wire stands free ($\lambda/4$ at $868.125\text{ MHz}$). Cover the far cut tip with a tiny dab of heat-shrink or tape so it can never short anything.
3. On the right edge of the Feather 32u4 RFM95 (behind the silver RFM95 shield), insert the stripped end into the **round `ANT` through-hole** and solder cleanly.
   * Keep the **3 adjacent silver U.FL SMD pads completely clean of solder** so you can still upgrade to a U.FL connector + external antenna later if needed.
4. For bench/tripod testing, point the wire **straight up vertically** (matches the vertical whip on your gateway). Later inside `main_enclosure` (`112 mm` inner length), lay it straight along the upper inner PETG wall at least `15–20 mm` away from the metallic Li-Po battery pouch.

---

## Step 2: Breadboard Wiring (7 Jumpers)

Before wiring:
* Set the tiny black mechanical slide switch on the green **Pololu 2810 (`psw04a`)** permanently to **`Off`** (so Feather pin `D5 → ON` controls sensor power).
* Confirm the green Pololu board straddles the breadboard's central ravine (`VIN`/`ON` on top half `f..j`, `VOUT` on bottom half `a..e`).
* **Keep the Li-Po battery unplugged** until Step 3 passes over USB.

### SEN0311 Native & Cat5e UTP (`~5 mm` OD) Extension Wire Map (Verified Live)

For the deep-chimney `84 cm` PVC tripod drop, extend the factory `SEN0311` lead with **`~1.5 m` of Cat5e UTP (`~5.0 mm` OD)** — tuck the heat-shrunk solder splice **dry inside the vertical PVC pipe** above the bottom `M12×1.5` cable gland (leaving the factory `4.2 mm` `SEN0311` jacket passing through the bottom gland):

| SEN0311 Native Wire | Signal | Bench DuPont Ribbon | Cat5e UTP Extension Wire | Connect To (ProtoBoard / ARK) |
| :--- | :--- | :--- | :--- | :--- |
| Red | `VCC` (+3.3 V) | **RED** | **Orange** | Pololu 2810 **`VOUT`** *(never direct to `3V`!)* |
| Black | `GND` | **BLACK** | **Brown** | Common **`GND` (`-`)** rail |
| Yellow | `RX` (Mode) | **BLUE** | **Blue** | **LEAVE UNCONNECTED** (floating = Averaging Mode) |
| White | `TX` (Data) | **GREEN** | **Green** | Feather **`RX`** (`Pin 0`) |

> **UTP Tip:** Clip and individually heat-shrink/insulate all **4 unused white-striped UTP wires** cleanly at both ends so none can short or leak current in humid air, and double-check you use the **solid** colors (not `White/Green`, `White/Orange`, `White/Brown`) at both ends!

### Jumper-by-Jumper Checklist (Exact Breadboard Columns in `IMG_0878`)

> **Pololu 2810 (`psw04a`) 5-pin layout (`Cols 25–29`):** `Cols 25 & 26` = duplicate `VIN` (top) / `VOUT` (bottom), `Cols 27 & 28` = duplicate `GND` (top & bottom), `Col 29` = `ON` (top).

| # | From | To |
| :-: | :--- | :--- |
| 1 | Feather **`GND`** (bottom `a4`, Col `4`) | Breadboard bottom **`-` (blue) rail** |
| 2 | Breadboard **`-` (blue) rail** | Pololu 2810 **`GND`** (Col `27` or `28`, e.g. `b27`) |
| 3 | Feather **`3V`** (bottom `a2`, Col `2`) | Pololu 2810 **`VIN`** (Col `25` or `26`, e.g. `i26`) |
| 4 | Feather **`5`** (`D5`, top `j14`, Col `14`) | Pololu 2810 **`ON`** (top `i29`, Col `29`) |
| 5 | Pololu 2810 **`VOUT`** (Col `25` or `26`, e.g. `b26`) | SEN0311 **RED** female socket (`VCC`) |
| 6 | Breadboard **`-` (blue) rail** | SEN0311 **BLACK** female socket (`GND`) |
| 7 | Feather **`RX`** (`Pin 0`, bottom `a14`, Col `14`) | SEN0311 **GREEN** female socket (`TX`) |
| — | SEN0311 **BLUE** female socket (`RX`) | **Do not connect** (park in an unused hole) |

---

## Step 3: Flash `pooping_node.ino` (`DEV_MODE = 1`) & Verify via USB

1. In **Arduino IDE → Settings/Preferences**, add this Additional Boards Manager URL:
   ```text
   https://adafruit.github.io/arduino-board-index/package_adafruit_index.json
   ```
2. Install via **Boards Manager**: **`Adafruit AVR Boards`**.
3. Install via **Library Manager**:
   * **`LoRa`** by *Sandeep Mistry*
   * **`Low-Power`** by *Rocket Scream*
4. Open [`firmware/pooping_node/pooping_node.ino`](firmware/pooping_node/pooping_node.ino) and temporarily set **`#define DEV_MODE 1`** for bench testing (the repo defaults to `#define DEV_MODE 0` for production deployment):
   ```cpp
   #define DEV_MODE 1
   ```
5. Connect the Feather via **Micro-USB** (data cable, not charge-only), select **Tools → Board → Adafruit AVR Boards → Adafruit Feather 32u4**, pick the USB serial port, and click **Upload**.
6. Open **Tools → Serial Monitor** at **`115200` baud**. You should see:
   * **2 short red LED blinks** on boot (RFM95 OK) and `[OK] RFM95 initialized: 868.125 MHz, SF7, BW 125 kHz...`
   * Every **`~6.5–7 seconds`** (`5 s` wait + `~1.4 s` 3-frame ultrasonic read + `0.11 s` LoRa TX; LED flashes briefly during TX):
     ```text
     TX -> {"id":"septic","d":1420,"v":4.132,"t":23,"s":4,"q":0,"n":8,"c":1}  (OK)
     ```
   * **Quick sanity checks:**
     * Point sensor at ceiling/floor and move a flat book — `d` changes smoothly in `mm`, and `"n"` shifts automatically (`8` → `4` below `670 mm` → `2` below `475 mm`).
     * Hold your hand `< 12 cm` in front of the eyes — prints `{"d":-2,...,"q":2,"n":2} (CLOSE_FOULING_<120mm)`.
     * Press a wet finger directly onto one piezo eye — prints `{"d":-3,...,"q":5,"n":2} (ACOUSTIC_BLIND)` (proves UART/cable are alive while eyes are damped).
     * If `d = -1 (SENSOR_TIMEOUT)`: verify Pololu slide switch is **`Off`**, `D5 → ON`, and the **GREEN** sensor wire goes to Feather **`RX`**.
7. **Plug in the Li-Po Battery (Polarity Check First!):**
   * With USB unplugged, confirm with a multimeter in continuity mode on the Feather's `JST BAT` pins: **Right pin (next to the `BAT` header pin) = `+` (RED)** and **Left pin (closest to Micro-USB) = `-` (`GND`, BLACK)**. *(Note: many Akyga / third-party JST-PH leads ship reversed — if Red is on the left, lift the white plastic tabs on the battery plug with a needle and swap the two metal pins one at a time before plugging in!)* Plug into `JST BAT` — on a stock Feather the amber `CHG` LED lights while charging over USB, and `"v"` reads `~3.7–4.2 V`. *(If your Feather's onboard `MCP73831` charger IC has been removed — see Step 8 — `CHG` stays off and you charge the cell externally.)*

---

## Step 4: Flash & Connect the `Heltec WiFi LoRa 32 V3` Gateway on Ubuntu Server

> **Important:** Make sure your `868 MHz` antenna (e.g. `ANT0004` U.FL-to-SMA pigtail + whip) is snapped onto the Heltec V3's **`IPEX 1.0` (`U.FL`)** socket before powering it on!

### 4.1 Flash `pooping_gateway.ino` (from Your Laptop via Arduino IDE)
1. In **Arduino IDE → Settings/Preferences**, add this Additional Boards Manager URL (separated by a comma from the Adafruit URL):
   ```text
   https://espressif.github.io/arduino-esp32/package_esp32_index.json
   ```
2. Install via **Boards Manager**: **`esp32`** by *Espressif Systems*.
3. Install via **Library Manager**:
   * **`RadioLib`** by *Jan Gromes* (`v8+`)
   * **`U8g2`** by *oliver* *(powers the built-in `0.96"` OLED status screen)*
4. Open [`firmware/pooping_gateway/pooping_gateway.ino`](firmware/pooping_gateway/pooping_gateway.ino).
5. Plug the Heltec V3 into your laptop via **USB-C**, select **Tools → Board → esp32 → Heltec WiFi LoRa 32(V3)**, pick its USB serial port, and click **Upload**.
6. Open **Tools → Serial Monitor** at **`9600` baud** (with your Feather node running nearby). Within ~7 seconds you should see:
   * On the Heltec **OLED**: `septic #1`, live `Dist: 410 mm`, `Bat: 4.13V`, `RSSI`, `SNR`, and `Last RX: Xs ago`.
   * In **Serial Monitor**:
     ```text
     # [OK] Listening: 868.125 MHz, SF7, BW 125 kHz, CR 4/5, SyncWord 0x12, CRC ON
     {"id":"septic","d":410,"v":4.132,"t":17,"s":0,"q":0,"n":2,"c":1,"rssi":-38.0,"snr":9.5}
     ```

### 4.2 Plug into Your Mac Mini (Ubuntu Server) & Verify `/dev/ttyUSB0`
1. **Grant serial permissions (one-time, already done if `groups` shows `dialout`):**
   ```bash
   sudo usermod -aG dialout $USER
   newgrp dialout
   ```
2. **Plug the Heltec V3 into your Mac Mini via USB-C** and find its persistent serial symlink:
   ```bash
   ls -l /dev/serial/by-id/
   # Usually points to /dev/ttyUSB0 (CP2102 USB-to-UART Bridge)
   ```
3. **Optional 10-second raw serial check (before Docker):**
   ```bash
   stty -F /dev/ttyUSB0 9600 raw -echo && timeout 15 cat /dev/ttyUSB0
   ```
   You should see the JSON lines arriving every ~6.5–7 seconds straight from your Feather node!

---

## Step 5: Run the Backend on Ubuntu Server

### Recommended 1-Command Production Deploy (Docker Compose)
```bash
# Optional: pin persistent USB port so it never drifts across reboots:
# echo "SERIAL_PORT=$(ls /dev/serial/by-id/*Silicon_Labs* | head -n1)" > .env

docker compose up -d --build
```
* Automatically creates `./data/tanks.json` (`1720 / 220 mm`, `10,000 L`, `stale_after_seconds: 68400` — hot-reloads on edit, and dynamically adapts to `"n": 8/4/2/24`!) and persists `./data/last_state.json`.
* Verify live telemetry:
  ```bash
  curl -s http://localhost:8000/api/pooping | python3 -m json.tool
  ```
* Open **`http://<MAC_MINI_IP>:8000/api/homeassistant/package`** in your browser to copy the auto-generated Home Assistant YAML.

*(Non-Docker alternative: run `bash backend/install_backend.sh` for native `systemd` + `/opt/pooping/venv`.)*

---

## Step 6: Switch to Production Before Septic Tank Install

1. In [`firmware/pooping_node/pooping_node.ino`](firmware/pooping_node/pooping_node.ino):
   * Set **`TEMP_OFFSET_C`** to match actual ambient temperature.
   * Ensure **`#define DEV_MODE 0`** (adaptive `8h → 4h → 2h` deep sleep + `24h` `<3.42 V` hibernate, `VBUS`-gated USB shutdown, `SF7` @ `14 dBm` TX).
2. Click **Upload** in Arduino IDE. *(Note: once `DEV_MODE 0` has shut down USB, **single-tap `RESET`** right as compiling switches to `Uploading...` to enter the 8-second Caterina bootloader.)*
3. **15-second sleep-current check:** With Micro-USB unplugged and a multimeter in **`mA` mode** *(not `µA` mode, whose high shunt resistance browns out the Feather during TX!)* in series with the battery `+` lead:
   * Because `VBUS == 0`, the node skips the 5-second upload delay, takes its first 3-frame reading + `SF7` LoRa TX in `~1.5 s`, and enters deep sleep immediately.
   * Confirm sleep current settles at **`~0.10–0.16 mA`** at `20 °C`.

---

## Step 7: Soldering the Permanent `DFR-15088` ProtoBoard & `Plastik 70` Conformal Coating

![Top-Box -20°C Electronics & Firmware Resilience](docs/images/03_top_box_electronics_and_firmware.jpg)

Solderless breadboards develop spring-contact oxidation and micro-dropouts in sub-zero / `100% RH` outdoor weather. Once your node is verified on the breadboard, move it permanently onto the **`DFR-15088` (`78 × 58 mm`)** ProtoBoard (snaps directly into `case_v2.scad` / `case_v3.scad` with zero custom PCB fabrication needed).

### 7.1 How `DFR-15088` Differs from a Breadboard
* Every hole on `DFR-15088` is an **isolated plated copper pad** — adjacent holes are **NOT** internally connected like breadboard rows!
* Mount **female pin headers (`JUS-20029`)** for both the **Feather 32u4** and the **Pololu 2810**, plus the **4-pin ARK screw terminal (`KAB-09443`)** for the Cat5e UTP sensor cable. That way the Feather and Pololu remain pluggable and easy to replace/service.

### 7.2 Step-by-Step ProtoBoard Soldering
1. **Dry-fit layout on top side:** Place the female headers (use the Feather and Pololu plugged into them as an alignment jig while tacking the corner pins!) and the 4-pin ARK facing the `+X` M12 cable gland side. Verify the `78 × 58 mm` board drops cleanly into `main_enclosure` with `82 mm` antenna clearance.
2. **Solder headers & ARK:** Set iron to **`320–350 °C`** (`60/40` or `63/37` leaded rosin-core solder is easiest; `360 °C` for lead-free). Heat both the pin and the copper pad for `1–2 s`, feed solder into the joint (not onto the iron tip), and lift smoothly to leave a shiny concave cone (Hershey's kiss).
3. **Wire the 6 connections + `-20 °C` `X7R` buffer caps point-to-point on the underside:**
   * Use insulated **`22–24 AWG` solid-core wire** (e.g., stripped Cat5e strands).
   * Strip `3–4 mm` on each end, poke the wire through an **adjacent free hole** next to the target header pin, bend the bare tip flat over against the header pin on the underside, and solder the wire tip directly to the pin + pad (or bridge two neighboring pads cleanly with a short bent leg).
   * Connections:
     1. Feather `3V` → Pololu `VIN`
     2. Feather `GND` → Pololu `GND` → ARK Pin `2` (UTP **Brown** / `SEN0311` Black)
     3. Feather `D5` → Pololu `ON` *(verify Pololu slide switch is permanently **`Off`**!)*
     4. Pololu `VOUT` → ARK Pin `1` (UTP **Orange** / `SEN0311` Red)
     5. Feather `RX` (`Pin 0`) → ARK Pin `4` (UTP **Green** / `SEN0311` White)
     6. ARK Pin `3` (UTP **Blue** / `SEN0311` Yellow) → **isolated pad (unconnected)**
   * **Sub-zero `-20 °C` MLCC buffer capacitors (recommended, `< 0.1 µA` leakage — never electrolytic/tantalum!):**
     * **`C1` (`47–100 µF`, `10–16 V` `X7R`/`X5R` MLCC)** across Feather **`BAT`** and **`GND`** (buffers cold Li-Po ESR sag during `SF7` LoRa TX).
     * **`C2` (`22 µF`, `10–16 V` `X7R` MLCC)** across Feather **`3V` (`Pololu VIN`)** and **`GND`** (buffers sensor turn-on inrush).
   * *(Optional future-proofing)* Leave the copper pads next to Feather **`D2 (SDA)`** and **`D3 (SCL)`** unblocked.
4. **Continuity & short check (modules UNPLUGGED!):** With a multimeter in continuity/beep mode, confirm every single connection beeps end-to-end and verify **NO short** between `3V`, `VOUT`, `D5`, `RX`, and `GND`.
5. **Flux scrub (critical for microamp sleep!):** Scrub the entire soldered underside with **`99%` Isopropyl Alcohol (IPA)** and an old toothbrush, rinse with fresh IPA, and let dry `15–20 min`. Leftover flux absorbs humidity and creates sneaky `0.5–5 mA` leakage paths!

### 7.3 Safe `Plastik 70` Conformal Coating (Masking Rules!)
`Plastik 70` is an insulating acrylic spray. If it gets inside a connector, switch, or header socket, it will insulate the contacts and break the circuit!

1. **Unplug Feather, Pololu, and Li-Po battery** from the `DFR-15088` female headers before spraying.
2. **Coat `DFR-15088` first:**
   * Mask the **top openings** of the female headers and the **wire-entry & screw tops** of the 4-pin ARK terminal with Kapton or painter's tape.
   * Spray **2 light even coats** (`15–20 cm` distance, `15–20 min` dry time between coats) across the entire soldered underside and exposed top copper.
3. **Coat the Feather 32u4 & Pololu 2810 separately (optional extra humidity protection):**
   * **MUST mask tightly with tape before spraying:**
     * Micro-USB port (front opening + side slots)
     * White **`JST BAT`** battery socket (both the front plug opening and top slot)
     * **`RST`** tactile pushbutton (acrylic seeping inside freezes the button!)
     * All **male header pins** sticking out the bottom (plug into sacrificial foam or tape them off)
     * Green **Pololu 2810 mechanical slide switch** (must stay permanently **`Off`** and taped over!)
     * Keep `U.FL` antenna pads masked if you ever plan to add an external antenna.
   * Spray 2 thin coats on the exposed SMD components (ATmega32u4, RFM95 edges, resistors, Pololu MOSFET) — avoid pooling — let cure **`≥ 2 hours`** (`24 h` full cure) before peeling tape and re-inserting modules into the `DFR-15088` sockets.

---

## Step 8: Sleep-Current Fault Isolation (`MCP73831` Leak Test) & External Li-Po Charging

If your battery drops faster than expected (`> 5 mV/day` at steady outdoor temperature, or multimeter shows `> 0.3 mA` sleep current):

### 8.1 60-Second Hardware Leak Isolation
1. **Check meter polarity & range:** Put multimeter in **`mA`** range in series with the battery `+` (red) lead; confirm positive reading (`~12–15 mA` during boot/sense, then settling to **`0.10–0.16 mA`** in sleep). *(A large negative reading like `-73 mA` means JST battery leads are reversed — disconnect immediately!)*
2. **Test `GND` → `USB` pin voltage (Micro-USB UNPLUGGED, battery plugged in):**
   * **Healthy Feather:** `0.00–0.15 V` (tiny Schottky reverse leakage only).
   * **Shorted `MCP73831` charger IC:** **`~3.5–4.1 V`** back-feeding onto the `USB` pin!
3. **Test `EN` shorted to `GND` (disables 3.3 V regulator, MCU, and RFM95 completely):**
   * **Healthy Feather:** drops to **`~0.02–0.05 mA`**.
   * **Shorted `MCP73831`:** stays stuck around **`~4.5–5.0 mA`** even with `EN = GND`!
4. **Fix (confirmed live on this node):** Carefully desolder the onboard **`MCP73831`** Li-Po charger IC (the upper 5-pin `SOT-23-5` chip immediately left of the `RST` button). Sleep current drops immediately from **`4.9 mA` → `0.10 mA`** (`100 µA`), and Micro-USB continues to work normally for flashing firmware and Serial Monitor.

### 8.2 Recharging the Li-Po Externally (Required When `MCP73831` Is Removed)
> **Warning:** With `MCP73831` removed, plugging in Micro-USB powers the Feather but **does NOT charge the battery**.

1. **Unplug the white JST battery connector** completely from the Feather.
2. Verify polarity (`Red = +`, `Black = -`) and connect to either:
   * A **CC/CV bench power supply** set to **`4.20 V`** exact, current limit **`0.5–1.0 A`** (`0.2C–0.4C` for the `2500 mAh` cell). Charge at room temperature (`10–30 °C`, **never charge a frozen Li-Po below `0 °C`**!) until current tapers below **`50 mA`**.
   * Or a verified external **1S `4.20 V` TP4056 / Li-Po USB charger** (measure open-circuit output `4.20 V` before connecting — cheap faulty dongles can output `< 1 V` and falsely show green!).

---

## Step 9: Printing & Bolting the v4 One-Piece `360°` Rim Ring + Integrated Saddles (`case_v4_ring.scad`)

![1-Piece Bolted 360° Ring & 0° C-Clamp Gate Detail](docs/images/05_bolted_ring_assembly.jpg)

Replaces the legacy loose 12-piece dovetail ring + 3 standalone rim saddles + 6 zip-ties with **ONE rigid, drop-proof `Ø658 mm` bolted wheel** (`9× 40°` PETG arcs, `9× M5×16` stainless bolts & nuts, `0` zip-ties, `0` supports).

1. **Print the 4 Individual Ring Arc STLs (`./export_stl.sh ring` — 1 model per STL, arrange/clone in Bambu Studio):**
   * **`stl/case_v4_ring_saddle_arc_a.stl` — print `1×`** (`226 × 100 × 52 mm`, `40°` Saddle-Arc A with tangential cable exit facing `0°`).
   * **`stl/case_v4_ring_saddle_arc_plain.stl` — print `2×`** (`226 × 100 × 52 mm`, `160°` Saddle-Arc B & `280°` Saddle-Arc C).
   * **`stl/case_v4_ring_gate_arc.stl` — print `1×`** (`226 × 62 × 42 mm`, `0°` C-Clamp Gate Arc with `46 mm` clear notch bridged underneath by a `45°` arch).
   * **`stl/case_v4_ring_plain_arc.stl` — print `5×`** (`226 × 63 × 33 mm`, fills the remaining `5× 40°` sectors).
   * **Slicer settings:** PETG, `0.20 mm` layers, `4–5` walls, `25%` Gyroid, **`0` supports**, `5 mm` outer brim (`~800–900 g` PETG total).
2. **Bolt Into ONE Solid Wheel on the Lawn (`9× M5×16` Bolts + `9× M5` Hex Nuts):**
   * Arrange all 9 arcs face-down on flat ground: `[Gate 0°] → [Saddle A 40°] → 2× Plain → [Saddle B 160°] → 2× Plain → [Saddle C 280°] → 1× Plain`.
   * Seat each `Z = 0` shear key into the mating arc's pocket, drop an `M5` hex nut into each inner-skirt captive hex pocket, and bolt all 9 radial flanges tight with `M5×16` bolts.
3. **Transfer Your Existing `3×` PVC Spokes (`0` Re-Cutting):**
   * Unbolt your existing `2× 27.0 cm` + `1× 26.0 cm` PVC spokes from the old loose saddles and clamp them into the 3 integrated Saddle-Arcs using the same `3× M5×25` bolts & nuts.
   * **Do NOT screw `c_clamp_arm` to the ring:** `c_clamp_arm` slides with the `57 kg` concrete lid; simply rotate the unified `Ø658 mm` wheel so its `0°` gate aligns with `c_clamp_arm`, and slide the lid closed cleanly.

---

## Step 10: Installing the v4 4-Season Upgrades (`case_v4_upgrades.scad` + `50 mm` XPS Disc)

![Old v3 vs. New v4 Proud-Horn Sensor Cup Cross-Section](docs/images/02_sensor_cup_v4.jpg)

![Top-Mounted Drop-Proof XPS Baffle Cutaway & Cutting Template](docs/images/04_xps_baffle_detail.jpg)

1. **Print the 2 Individual v4 Upgrade STLs (`./export_stl.sh upgrades` — 1 model per STL):**
   * **`stl/case_v4_upgrades_sensor_cup_v4.stl` — print `1×`** (`124 × 45 × 19 mm`, anti-capillary proud-horn `SEN0311` front cup).
   * **`stl/case_v4_upgrades_xps_flange.stl` — print `1×`** (`96 × 96 × 28 mm`, `Ø96 mm` pipe collar supporting the `50 mm` XPS disc).
   * **Slicer settings:** PETG, `0.20 mm` layers, `4–5` walls, `25%` Gyroid, **`0` supports**, `5 mm` outer brim (`~75 g` PETG total).
2. **Cut the `Ø590 × 50 mm` Closed-Cell XPS Disc (`~5 min`):**
   * From a `50 mm` closed-cell XPS (*Styrodur*) board, cut a **`Ø590 mm`** circle (`R = 295 mm`, leaving `~10 mm` easy clearance inside the `Ø610 mm` chimney) and core a centered **`Ø21 mm`** pipe hole (`Ø20 mm` PVC scrap twisted by hand).
3. **Assemble on the Existing `84 cm` PVC Tripod (Zero Re-Wiring):**
   * Unbolt `2× M5×25` on `pvc_bottom_sensor_head`, transfer `SEN0311` (with both factory rubber rings) into `sen0311_front_cup_v4` with neutral-cure silicone in the top-rim groove & `-Y` boot slot *(keep off piezo faces)*, and bolt back on (`~1.2 mm` proud aluminum tips).
   * Undo the top `M5×35` pin on `pvc_tripod_hub`, slide on `xps_baffle_clamp_flange` (`Z = -14 cm`, `1× M5×25`), then the `Ø590 × 50 mm` XPS disc (`Z = -9..-14 cm`).
   * Re-insert the vertical pipe into `pvc_tripod_hub`, replace the top `M5×35` pin, press `xps_baffle_clamp_flange` snugly up against the XPS underside (`~1 cm` below hub), tighten its `M5×25` bolt, and lower the tripod into the chimney.
