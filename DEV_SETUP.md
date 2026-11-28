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
     * If `d = -1 (SENSOR_TIMEOUT)`: verify Pololu slide switch is **`Off`**, `D5 → ON`, and the **GREEN** sensor wire goes to Feather **`RX`**.
7. **Plug in the Li-Po Battery (Polarity Check First!):**
   * With USB unplugged, confirm with a multimeter in continuity mode on the Feather's `JST BAT` pins: **Right pin (next to the `BAT` header pin) = `+` (RED)** and **Left pin (closest to Micro-USB) = `-` (`GND`, BLACK)**. *(Note: many Akyga / third-party JST-PH leads ship reversed — if Red is on the left, lift the white plastic tabs on the battery plug with a needle and swap the two metal pins one at a time before plugging in!)* Plug into `JST BAT` — amber `CHG` LED lights while charging over USB, and `"v"` reads `~3.7–4.2 V`.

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
   * Confirm sleep current settles at **`~0.11–0.16 mA`** at `20 °C`.
