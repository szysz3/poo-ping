# PooPing — Development Setup & Bring-Up Guide

Brief, step-by-step guide to wire your breadboard rig, solder the simple internal $82\text{ mm}$ wire antenna, flash development firmware, and test LoRa + backend reception directly on your **Ubuntu Server** (no Raspberry Pi needed).

---

## Step 1: Solder the Internal $82\text{ mm}$ Wire Antenna (Do This First!)

> **Never power up the Feather with LoRa enabled without an antenna attached** — reflected RF power can damage the RFM95 transmitter.

1. Cut **`84 mm`** of insulated `22–24 AWG` solid-core wire (e.g., one strand from a Cat5e cable or a male breadboard jumper wire).
2. Strip **`2 mm`** of insulation off **one end** so **`82 mm`** of insulated wire stands free ($\lambda/4$ at $868.125\text{ MHz}$). Cover the far cut tip with a tiny dab of heat-shrink or tape so it can never short anything.
3. On the right edge of the Feather 32u4 RFM95 (behind the silver RFM95 shield), insert the stripped end into the **round `ANT` through-hole** and solder cleanly.
   * Keep the **3 adjacent silver U.FL SMD pads completely clean of solder** so you can still upgrade to a U.FL connector + external antenna later if needed.
4. For bench/tripod testing, point the wire **straight up vertically** (matches the vertical whip on your USB dongle). Later inside `main_enclosure` (`112 mm` inner length), lay it straight along the upper inner PETG wall at least `15–20 mm` away from the metallic Li-Po battery pouch.

---

## Step 2: Breadboard Wiring (7 Jumpers)

Before wiring:
* Set the tiny black mechanical slide switch on the green **Pololu 2810 (`psw04a`)** permanently to **`Off`** (so Feather pin `D5 → ON` controls sensor power).
* Confirm the green Pololu board straddles the breadboard's central ravine (`VIN`/`ON` on top half `f..j`, `VOUT` on bottom half `a..e`).
* **Keep the Li-Po battery unplugged** until Step 3 passes over USB.

### SEN0311 Ribbon Wire Map (Double-Checked)

| SEN0311 Native Wire | Signal | Your DuPont Ribbon | Connect To |
| :--- | :--- | :--- | :--- |
| Red | `VCC` (+3.3 V) | **RED** | Pololu 2810 **`VOUT`** |
| Black | `GND` | **BLACK** | Breadboard **`-` (`GND`)** rail |
| Yellow | `RX` (Mode) | **BLUE** | **LEAVE UNCONNECTED** (floating = Averaging Mode) |
| White | `TX` (Data) | **GREEN** | Feather **`RX`** (Pin `0`) |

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
4. Open [`firmware/pooping_node/pooping_node.ino`](firmware/pooping_node/pooping_node.ino) and confirm line 16 has:
   ```cpp
   #define DEV_MODE 1
   ```
5. Connect the Feather via **Micro-USB** (data cable, not charge-only), select **Tools → Board → Adafruit AVR Boards → Adafruit Feather 32u4**, pick the USB serial port, and click **Upload**.
6. Open **Tools → Serial Monitor** at **`115200` baud**. You should see:
   * **2 short red LED blinks** on boot (RFM95 OK) and `[OK] RFM95 initialized: 868.125 MHz...`
   * Every **5 seconds** (LED flashes briefly during TX):
     ```text
     TX -> {"d":1420,"v":4.21,"t":23,"s":4,"q":0}  (OK)
     ```
   * **Quick sanity checks:**
     * Point sensor at ceiling/floor and move a flat book — `d` changes smoothly in `mm`.
     * Hold your hand `< 30 cm` in front of the eyes — prints `{"d":-2,...,"q":2} (CLOSE_FOULING_<300mm)`.
     * If `d = -1 (SENSOR_TIMEOUT)`: verify Pololu slide switch is **`Off`**, `D5 → ON`, and the **GREEN** sensor wire goes to Feather **`RX`**.
7. **Plug in the Li-Po Battery (Polarity Check First!):**
   * With USB unplugged, confirm with a multimeter in continuity mode on the Feather's `JST BAT` pins: **Right pin (next to the `BAT` header pin) = `+` (RED)** and **Left pin (closest to Micro-USB) = `-` (`GND`, BLACK)**. *(Note: many Akyga / third-party JST-PH leads ship reversed — if Red is on the left, lift the white plastic tabs on the battery plug with a needle and swap the two metal pins one at a time before plugging in!)* Plug into `JST BAT` — amber `CHG` LED lights while charging over USB, and `"v"` reads `~3.7–4.2 V`.

---

## Step 4: Connect & Configure the `E22-900T22S` USB Dongle on Ubuntu Server

On your **Mac running Ubuntu Server** (ensure the black 868 MHz antenna is screwed onto the blue dongle before plugging it in!):

1. **Grant serial permissions (one-time):**
   ```bash
   sudo usermod -aG dialout $USER
   # Log out and back in (or run `newgrp dialout`)
   ```
2. **Verify jumpers on the blue `E22-900T22S` dongle:**
   * **2× Yellow jumpers (right side):** keep in `USRX ↔ LOTX` and `USTX ↔ LORX` (already correct).
   * **Enter Config Mode (Mode 2):** pull the **`M1` black jumper OFF** (leave `M0` jumper **ON**).
3. **Plug dongle into Ubuntu Server USB & find its port:**
   ```bash
   ls -l /dev/serial/by-id/
   # Usually points to /dev/ttyUSB0
   ```
4. **Install `pyserial` and configure `CH 18 = 868.125 MHz`:**
   ```bash
   python3 -m venv /tmp/pooping-dev
   /tmp/pooping-dev/bin/pip install fastapi uvicorn pyserial

   # Read current registers:
   /tmp/pooping-dev/bin/python backend/configure_e22_dongle.py /dev/ttyUSB0 --read

   # Program CH 18 (868.125 MHz), 9600 8N1, 2.4 kbps, Transparent Mode:
   /tmp/pooping-dev/bin/python backend/configure_e22_dongle.py /dev/ttyUSB0 --configure
   ```
5. **Switch back to Normal Mode (Mode 0) & test live RF reception:**
   * Unplug the dongle, **reinstall the `M1` black jumper** (so **both `M0` & `M1` are ON**), plug it back in, and run:
   ```bash
   /tmp/pooping-dev/bin/python backend/configure_e22_dongle.py /dev/ttyUSB0 --monitor
   ```
   * With the Feather transmitting every 5 s nearby, watch whether JSON lines appear in `--monitor`.

> **Important RF Compatibility Note (`RFM95 [SX1276]` ↔ `E22-900T22S [SX1262 UART]`):**
> The blue dongle uses EBYTE's `E22-900T22S` UART firmware, which wraps packets in Ebyte's internal framing designed for E22-to-E22 links. If `--configure` succeeds cleanly and the Feather blinks on every 5 s TX, **yet `--monitor` stays completely blank** across different air rates (`--air-rate 2.4k`, `4.8k`, `9.6k`), that confirms Ebyte's closed-source firmware rejects raw SX1276 frames. In that case, stop debugging code — the clean hardware fix is plugging a cheap **SX1276/RFM95 USB receiver** (e.g., a second Feather 32u4 RFM95 or ESP32-SX1276 running a 20-line LoRa-to-USB serial bridge) into your Ubuntu Server, which works out of the box with `pooping_backend.py`.

---

## Step 5: Run the Backend on Ubuntu Server

### Interactive Development Run
```bash
SERIAL_PORT=/dev/ttyUSB0 \
STATE_FILE=./dev_state.json \
DIST_EMPTY_MM=2500 \
DIST_FULL_MM=1000 \
/tmp/pooping-dev/bin/uvicorn --app-dir backend pooping_backend:app --host 0.0.0.0 --port 8000
```

In a second terminal on Ubuntu Server:
```bash
curl -s http://localhost:8000/api/pooping | python3 -m json.tool
```

### Permanent 24/7 Service on Ubuntu Server (When Ready)
```bash
sudo mkdir -p /opt/pooping
sudo chown $USER:$USER /opt/pooping
cp backend/pooping_backend.py /opt/pooping/
python3 -m venv /opt/pooping/venv
/opt/pooping/venv/bin/pip install fastapi uvicorn pyserial

# Edit User=YOUR_UBUNTU_USER, SERIAL_PORT (use /dev/serial/by-id/...), DIST_EMPTY_MM, DIST_FULL_MM:
sudo cp backend/pooping.service /etc/systemd/system/pooping.service
sudo nano /etc/systemd/system/pooping.service
sudo systemctl daemon-reload
sudo systemctl enable --now pooping.service
```

---

## Step 6: Switch to Production Before Septic Tank Install

1. In [`firmware/pooping_node/pooping_node.ino`](firmware/pooping_node/pooping_node.ino), change **`#define DEV_MODE 1`** back to **`#define DEV_MODE 0`** (restores 3-hour deep sleep + `USBDevice.detach()` for ~11–16 months of battery life).
2. Click **Upload** in Arduino IDE. *(Note: once `DEV_MODE 0` is running and USB is detached, press the Feather's **RESET** button once to enter the 5-second solid-LED USB upload window whenever you want to re-flash.)*
