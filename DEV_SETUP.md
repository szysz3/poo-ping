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

### Jumper-by-Jumper Checklist (Standard Breadboard Layout)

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
   * Every **`~6.5–7 seconds`** (`5 s` wait + `~1.4 s` 3-frame ultrasonic read + `0.12 s` LoRa TX; LED flashes briefly during TX):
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

### 4.2 Plug into Your Linux Server & Verify `/dev/ttyUSB0`
1. **Grant serial permissions (one-time, already done if `groups` shows `dialout`):**
   ```bash
   sudo usermod -aG dialout $USER
   newgrp dialout
   ```
2. **Plug the Heltec V3 into your Linux server via USB-C** and find its persistent serial symlink:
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
* Open **`http://<YOUR_SERVER_IP>:8000/api/homeassistant/package`** in your browser to copy the auto-generated Home Assistant YAML.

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

![DFR-15088 1:1 Top Component View and Mirrored Bottom Solder View](docs/images/07_dfr15088_soldering_map.png)

![True 1:1 Enclosure Layout with 3 Flat-Mounted Side-by-Side 3-Pin Wago 221-413 Blocks](docs/images/08_wago_enclosure_wiring.png)

Solderless breadboards develop spring-contact oxidation and micro-dropouts in sub-zero / `100% RH` outdoor weather. Once your node is verified on the breadboard, move it permanently onto the black **`DFR-15088` (`78 × 58 mm`, `20 × 27` grid)** ProtoBoard (rests flat on the 4 wall corbels inside `cad/node_enclosure.scad` and bolts down with `2× M3×6` or `M3×8` screws on the diagonal `(-1,-1)` / `(+1,+1)` corners).

To make removing the entire waterproof case (with electronics + battery inside) effortless while the `SEN0311` sensor and Cat5e cable remain in the septic tank, this layout places the **Pololu 2810 upright inline below the Feather 32u4** (`50.8 + 3.8 + 15.2 = 69.8 mm ≤ 78.0 mm`, matching the breadboard arrangement) — freeing the entire `78 mm` right/`+Y` deck so **`3×` 3-pin horizontal `Wago 221-413` (`18.7 × 18.6 × 8.3 mm`) lever blocks mount `100%` flat side-by-side (`59.1 mm` total)** with **all 9 orange levers facing straight UP** for 1-finger quick-disconnect access.

### 7.1 Key Rules Before Soldering
* **Isolated Pads:** Every hole on `DFR-15088` is an **isolated plated copper pad** — adjacent holes are **NOT** connected like breadboard rows.
* **Single `1×40` Female Header Strip Cut Formula (`16 + 1 + 12 + 1 + 5 + 1 + 4 = 40`):** Pull & snip sacrificial pins **`#17`**, **`#30`**, and **`#36`** with flush cutters to obtain all four exact sockets (`1×16`, `1×12`, `1×5`, `1×4`) from **one** standard `40-pin` `2.54 mm` female header strip so both the Feather 32u4 and Pololu 2810 stay pluggable.
* **Critical 3-Pin `Wago 221-413` Busbar Rule (`1` Separate Wago Block Per Color!):** Inside a 3-pin `Wago 221-413`, **all 3 ports (`Port 1`, `Port 2`, `Port 3`) share ONE internal metal busbar** — **NEVER** plug `Orange`, `Brown`, and `Green` into a single `Wago 221-413`! Use **`3×` separate flat `Wago 221-413` blocks** (one **Orange**, one **Brown**, one **Green**), leaving center **`Port 2` empty** on each block as a finger buffer and live multimeter test socket.

### 7.2 Exact `1:1` Hole-by-Hole Placement & `5`-Wire Underside Soldering (`Cols A..T` × `Rows 1..27`)

Hold `DFR-15088` **vertically (portrait)** on your desk with the tiny **`VCC` silkscreen at Bottom-Left (`A26–A27`)**:

| Component | Cut / Size | Exact `DFR-15088` Coordinates | Orientation & Alignment Notes |
| :--- | :---: | :--- | :--- |
| **Feather Left Socket** | `1×16` female | **`B3` .. `B18`** | Plug Feather into both sockets while tacking `B3, B18, J7, J18` (`0.8"` = 8 pitches apart). |
| **Feather Right Socket** | `1×12` female | **`J7` .. `J18`** | `J7 = BAT` opposite `B7 = A0`; `J18 = SDA` opposite `B18 = IO1`. Micro-USB & `JST` face **Top (`Row 1`)**. |
| **Pololu Left Socket** | `1×4` female | **`C21` .. `C24`** | **Upright `0°`**: `C21/C22 = VOUT`, `C23/C24 = GND`. Leave **`C25` empty** under mechanical slide switch (**set switch to `Off`!**). |
| **Pololu Right Socket** | `1×5` female | **`H21` .. `H25`** | `H21/H22 = VIN`, `H23/H24 = GND`, **`H25 = ON`** (`0.5"` = 5 pitches right of `Col C`). |
| **ARK #1 (`2.54 mm`)** | `1×2` mini-ARK | **`F26` (`NC`), `G26` (`Brown / GND`)** | Wire entry mouths facing **Down (`Row 27` / `+X` M12 gland)**. |
| **ARK #2 (`2.54 mm`)** | `1×2` mini-ARK | **`K26` (`Orange / VOUT`), `L26` (`Green / RX`)** | `3` empty holes (`H26..J26`) separate ARK #1 and ARK #2. |
| **3× Flat `Wago 221-413`** | `18.7 × 18.6 × 8.3 mm` | **Stick flat onto `Cols O..T` (`Rows 3..24`)** | Attach **after** `Plastik 70` cures using `3M VHB` foam or Velcro tape (`+2.4 mm` right overhang, wire mouths facing left toward `Col N`, **all 9 levers facing UP**). |

1. **Solder Female Headers & `2× 2-Pin 2.54 mm` ARK (`320–350 °C`):** Tack corner pins with modules plugged in as alignment jigs, verify flush seating, solder all remaining pins, then **unplug Feather & Pololu** before wiring the underside nets.
2. **Wire the `5` Planar Point-to-Point Nets on the Underside (`0` Wire Crossings!):**
   *(Flip board left-to-right so **`Col T` is on the Left and `Col A` is on the Right** — see Right Panel of diagram `07` above. Use `24 AWG` insulated solid Cat5e strands; poke each stripped `3–4 mm` end into the adjacent empty hole, bend flat onto the target pin, and solder together.)*
   1. **`+3.3V` (`Red`):** Poke into **`C4`** (bend & solder onto Feather `3V` at **`B4`**) → route via `H4` → poke into **`H20`** (solder onto Pololu `VIN` at **`H21`**).
   2. **`Common GND` (`Black/Brown`):** Poke into **`C6`** (solder onto Feather `GND` at **`B6`**) → route `E6 → E24` (bridge `C24–D24–E24` onto Pololu `GND` at **`C24`**) → route `G24 → G25` (solder onto ARK #1 **`G26`**).
   3. **`SENSOR_PWR` (`Yellow`):** Poke into **`I16`** (solder onto Feather `D5` at **`J16`**) → route straight down `Col I` to **`I25`** (solder onto Pololu `ON` at **`H25`**). *(Verify Pololu slide switch at `C25` is **`Off`**!)*
   4. **`Switched VOUT` (`Orange`):** Poke into **`B21`** (solder onto Pololu `VOUT` at **`C21`**) → route `B21 → B27 → K27` (solder onto ARK #2 **`K26`**).
   5. **`UART RX` (`Green`):** Poke into **`A16`** (solder onto Feather `RX / Pin 0` at **`B16`**) → outer loop `A16 → A2 → L2 → L25` (solder onto ARK #2 **`L26`**).
   * *(Optional `-20 °C` `X7R` MLCC buffer capacitors — `< 0.1 µA` leakage, never electrolytic/tantalum; can be added anytime since `Plastik 70` is solder-through):* **`C2` (`22 µF`, `10–16 V` `X7R`)** drops directly into **`F4` (`3V`)** & **`F6` (`GND`)** (`5.08 mm` spacing); **`C1` (`47–100 µF`, `10–16 V` `X7R`)** connects across Feather **`BAT` (`J7`)** & **`GND`**. Pads **`K17 (SCL)`** and **`K18 (SDA)`** stay open for future I²C expansion.
3. **Continuity & Short Check (Modules UNPLUGGED!):** Confirm continuity (`beep`) on `B4↔H21`, `B6↔C24↔G26`, `J16↔H25`, `C21↔K26`, and `B16↔L26`, and confirm **`∞ Ω` (no shorts)** between any pair of `{B4 (3V), C21 (VOUT), J16 (D5), B16 (RX), B6 (GND), J7 (BAT)}`.
4. **Flux Scrub (Mandatory for Microamp Sleep!):** Scrub the soldered underside thoroughly with **`99%` Isopropyl Alcohol (IPA)** and a toothbrush, rinse with clean `99% IPA`, and air-dry `20 min`. Leftover rosin flux absorbs moisture and leaks `0.5–5 mA`!

### 7.3 Safe `Plastik 70` Conformal Coating, Flat Wago Mounting & Field Disconnect

![Plastik 70 Conformal Coating Masking Map and 1-Finger Flat Wago Field Disconnect](docs/images/09_plastik70_and_disconnect.png)

1. **Mask & Spray `Plastik 70` (Before Sticking Wagos, Modules Unplugged!):**
   * **On `DFR-15088`:** Tape tightly over all **4 female header top slot rows** and both **`2-pin 2.54 mm` ARK wire mouths & screws** (`F26–G26`, `K26–L26`). Spray **2 light mist coats** (`15–20 cm`, `20 min` apart) across the soldered underside and top pads.
   * **On Feather 32u4 & Pololu 2810 (optional extra humidity protection):** Press male bottom pins into sacrificial foam/breadboard, tape tightly over **`Micro-USB`**, **`JST BAT`**, **`RST`** button, **`U.FL`** pads, and the **Pololu slide switch** (locked in **`Off`**!), cap the bare tip of your `82 mm` blue antenna wire with `5 mm` heat-shrink, spray 2 thin mist coats, and cure **`≥ 2 hours`** (`24 h` full cure) before peeling tape.
2. **Flat-Mount the `3×` 3-Pin `Wago 221-413` Blocks & Prepare `22 mm → 11 mm` Folded U-Tips:**
   * Stick **`Wago #1` (Orange)**, **`Wago #2` (Brown, middle)**, and **`Wago #3` (Green)** **flat side-by-side** onto `Cols O..T` (`Rows 3..24`, `~1.5 mm` gap between blocks, wire mouths facing left toward `Col N`, **all 9 levers facing straight UP**) using **`3M VHB` double-sided foam** or **low-profile Velcro** tape.
   * **The `22 mm → 11 mm` `24 AWG` Cat5e "Hairpin Fold" *(Never Solder-Tin Wago Tips!)*:** Because `24 AWG` solid Cat5e (`0.205 mm²`) sits right at Wago 221's `0.20 mm²` minimum, strip **`22 mm`** of bare copper and fold it **`180°` flat in half** to **`11 mm × 0.41 mm²`**. This matches Wago's `11 mm` strip gauge, doubles spring grip, and creates a smooth rounded U-nose that slides effortlessly out of the `Ø6.8 mm` M12 rubber seal without snagging. *(Never coat Wago wire tips with solder — solder creeps under spring tension!)*
   * Wire permanent jumpers along the `12.8 mm` `Cols K..N` channel from **`K26` (`Orange`) → `Wago #1 Port 1`**, **`G26` (`Brown`) → `Wago #2 Port 1`**, and **`L26` (`Green`) → `Wago #3 Port 1`** (`Port 2` stays empty on all three blocks).
   * On the tank Cat5e cable end: strip `80 mm` of grey jacket, clip the **4 white-striped wires** flush under a `15 mm` heat-shrink cuff (`OD ≤ 5.6 mm`), cap `25 mm` unstripped **Blue** (`SEN0311 RX`, floating = `300 ms` Averaging Mode) with closed heat-shrink, and give **Orange**, **Brown**, and **Green** (`65 mm` insulated + `11 mm` folded bare U-tips).
3. **30-Second Tank-Side Case Removal (While Sensor Stays in Tank):**
   * Pop off `solar_shield` (`0` screws) → unscrew `4× M3×10` lid screws → with **one fingertip**, flip straight UP **`Port 3` (right lever)** on `Wago #1 (Orange)`, `Wago #2 (Brown, middle)`, and `Wago #3 (Green)` (`Port 1` stays locked!) → loosen the IP68 `M12×1.5` outer dome nut `1–1.5` turns by hand and pull the Cat5e tail smoothly out → slip a small zip-lock bag + rubber band over the outdoor cable tip on `c_clamp_arm` → slide `main_enclosure` `8 mm` off its `2× M5` keyholes and carry the entire box indoors!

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

### 8.3 Optional Low-Power Mod (`~69–108 µA` Average)

The stock Feather averages `~140–200 µA` over four seasons. Three changes bring that down to `~69–108 µA`. None of them is needed for normal use.

| Where the current goes | Stock | After the mod |
| :--- | :---: | :--- |
| `AP2112K` regulator (`~55 µA`), `A9` battery divider (`~20 µA`), Li-Po protection (`~4 µA`) | `~80–95 µA` | Replace the `200 kΩ` divider with `1 MΩ` in total |
| Feather `D1` (`MBR120VLSFT1G`) reverse leakage | `~15–40 µA` at `20 °C`, `~150–400 µA` at `45–50 °C` | `< 0.1 µA` with a `BAS16` or `1N4148WS` in its place |
| ATmega32u4 sleep, watchdog and `2.6 V` brown-out detector (`efuse 0xCB`) | `~25 µA` | `~4.8 µA` with the brown-out detector off (`efuse 0xFF`) |
| Pololu 2810 off, `SEN0311` unpowered | `< 0.2 µA` | No change |
| Measuring and sending, averaged over an `8 h` cycle | `~0.8 µA` | No change |

* **`D1` diode:** gives the most in summer, because the stock Schottky diode leaks more as the box heats up.
* **`1 MΩ` divider:** the ADC then reads a much higher source resistance, so compare the reported `battery_v` with a multimeter afterwards.
* **Brown-out fuse:** changing it needs an ISP programmer; the USB bootloader cannot write fuses. Without the detector the chip can misbehave as the battery runs flat, so keep the low-battery hibernation enabled.

---

## Step 9: Printing & Bolting the `360°` Rim Ring & Integrated Saddles (`cad/rim_ring.scad`)

![1-Piece Bolted 360° Ring & 0° C-Clamp Gate Detail](docs/images/05_bolted_ring_assembly.jpg)

![Ring Centering & Irregular-Brick Alignment Mechanics](docs/images/06_ring_centering_mechanics.jpg)

Designed for **irregular `58–60 cm` (`56.5–62 cm`) brick-extended chimneys**: an undersized **`Ø560 mm` inner drop skirt** clears tight `58 cm` brick pinch points by `10 mm/side`, a full-height closed **`10.4 mm` sandwich `Ø680 mm` outer flange** overlaps `40–50 mm` onto the brick rim all `360°` (`0.6 mm` relief below the `11.0 mm` saddle feet, `0` zip-ties, `0` supports), and **`3×` radial `M5×35` brick-centering jacking bolts** (1 per Saddle-Arc at exact `120°`) lock the ring dead-center against uneven bricks.

1. **Print the 4 Individual Ring Arc STLs (`./export_stl.sh ring` — 1 model per STL, arrange/clone in your slicer):**
   * **`stl/ring_saddle_arc_a.stl` — print `1×`** (`233 × 113 × 55 mm`, `40°` Saddle-Arc A with tangential cable exit facing `0°` + radial `M5` centering boss).
   * **`stl/ring_saddle_arc_plain.stl` — print `2×`** (`233 × 113 × 55 mm`, `160°` Saddle-Arc B & `280°` Saddle-Arc C + radial `M5` centering bosses).
   * **`stl/ring_gate_arc.stl` — print `1×`** (`233 × 95 × 42 mm`, `0°` C-Clamp Gate Arc with `46 mm` clear notch bridged underneath by a `45°` arch).
   * **`stl/ring_plain_arc.stl` — print `5×`** (`233 × 96 × 28 mm`, full-height closed `10.4 mm` sandwich plain arcs).
   * **Slicer settings:** PETG, `0.20 mm` layers, `5` walls, `6` top/bottom, `25–30%` **Gyroid** *(do not use `100%` infill — causes warping on long arcs)*, **`0` supports**, `5 mm` outer brim (`~880–940 g` PETG total).
2. **Bolt Into ONE Solid Wheel on the Lawn (`9× M5×16` Bolts + `9× M5` Nuts + `3× M5×35` Centering Bolts & Nuts):**
   * Arrange all 9 arcs face-down clockwise: `[Gate 0°] → [Saddle A 40° (cable exit pointing at Gate)] → 2× Plain → [Saddle B 160°] → 2× Plain → [Saddle C 280°] → 1× Plain`.
   * Seat each `Z = 0` shear key into the mating arc's pocket, drop an `M5` hex nut into each lug's captive hex pocket, and bolt all 9 flanges tight with `M5×16` bolts.
   * Drop `1× M5` hex nut straight down into the vertical trapped nut slot on each of the `3` Saddle-Arc radial bosses (`θ = 8°`) and thread `1× M5×35` (or `M5×40`) bolt through from the inside (retracted flush for now).
3. **Fit the `3×` Horizontal PVC Spokes (`24.7 cm` / `24.5 cm`) & Lock Against Bricks:**
   * Trim your horizontal PVC spokes to **`2× 24.7 cm`** (Saddles B & C) and **`1× 24.0–24.5 cm`** (Saddle A) — stop-to-stop is `249.0 mm` exact (`265 mm` saddle stop − `16 mm` hub stop) — and clamp into the 3 Saddle-Arcs using `3× M5×25` bolts & nuts.
   * Lower the unified ring into the irregular `58–60 cm` chimney, align the `0°` Gate Arc with `c_clamp_arm` (do **NOT** screw `c_clamp_arm` to the ring), then turn the **`3×` radial `M5×35` bolts** outward from inside the chimney (`~10 mm` out on `58 cm` bricks, `~20 mm` out on `60 cm` bricks) until each bolt tip gently kisses the brick wall — locking the ring dead-center so sliding the `57 kg` lid cannot shift it.

---

## Step 10: Installing the Proud-Horn Sensor Cup & `50 mm` XPS Thermal Baffle (`cad/sensor_cup_and_baffle.scad`)

![4-Season Chimney & Thermal Vault Architecture](docs/images/chimney_architecture.jpg)

![Proud-Horn Sensor Cup Cross-Section](docs/images/sensor_cup_cross_section.jpg)

![Top-Mounted Drop-Proof XPS Baffle Cutaway & Cutting Template](docs/images/04_xps_baffle_detail.jpg)

1. **Print the 2 Sensor & Baffle STLs (`./export_stl.sh baffle` — 1 model per STL):**
   * **`stl/sensor_cup.stl` — print `1×`** (`124 × 45 × 19 mm`, anti-capillary proud-horn `SEN0311` front cup).
   * **`stl/xps_flange.stl` — print `1×`** (`96 × 96 × 28 mm`, `Ø96 mm` pipe collar supporting the `50 mm` XPS disc).
   * **Slicer settings:** PETG, `0.20 mm` layers, `4–5` walls, `25%` Gyroid, **`0` supports**, `5 mm` outer brim (`~75 g` PETG total).
2. **Cut the `Ø555–560 × 50 mm` Closed-Cell XPS Disc (`~5 min`):**
   * From a `50 mm` closed-cell XPS board, cut a **`Ø555–560 mm`** circle (`R = 278–280 mm`, matching the `Ø560 mm` ring opening so it clears the narrowest `58 cm` brick pinch point by `~10 mm/side`) and core a centered **`Ø21 mm`** pipe hole (`Ø20 mm` PVC scrap twisted by hand).
3. **Assemble on the `84 cm` PVC Tripod:**
   * Seat `SEN0311` (with both factory rubber rings) into `sensor_cup` with neutral-cure silicone in the top-rim groove & `-Y` boot slot *(keep off piezo faces)*, and bolt onto `pvc_sensor_head` via `2× M5×25` (`~1.2 mm` proud aluminum tips).
   * Slide `xps_flange` (`Z = -14 cm`, `1× M5×25`) and the `Ø555–560 × 50 mm` XPS disc (`Z = -9..-14 cm`) onto the vertical drop pipe below `pvc_hub`, pin the pipe into `pvc_hub` with the top `M5×35` bolt, snug `xps_flange` up against the XPS underside (`~1 cm` below hub), tighten its `M5×25` bolt, and lower the tripod into the chimney.
