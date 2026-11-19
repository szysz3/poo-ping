# PooPing Implementation Documentation: Battery-Powered Septic Tank Level Sensor (LoRa 868.125 MHz + RPi REST + Home Assistant)

## 1. Bill of Materials and System Architecture

**PooPing** consists of an autonomous ultrasonic measurement node mounted on the septic tank lid and a receiving station running on a Raspberry Pi. Using a $2500\text{ mAh}$ Li-Po battery with measurements taken every $3\text{ hours}$ provides approximately $11\text{ to }16\text{ months}$ of operation, accounting for cell capacity loss in winter.

### Core Components (First Batch – On Desk)

| Component | SKU / Part No. | Role in System | Technical Notes |
| :--- | :--- | :--- | :--- |
| Feather 32u4 RFM95 | ADA-13280 | Microcontroller & radio | Requires soldering a U.FL connector |
| Pololu 2810 MOSFET | PLL-04852 | Sensor power cutoff | Mechanical slide switch set permanently to OFF |
| DFRobot SEN0311 | A02YYUW | Ultrasonic distance measurement | Dead zone $\approx 30\text{ mm}$; body $63.1 \times 29.5 \times 12.6\text{ mm}$ ($84.2\text{ mm}$ with ears, $72.6\text{ mm}$ center-to-center hole pitch [$75.9\text{ mm}$ outer], $19.0\text{ mm}$ overall depth) |
| Akyga Li-Po $2500\text{ mAh}$ | AKY0156 | Primary power source | $87.5 \times 51.0 \times 5.2\text{ mm}$; requires changing plug to JST PH $2.0$ |
| JST PH $2.0$ Cable | cabJSTph2p | Feather power plug | Polarity verification required before plugging in |
| Capacitors $100\ \mu\text{F}$ & $100\text{ nF}$ | PAS-00898 / 00210 | Current spike buffering | $2\times 100\ \mu\text{F}$ electrolytic (polarized!) + $2\times 100\text{ nF}$ ceramic |
| ProtoBoard | DFR-15088 | Base board $78 \times 58\text{ mm}$ | $\varnothing 3.5\text{ mm}$ holes; center-to-center spacing: $73.2 \times 52.9\text{ mm}$ ($76.7 \times 56.4\text{ mm}$ outer edge span) |
| u.FL-SMA Pigtail & Antenna | ANT0004 | $868\text{ MHz}$ RF path | Fits internally inside the RF-transparent PETG enclosure (or external via `include_sma_hole = true`) |
| SB Components 26579 | USB LoRa Dongle | Receiver on Raspberry Pi | SX126x UART DTU (Channel $18 = 868.125\text{ MHz}$) |

### Mounting Hardware (Second Batch – Botland Order)

* **U.FL SMD Antenna Connector (UCC-03865):** $2\text{ pcs}$ ($1$ used on the Feather antenna pads, $1$ spare).
* **Female Pin Header $1 \times 40$ $2.54\text{ mm}$ (JUS-20029):** cut into $16\text{-pin}$, $12\text{-pin}$ (Feather), and $4\text{-pin}$ (Pololu) sockets.
* **Screw Terminal Block ARK $2.54\text{ mm}$ 2-pin (KAB-09443):** $2\text{ pcs}$ joined into a 4-pin block for connecting the SEN0311 cable.
* **Brass Threaded Heat-Set Inserts M3 (JUS-22039):** $10\text{ pcs}$ used ($4$ enclosure lid corners + $4$ PCB support corbels + $2$ SEN0311 bracket ear bosses).
* **IP68 M12 Waterproof Cable Gland (KAB-08513):** seals the $\varnothing 4\text{ mm}$ sensor cable pass-through in the $+X$ enclosure wall.

### Fasteners, Sealing & Shop Supplies Checklist

* **A2 / A4 Stainless Steel M3 Screws & Washers:**
  * **$4\times \text{M3} \times 20\text{ mm}$ (or $\text{M3} \times 22\text{ mm}$) socket-head cap screws + $4\times \text{M3}$ washers** (to bolt the ventilated `solar_shield()` canopy + `enclosure_lid` simultaneously onto `main_enclosure`; or $4\times \text{M3} \times 10\text{ mm}$ if installing `enclosure_lid` without `solar_shield`).
  * **$4\times \text{M3} \times 6\text{ mm}$ screws** (to secure the $78 \times 58\text{ mm}$ ProtoBoard onto the 4 internal corbels).
  * **$2\times \text{M3} \times 12\text{ mm}$ screws + $2\times \text{M3}$ washers** (to clamp the 3-layer sensor sandwich: `sen0311_back_cover` + SEN0311 mounting ears + `sen0311_bracket`).
* **5-Piece All-Printed Mechanical Over-the-Edge Center-Reach C-Clamp & 3-Point C-Skid Hardware (`lid_edge_armor`, Zero Glue, Zero Drilling & Zero External Pads):**
  * **$12\times \text{M5}$ A2/A4 stainless steel hex nuts (`DIN 934`)** ($2$ in the center sensor crossbar + $2$ in the under-lid splice joint + $4$ in the top C-clamp leg + $2$ in the Segment 3 Top Enclosure Crossbar + $2$ in the two Clip-On Leveling C-Skids).
  * **$2\times \text{M5} \times 32\text{ mm}$ (or $\text{M5} \times 35\text{ mm}$) A2/A4 stainless steel bolts + M5 washers** (to bolt the standoffs of `sen0311_bracket` onto the $110.0\text{ mm}$-pitch center crossbar of Segment 2).
  * **$2\times \text{M5} \times 20\text{ mm}$ A2/A4 stainless steel bolts + M5 washers** (to bolt Segment 1 and Segment 2 of the under-lid center-reach arm together at your exact chimney center radius: $285\text{ mm}$, $300\text{ mm}$, or $315\text{ mm}$).
  * **$4\times \text{M5} \times 22\text{ mm}$ A2/A4 stainless steel bolts + M5 washers** (bolts Segment 3 Top Enclosure Crossbar onto the Top Leg of Segment 1 and pinches the $55\text{–}60\text{ mm}$ concrete lid edge mechanically).
  * **$2\times \text{M5} \times 16\text{ mm}$ A2/A4 stainless steel bolts** (locks the two printed Clip-On Leveling C-Skids onto the concrete lid edge at $\pm 120^\circ$ so the lid rests level on three $9.0\text{ mm}$-thick PETG sled runners with **zero external rubber pads and zero mortar cutting**).
  * **$2\times \text{M5} \times 14\text{ mm}$ A2/A4 stainless steel pan-head screws ($\le \varnothing 10\text{ mm}$ head)** (threaded into the captive M5 nuts of Segment 3 Top Enclosure Crossbar so `main_enclosure` slides onto its quick-release keyhole slots).
* **Lid Gasket, Corrosion & Summer Solar/Thermal Protection:**
  * **White or Light-Grey PETG filament** for sun-exposed parts (`main_enclosure`, `enclosure_lid`, and `solar_shield`) to minimize solar heat absorption ($\alpha \approx 0.25$ vs. $\approx 0.90$ for black).
  * **$\varnothing 2.4\text{ mm}$ NBR/EPDM O-ring cord** ($\approx 38\text{ cm}$ length, cut with a $45^\circ$ scarf joint and bonded with cyanoacrylate), **OR** print the included `printable_tpu_gasket()` module in TPU 95A, **OR** fill the top-rim groove with neutral-cure sanitary silicone and let cure before closing.
  * **Conformal coating** (e.g., Plastik 70 acrylic spray) or **neutral-cure sanitary silicone** to coat the bottom copper traces of the ProtoBoard against $\text{H}_2\text{S}$ gas.
  * **Closed-cell PE/neoprene foam** ($3\text{–}4\text{ mm}$ thick) + **reflective aluminum foil tape**: apply the reflective aluminum tape to the top flat surface of `enclosure_lid` (underneath `solar_shield`) and press the closed-cell foam into the underside stiffening bays of `enclosure_lid` (above the PCB). Do **not** place thick foam underneath the battery floor—keeping the battery floor coupled to the $4.5\text{ mm}$ baseplate allows the cool concrete septic tank lid to act as a passive geothermal heat sink in summer and a mild heat source ($+4\text{–}8^\circ\text{C}$) in winter.

---

## 2. Six Critical Technical Risks & Edge Cases Solved

1. **Phantom Powering via UART Lines:** The SEN0311 draws $8\text{ to }15\text{ mA}$ when idle. Cutting `VCC` alone with the Pololu 2810 switch is insufficient because an active `Serial1` port on the Feather holds `TX1` (`D1`) at $3.3\text{ V}$, back-powering the sensor through its internal ESD diodes. Before turning off the Pololu switch (`D5 = LOW`), [`pooping_node.ino`](firmware/pooping_node/pooping_node.ino) calls `Serial1.end()` and sets pins `0` and `1` to high-impedance `INPUT`.
2. **Reverse Battery Polarity:** The Feather 32u4 has **no reverse-polarity protection** on its `JST BAT` jack. Before plugging in the soldered `cabJSTph2p` lead, match the red/black wires against the `+` and `-` silkscreen markings next to the Feather's JST socket and verify with a multimeter.
3. **Never Transmit Without an Antenna:** Powering up the RFM95 transmitter or the SB Components 26579 dongle without an $868\text{ MHz}$ antenna attached can permanently damage the RF power amplifier via reflected VSWR. For Phase 1 bench testing before soldering the U.FL SMD jack, solder an $82\text{ mm}$ quarter-wave wire into the `ANT` through-hole pad.
4. **Channel Frequency & Protocol Alignment (`868.125 MHz` vs `868.100 MHz`):**
   * `RadioHead` prepends proprietary headers, so the Feather uses `arduino-LoRa` (Sandeep Mistry) to emit raw LoRa frames.
   * The **SB Components 26579** USB dongle uses an onboard UART-to-LoRa controller whose discrete channels follow $\text{Freq} = 850.125\text{ MHz} + \text{CH} \times 1.0\text{ MHz}$. Channel `18` (`0x12`) is **$868.125\text{ MHz}$** (not $868.100\text{ MHz}$). Both sides are aligned to **$868.125\text{ MHz}$** (`868125E3`), $\text{SF9}$, $\text{BW }125\text{ kHz}$, $\text{CR }4/5$, $\text{SyncWord }0\text{x}12$.
5. **Cold-Weather Li-Po Sag & Electrolytic Capacitor Polarity:**
   * At $-15^\circ\text{C}$, Li-Po internal resistance increases sharply. Two $100\ \mu\text{F}$ electrolytic + $100\text{ nF}$ ceramic capacitor pairs (one across Feather `BAT`/`GND`, one across Pololu `VOUT`/`GND`) buffer the $\sim 130\text{ mA}$ LoRa TX bursts and ultrasonic pings.
   * **Edge Case:** Always connect the negative (`-`) stripe of the $100\ \mu\text{F}$ electrolytic capacitors to `GND`, and bend their leads $90^\circ$ so the capacitor cans lie **horizontally** against the ProtoBoard to clear the enclosure lid.
6. **Non-Destructive SEN0311 JST Plug Extraction & Averaging Mode Safety:**
   * Instead of cutting off the SEN0311's white 4-pin JST PH 2.0 connector, use a needle or hobby knife tip to lift the 4 tiny plastic locking tabs and slide the factory-crimped metal pins out of the housing. Feed the cable through the M12 gland and clamp the metal crimp pins directly into the 4-pin ARK screw terminal (`KAB-09443`)—the factory crimps act as miniature ferrules so the screws do not sever the thin copper strands.
   * Because the SEN0311's `RX` (mode-select) pin has an internal pull-up resistor that defaults to Processed/Averaged mode when floating, `ARK pin 3` (`Yellow` or `Blue` wire) is parked on an **isolated (unconnected) ProtoBoard pad**, preventing any chance of shorting `VOUT` if a cable batch swaps `TX`/`RX` wire colors.

---

## 3. ProtoBoard Wiring & Component Layout

### Physical Layout Rules on the $78 \times 58\text{ mm}$ ProtoBoard (`DFR-15088`)

1. **Feather Orientation:** Position the Feather 32u4 sockets so the **U.FL antenna pad points toward the $+X$ edge** of the board (the side of the enclosure with the SMA bulkhead hole and M12 cable gland). This allows the short U.FL-to-SMA pigtail (`ANT0004`) to reach the $+X$ wall with a gentle, strain-free curve.
2. **ARK Terminal Block Position:** Solder the 4-pin ARK terminal block (`KAB-09443`) along the $+X$ edge of the ProtoBoard with its wire openings facing $+X$ (toward the M12 cable gland).
3. **Pololu 2810 Slide Switch:** Set the mechanical slide switch on the Pololu 2810 permanently to **OFF**.

### Complete Point-to-Point Wiring Table

| Source Point | Destination Point | Connection Purpose |
| :--- | :--- | :--- |
| Li-Po Battery `+` / `-` | Feather `JST BAT` connector | Primary system power |
| $100\ \mu\text{F}$ (`+` to `BAT`, `-` to `GND`) + $100\text{ nF}$ | Feather `BAT` and `GND` pins | Spike buffering during LoRa transmission |
| Feather pin `3V` ($3.3\text{ V}$) | Pololu 2810 pin `VIN` | MOSFET switch input power |
| Feather pin `GND` | Pololu `GND` + ARK pin `2` (Black) | Common ground for system and sensor |
| Feather pin `D5` | Pololu 2810 pin `ON` | Digital sensor power control (`HIGH` = ON) |
| Pololu 2810 pin `VOUT` | ARK pin `1` (Red) | Switched $3.3\text{ V}$ power to SEN0311 `VCC` |
| Isolated ProtoBoard pad (No Connect) | ARK pin `3` (Yellow / Blue `RX`) | Parked floating (internal pull-up enables Averaging Mode) |
| $100\ \mu\text{F}$ (`+` to `VOUT`, `-` to `GND`) + $100\text{ nF}$ | Pololu `VOUT` and `GND` pins | Power filtering during ultrasonic ping |
| Feather pin `0` (`RX1`) | ARK pin `4` (White / Green `TX`) | UART $9600\text{ bps}$ measurement frame reception |

---

## 4. Complete Step-by-Step Build, Flash & Deployment Guide

### Phase 1: Bench Prototyping & 3D Printing (Before Botland Delivery)

1. **Start the 3D Print on Bambu Lab A1:**
   * Open [`case.scad`](case.scad) in OpenSCAD (with `part_to_render = "all"`), press **F6 (Render)**, export as `.stl`, import into **Bambu Studio**, click **Split to Objects**, and print in PETG using the settings in Section 8.
   * *Optional:* If printing the gasket instead of using $\varnothing 2.4\text{ mm}$ O-ring cord, render `part_to_render = "gasket"` and print in **TPU 95A**.
2. **Prepare & Charge the Li-Po Battery:**
   * Plug the unweighted `cabJSTph2p` pigtail into the Feather's `JST BAT` jack and verify which wire aligns with the `+` marking on the Feather PCB.
   * Cut the factory plug off the Akyga `AKY0156` battery **one wire at a time** (never cut both together!).
   * Slide heat-shrink tubing onto the wires, solder red-to-`+` and black-to-`-`, shrink the tubing, verify voltage and polarity with a multimeter, and plug into the Feather with a Micro-USB cable attached to charge the cell.
3. **Solder Male Headers & Temporary Bench Antenna:**
   * Solder the male pin headers to the Feather 32u4 and Pololu 2810.
   * Solder an $82\text{ mm}$ solid-core wire vertically into the round `ANT` through-hole on the Feather (keep the 3 adjacent SMD pads for the U.FL connector completely clean of solder).
4. **Configure Arduino IDE & Flash Bench Firmware:**
   * In Arduino IDE *Preferences*, add `https://adafruit.github.io/arduino-board-index/package_adafruit_index.json` and install **Adafruit AVR Boards** via Boards Manager.
   * Install the **LoRa** (by Sandeep Mistry) and **Low-Power** (by Rocket Scream) libraries.
   * Open [`firmware/pooping_node/pooping_node.ino`](firmware/pooping_node/pooping_node.ino), temporarily set `SLEEP_CYCLES = 2` ($\approx 16\text{ s}$ cycle), select **Adafruit Feather 32u4**, and upload.
   * **Visual Diagnostic Check:** On boot, the Feather's red LED (`D13`) stays solid ON for $5\text{ seconds}$ (the USB re-flashing window), turns OFF, and then **blinks twice** to confirm the RFM95 radio initialized at $868.125\text{ MHz}$. (If it blinks 5 times rapidly in a loop, the radio failed to initialize).
5. **Configure the SB Components 26579 USB Dongle & Test End-to-End Link:**
   * Screw the $868\text{ MHz}$ antenna onto the **SB Components 26579** dongle **before** plugging it into USB.
   * Set the dongle's onboard jumper to **Configuration Mode**, open the configuration utility (`sbcshop/Usb_To_LoRa_Dongle_Software`), and configure:
     * **Channel:** `18` ($850.125 + 18 \times 1.0 = 868.125\text{ MHz}$)
     * **UART Baud Rate:** `9600 bps`, `8N1`
     * **Air Data Rate:** `2.4 kbps`
     * **Mode:** `Transparent Transmission`
   * Move the jumper back to **Normal Mode**, unplug and replug the dongle, and verify on the Raspberry Pi (`minicom -D /dev/ttyUSB0 -b 9600` or running [`backend/pooping_backend.py`](backend/pooping_backend.py)) that JSON packets like `{"d":1240,"v":4.12}` arrive every $16\text{ seconds}$.
   * Once verified, change `SLEEP_CYCLES` back to `1350` ($3\text{ hours}$) in [`pooping_node.ino`](firmware/pooping_node/pooping_node.ino) and re-upload (press **RESET** once to enter the 5-second upload window).

### Phase 2: Final Hardware Assembly (After Botland Delivery)

1. **Install M3 Brass Heat-Set Inserts (`JUS-22039`):**
   * Set your soldering iron to $210^\circ\text{C}\text{–}220^\circ\text{C}$.
   * Press **4 inserts** into the top corner bosses of `main_enclosure`, **4 inserts** into the wall-anchored $45^\circ$ PCB corbels inside `main_enclosure`, and **2 inserts** into the ear-mounting bosses (`75.9 mm` pitch) inside `sen0311_bracket`. Let cool completely.
2. **Solder the U.FL SMD Connector (`UCC-03865`) on the Feather:**
   * Desolder the temporary $82\text{ mm}$ wire from the `ANT` through-hole.
   * Apply flux to the 3 U.FL SMD pads on the Feather, tin one outer `GND` pad, align the U.FL jack with tweezers (making sure the tiny center signal tab faces the signal trace to `ANT`), tack the tinned `GND` pad, then solder the opposite `GND` pad and the center signal pad.
   * **Mandatory Multimeter Check:** Test continuity between the outer metal ring of the U.FL jack and Feather `GND` (should beep), and between the **center pin of the U.FL jack and `GND`** (**must NOT beep / must be open circuit**).
3. **Assemble the ProtoBoard (`DFR-15088`, $78 \times 58\text{ mm}$):**
   * Cut the female header strip (`JUS-20029`) into $16\text{-pin}$, $12\text{-pin}$, and $4\text{-pin}$ sections (sacrifice one pin to the cutter blade on each cut and sand the cut edge smooth).
   * Solder the sockets, the 4-pin ARK terminal block (`KAB-09443`), the two horizontally-bent $100\ \mu\text{F}$ electrolytic capacitors (check `-` stripe to `GND`!), and the two $100\text{ nF}$ ceramic capacitors onto the ProtoBoard according to Section 3.
   * Before plugging in the Feather and Pololu modules, verify continuity of all solder joints and confirm no short between `3V`, `BAT`, `VOUT`, and `GND`.
4. **Verify Deep-Sleep Current Draw:**
   * Plug the Feather and Pololu 2810 (switch in **OFF** position!) into the ProtoBoard sockets and connect the SEN0311 to the ARK block.
   * Connect a multimeter in $\mu\text{A}$ mode in series with the battery `+` lead. After the 5-second boot LED window + first measurement ping (~2 seconds), confirm that deep-sleep current drops to **$150\text{–}300\ \mu\text{A}$**.
5. **Coat the ProtoBoard & Install Hardware into the Enclosure:**
   * Apply conformal coating or a thin layer of neutral-cure sanitary silicone to the bottom solder side of the ProtoBoard (keep the female sockets and ARK screws clean).
   * Mount the M12 cable gland (`KAB-08513`) into the centered $+X$ wall hole of `main_enclosure`. (By default, `include_sma_hole = false` keeps a **single-hole enclosure** because PETG is RF-transparent at $868\text{ MHz}$—secure the `ANT0004` whip antenna along the upper inner wall of the enclosure away from the battery, or set `include_sma_hole = true` in [`case.scad`](case.scad) if you prefer an external SMA bulkhead).
   * Place the Akyga Li-Po battery directly into the $92 \times 56\text{ mm}$ floor retention frame at the bottom of `main_enclosure` (secured with a thin piece of double-sided tape or $1\text{ mm}$ pad so the battery stays thermally coupled through the $4.5\text{ mm}$ floor to the cool concrete septic tank lid in summer), and press $3\text{–}4\text{ mm}$ closed-cell foam into the underside stiffening bays of `enclosure_lid` (plus optional reflective aluminum foil tape on top of `enclosure_lid`).
   * Screw the $78 \times 58\text{ mm}$ ProtoBoard onto the 4 wall-anchored corbels using **$4\times \text{M3} \times 6\text{ mm}$** stainless screws, plug the battery into the Feather, and snap the U.FL pigtail onto the Feather's U.FL jack.

### Phase 3: Septic Tank Installation, RPi Service & Home Assistant

1. **Measure Tank Calibration Constants:**
   * Measure the vertical distance in millimeters from the bottom face of the sensor under the lid to the empty tank floor (`DIST_EMPTY_MM`, e.g., `2000`) and to the maximum full wastewater level (`DIST_FULL_MM`, e.g., `300`—must be at least $100\text{ mm}$ below the sensor face to stay well outside the $30\text{ mm}$ blind zone).
2. **Assemble the 3-Layer Sensor Sandwich & Mechanical Over-the-Edge Center-Reach C-Hanger (`part_to_render = "cable_armor"`):**
   * Seat the SEN0311 face-down into `sen0311_bracket`, run a thin bead of neutral-cure sanitary silicone in the top-rim groove, place `sen0311_back_cover` over the back of the sensor, and fasten the 3-layer sandwich using **$2\times \text{M3} \times 12\text{ mm}$** stainless screws + washers.
   * Drop **$2\times \text{M5}$ stainless hex nuts (`DIN 934`)** into the center crossbar pockets of **Segment 2 (`Center-Reach I-Beam Extension T-Bar`)** and bolt the assembled sensor sandwich (`standoff_h = 24.5 mm`) onto the crossbar using **$2\times \text{M5} \times 32\text{ mm}$** stainless bolts + washers.
   * Press the $\varnothing 4\text{ mm}$ sensor cable along the protected channel of Segment 2 and Segment 1 (`Over-the-Edge C-Clamp`), slide Segment 2's tenon into Segment 1's double-shear splice socket at your exact chimney center radius ($285\text{ mm}$, $300\text{ mm}$, or $315\text{ mm}$ from the outer edge of the lid), and lock the joint with **$2\times \text{M5} \times 20\text{ mm}$** stainless bolts + captive M5 nuts.
3. **Hook the C-Hanger Over the Concrete Lid Edge, Seal the Enclosure & Mount the Solar/UV Canopy:**
   * Choose the **top-right edge** of your $55\text{–}60\text{ mm}$ concrete lid (`IMG_0854.HEIC`) so that when you slide the lid toward the bottom-left to open the tank, the center-mounted sensor and I-beam ribs travel across the open hole without touching the brick chimney wall.
   * Slide the C-clamp jaw of Segment 1 over the **top-right edge** of the $58\text{ mm}$ concrete lid (so the sensor hangs at the exact center of the lid), and clip the two printed **`lid_leveling_skid` C-Skids** onto the concrete lid edge at roughly **$\pm 120^\circ$** from Segment 1 (locking each skid with $1\times \text{M5} \times 16\text{ mm}$ bolt + captive M5 nut). The concrete lid now rests level on three $9.0\text{ mm}$-thick PETG sled runners that glide smoothly across the brick/mortar rim when sliding the lid open or closed—requiring **zero external rubber pads and zero mortar cutting**!
   * Drop **$2\times \text{M5}$ stainless hex nuts** into the pockets of **Segment 3 (`Bolt-On Top Enclosure T-Crossbar`, $100.0\text{ mm}$ pitch)**, bolt Segment 3's forward tongue onto the Top Leg of Segment 1 using **$4\times \text{M5} \times 22\text{ mm}$** stainless bolts (which simultaneously clamp down onto the top of the concrete lid), thread two **$\text{M5} \times 14\text{ mm}$ pan-head screws** into the $100.0\text{ mm}$-pitch nuts of Segment 3, and slide `main_enclosure` onto the screws via its $\pm Y$ keyhole slots!
   * Slide the 4 metal crimp pins out of the SEN0311's white JST PH 2.0 plastic housing, feed the cable from the C-clamp top leg directly into the $+X$ M12 gland (`KAB-08513`), and clamp the 4 wires into the ARK screw terminal (`Pin 1: Red`, `Pin 2: Black`, `Pin 3: Yellow/Blue`, `Pin 4: White/Green`).
   * Tighten the M12 gland dome nut firmly onto the cable jacket, seat the $\varnothing 2.4\text{ mm}$ O-ring / TPU gasket into the top-rim groove of `main_enclosure`, place `enclosure_lid` onto the box, set the ventilated `solar_shield` canopy on top of `enclosure_lid`, and bolt both down simultaneously using **$4\times \text{M3} \times 20\text{ mm}$ (or $\text{M3} \times 22\text{ mm}$)** stainless screws + washers.
4. **Deploy the Raspberry Pi Backend & Home Assistant Integration:**
   * Follow Sections 6 and 7 below to start `pooping.service` with your measured `DIST_EMPTY_MM` / `DIST_FULL_MM` values and add the REST sensors in Home Assistant.

---

## 5. Microcontroller Firmware (Adafruit Feather 32u4 RFM95)

Standalone file: [`firmware/pooping_node/pooping_node.ino`](firmware/pooping_node/pooping_node.ino)

Key features:
* **5-Second Boot Window & LED Diagnostics:** Solid red LED (`D13`) for 5 seconds on reset allows effortless USB re-flashing before `USBDevice.detach()` turns off the USB PLL; **2 short blinks** confirm `LoRa.begin(868125E3)` succeeded (5 rapid blinks in a low-power sleep loop indicate radio hardware failure).
* **3-Sample Median Filter:** Collects 3 checksum-verified UART frames from the SEN0311 and transmits the **median** value, completely rejecting single-ping acoustic reflections.
* **Pre-Charged ADC Battery Measurement:** Performs a dummy `analogRead(VBAT_PIN)` + $5\text{ ms}$ settling delay after waking the ADC from `powerDown` so the $100\text{ k}\Omega / 100\text{ k}\Omega$ divider reads accurately.
* **Zero-Hardware Internal Temperature Telemetry (`readInternalTempC()`):** Reads the ATmega32u4's built-in on-chip silicon temperature sensor (`MUX5..0 = 100111` with internal $2.56\text{ V}$ reference) and transmits `"t"` in $^\circ\text{C}$ alongside `"d"` and `"v"` (`{"d":1240,"v":4.12,"t":26}`) to track summer solar heating and winter freeze inside the enclosure.

---

## 6. Local REST API Backend on Raspberry Pi

Standalone files:
* [`backend/pooping_backend.py`](backend/pooping_backend.py)
* [`backend/pooping.service`](backend/pooping.service)

### Deployment Commands on Raspberry Pi

```bash
# 1. Create directory and virtual environment
sudo mkdir -p /opt/pooping
sudo chown $USER:$USER /opt/pooping
cp backend/pooping_backend.py /opt/pooping/
cd /opt/pooping
python3 -m venv venv
./venv/bin/pip install fastapi uvicorn pyserial

# 2. Find the persistent USB serial path of the SB Components 26579 dongle
ls -l /dev/serial/by-id/

# 3. Install and enable the systemd service (edit DIST_EMPTY_MM, DIST_FULL_MM, and SERIAL_PORT if needed)
sudo cp backend/pooping.service /etc/systemd/system/pooping.service
sudo systemctl daemon-reload
sudo systemctl enable --now pooping.service

# 4. Verify the API response
curl http://localhost:8000/api/pooping
```

---

## 7. Home Assistant Configuration (`configuration.yaml`)

Standalone file: [`homeassistant/configuration.yaml`](homeassistant/configuration.yaml)

Copy the `rest:` block from [`homeassistant/configuration.yaml`](homeassistant/configuration.yaml) into your Home Assistant `configuration.yaml` (replacing `YOUR_RPI_IP` with your Raspberry Pi's IP address), then reload **RESTful Entities** in Home Assistant Developer Tools.

Exposes 6 entities:
* `sensor.pooping_fill_level` (`%`)
* `sensor.pooping_distance` (`mm`)
* `sensor.pooping_battery_voltage` (`V`)
* `sensor.pooping_battery_level` (`%`)
* `sensor.pooping_enclosure_temperature` (`°C`)
* `sensor.pooping_sensor_status` (`ok`, `sensor_error`, `stale`, `waiting_for_first_packet`, plus `last_update` attribute)

---

## 8. 3D Enclosure and Bracket Design for Bambu Lab A1

The **Bambu Lab A1** build plate ($256 \times 256 \times 256\text{ mm}$) fits all four primary parts (`main_enclosure`, `enclosure_lid`, `sen0311_bracket`, and `sen0311_back_cover`) in a single print job (`X ∈ [-84.8, +89.0] mm`, `Y ∈ [-100.0, +112.5] mm`), and [`case.scad`](case.scad) also includes the ventilated double-roof solar/UV canopy (`part_to_render = "shield"`), the 3-segment mechanical center-reach C-clamp hanger kit (`part_to_render = "cable_armor"`), and an optional printable TPU gasket (`part_to_render = "gasket"`).

### Generating `.stl` Files for Bambu Studio

1. Download **OpenSCAD** (`openscad.org`) or use the browser-based **MakerWorld Parametric Model Maker**.
2. Open [`case.scad`](case.scad), select the desired `part_to_render` option (`all`, `enclosure`, `lid`, `shield`, `bracket`, `back_cover`, `cable_armor`, or `gasket`), press **F6 (Render)**, and choose **Export as STL**.
3. Import the generated `.stl` file into **Bambu Studio** and click **Split to Objects** on the top toolbar—all parts lay flat on the build plate and print **100% support-free**.

### Parameters and Modules in [`case.scad`](case.scad)

* **Enclosure Dimensions & Lid-Closing Clearances (`inner_l`, `inner_w`, `inner_h`, `wall`, `bottom_t`, `lid_t`, `inner_r`, `lip_clearance = 0.50`):** Define an internal cavity of $112 \times 72 \times 52\text{ mm}$, reinforced $5.0\text{ mm}$ side walls, $4.5\text{ mm}$ floor thickness, and $5.0\text{ mm}$ lid base thickness. The vertical side-wall stiffening pilasters stop **$6.0\text{ mm}$ below the top rim** with a $45^\circ$ top taper so they never collide with the $4.0\text{ mm}$ inner lid alignment lip.
* **Wall-Anchored 45° PCB Support Corbels (`pcb_hole_dx = 73.2`, `pcb_hole_dy = 52.9`, `pcb_z = 18.0`, `pcb_offset_x = -3.0`):** Sized for the physical $78 \times 58\text{ mm}$ `DFR-15088` ProtoBoard ($76.7 \times 56.4\text{ mm}$ outer hole span minus $\varnothing 3.5\text{ mm}$ hole diameter = **$73.2 \times 52.9\text{ mm}$** center-to-center hole spacing). Four support corbels anchor to the $\pm Y$ side walls and ramp inward at $\sim 45^\circ$ above $z = \text{bottom\_t} + 3.0\text{ mm}$ to support the four M3 heat-set insert bosses at $z = \text{bottom\_t} + 18.0\text{ mm}$. This leaves an unobstructed $92 \times 56\text{ mm}$ floor retention frame for the Akyga `AKY0156` Li-Po battery ($87.5 \times 51.0 \times 5.2\text{ mm}$).
* **Single-Hole vs. Dual-Hole Wall Cutouts (`m12_d`, `m12_wall_t`, `include_sma_hole = false`):** By default, `include_sma_hole = false` produces a **single-hole enclosure** with one centered $\varnothing 12.4\text{ mm}$ M12 cable gland hole (with an internal $\varnothing 21.0\text{ mm}$ locknut recess) on the $+X$ wall, since the $868\text{ MHz}$ antenna can sit inside the RF-transparent PETG enclosure (whereas routing two round cables through one circular M12 gland would leave an unsealable figure-8 gap). Set `include_sma_hole = true` if an external panel-mount SMA hole is desired.
* **Module `enclosure_lid()`:** Features a $5.0\text{ mm}$ base plate, an outer $2.0\text{ mm}$ perimeter drip-skirt overhang ($0.60\text{ mm}$/side clearance), an inner shear-alignment lip ($0.50\text{ mm}$/side clearance) with a cross-rib stiffening lattice and generous corner boss cutouts ($\varnothing 12.8\text{ mm}$), an exposed $0.9\text{ mm}$ O-ring compression tongue, and M3 mounting holes with support-free sequential bridging counterbores.
* **Module `solar_shield()` (5-Sided Ventilated "Solar Chimney" Bell Shroud):** Mounts directly on top of `enclosure_lid()` via the 4 existing corner M3 screws (`M3×20` or `M3×22`), indexing into the lid's $\varnothing 7.0\text{ mm}$ counterbores with 4 integrated $8.0\text{ mm}$ spacer columns and $\varnothing 6.5\text{ mm}$ pilot bosses. Features a $50.0\text{ mm}$ side-wall drop (`shield_side_drop = 50.0`) with a $6.8\text{ mm}$ vertical air channel around all 4 side walls (`shield_overhang = 8.0`) and an extended $+24.0\text{ mm}$ $+X$ porch (`shield_gland_overhang = 24.0`) that completely encloses and shades the $+X$ M12 cable gland and all 4 vertical walls down to the Li-Po battery bay. Bottom cool-air intake arches (plus $\pm Y$ keyhole mounting ear cutouts) and top perimeter hot-air exhaust louvers drive buoyant "solar chimney" airflow upward around the enclosure.
* **Modules `sen0311_bracket()` & `sen0311_back_cover()` (Hermetic $\text{H}_2\text{S}$-Proof & Waterproof 3-Layer Sensor Sandwich):**
  * **Calibrated Ear Hole Pitch (`sensor_ear_pitch = 72.6`) & Pocket Depth (`sensor_box_h = 13.6`):** Derived from the $75.9\text{ mm}$ outer-edge caliper measurement (`IMG_0838`) minus the $\varnothing 3.3\text{ mm}$ ear hole diameter ($75.9 - 3.3 = \mathbf{72.6\text{ mm}}$ center-to-center), with $\pm 0.8\text{ mm}$ slotted M3 clearance holes in `sen0311_back_cover` and a $13.6\text{ mm}$ deep enclosed collar pocket ($1.0\text{ mm}$ extra depth margin).
  * **Fully Enclosed Ear Bays (`sensor_ear_span = 85.2`):** Instead of open end slots, the `sen0311_collar_outer()` wall wraps completely around the $84.2\text{ mm}$ mounting ears (`91.2 × 21.8 mm` outer ear bays), isolating the ears and M3 brass inserts from water and $\text{H}_2\text{S}$ gas.
  * **Front Rubber-Bezel Compression Seal (`bezel_depth = 4.2`):** Sized $0.2\text{ mm}$ shallower than the sensor's $4.4\text{ mm}$ tall rubber transducer bezel rings ($17.0 - 12.6\text{ mm}$) so tightening the two M3 screws compresses the factory rubber bezels like built-in O-rings against the front counterbores.
  * **360° Tongue-and-Groove Seal + Unbroken 360° Outer Drip Skirt + Calibrated $+Y$ Cable Strain-Relief Channel (`cable_boss_w = 11.0`, `cable_boss_protrusion = 3.7`, `standoff_h = 24.5`):** `sen0311_bracket` has a continuous top-rim sealant groove (`1.4 × 1.2 mm`, filled with a thin bead of neutral-cure sanitary silicone during assembly) plus a full-depth $11.0 \times 3.7\text{ mm}$ internal pocket (cut all the way down to the $Z = 6.4\text{ mm}$ floor for the measured $9.9 \times 3.2\text{ mm}$ rectangular cable boss) and a deep $11.0\text{ mm}$ outer U-slot ($Z = 7.8\text{ to }20.0\text{ mm}$) for the $14.5\text{ mm}$ segmented rubber boot. Its M5 standoffs (`standoff_h = 24.5 mm`, reduced by $3.5\text{ mm}$ from $28.0\text{ mm}$ based on the measured $3.7\text{ mm}$ overhang) sit just $0.2\text{ mm}$ proud of `sen0311_back_cover` so the assembled sandwich bolts flat against the C-hanger crossbar.
* **Modules `lid_edge_armor()` & `lid_leveling_skid()` (5-Piece All-Printed Mechanical Center-Reach C-Clamp Hanger & 3-Point C-Skid Kit — Zero Glue, Zero Drilling & Zero External Pads):**
  * **`lid_edge_armor()` (`part_to_render = "cable_armor"`, `lid_thickness = 58.0`, `lid_center_reach = 300.0`):** Generates a complete 5-piece all-printed mounting system on a single $256 \times 256\text{ mm}$ Bambu Lab A1 build plate:
    * **Segment 1 (Over-the-Edge C-Clamp + Load-Bearing Under-Lid Skid Arm):** Printed lying on its side ($Z = 0\text{–}34\text{ mm}$) so continuous PETG perimeter strands wrap unbroken around the C-bends. Hooks over the $58\text{ mm}$ concrete lid edge, spans $165\text{ mm}$ under the lid across the brick/mortar rim on a $9.0\text{ mm}$-thick sled runner with a $45^\circ$ beveled leading nose, and houses the cable in an internal $4.4\text{ mm}$-deep recessed channel.
    * **Segment 2 (Center-Reach Extension T-Bar):** Slides into Segment 1's double-shear splice socket inside the open chimney hole (locked by $2\times \text{M5}$ bolts in a dedicated bolt lane separate from the cable lane), extends to the center of the lid ($R = 300\text{ mm} \pm 15\text{ mm}$), and carries `sen0311_bracket` on two captive M5 stainless nuts at $110.0\text{ mm}$ pitch with a centered cable pass-through slot.
    * **Segment 3 (Bolt-On Top Enclosure T-Crossbar):** Bolts directly onto the Top Leg of Segment 1 via $4\times \text{M5}$ bolts (simultaneously clamping the concrete lid) and offsets the two $100.0\text{ mm}$-pitch M5 keyhole screws $38\text{ mm}$ inward so `main_enclosure` sits completely on the concrete lid with its $+X$ M12 cable gland aligned with the C-clamp cable exit.
    * **Segments 4 & 5 ($2\times$ `lid_leveling_skid()` Clip-On Leveling C-Skids):** Two matching $60.0\text{ mm}$-jaw C-clips with the exact same $9.0\text{ mm}$ bottom skid thickness and beveled sled runner tips as Segment 1. Clipped onto the concrete lid edge at $\pm 120^\circ$ (locked with $1\times \text{M5}$ pinch bolt each), they keep the concrete lid $100\%$ level on 3 printed PETG sled runners without external rubber pads or mortar cutting.

### Recommended Bambu Studio Settings for Bambu Lab A1 (PETG Filament)

1. **Layer & Nozzle:** $0.4\text{ mm}$ nozzle, **0.20 mm Strength @BBL A1** profile (or **0.20 mm Standard**).
2. **Strength Tab (Rigidity & Watertightness):**
   * **Wall loops:** `6` (produces a fully solid wall).
   * **Top / Bottom shell layers:** `6` top layers and `6` bottom layers.
   * **Sparse infill density:** `25%`, **Gyroid** infill pattern.
3. **Filament Settings Tab (Inter-layer Sealing):**
   * **Flow ratio:** increase by about $2\text{ to }3\%$ over the standard profile (e.g., from `0.95` to `0.98`) to seal micro-gaps between extrusions.
   * **Nozzle temperature:** upper range for your PETG filament (typically $240^\circ\text{C}$ to $245^\circ\text{C}$).
   * **Cooling:** limit maximum *Part cooling fan* speed to `30%–40%` (reduced airflow improves PETG layer adhesion).
4. **Others Tab:**
   * **Brim type:** `Outer brim only` with $5\text{ mm}$ width – prevents enclosure corners from warping off the Textured PEI plate.
