# PooPing — Next Steps Deployment Checklist

> **Important:** Because LoRa Spreading Factor was upgraded from `SF9` to **`SF7`** (cutting winter TX pulse duration `3×`) and sleep was upgraded to **adaptive `8h → 4h → 2h`**, you must reflash **BOTH** the Feather 32u4 node and the Heltec V3 gateway.

---

## Phase 1 — Commit & Push Updated Repo *(~2 min)*

```bash
git status
git add -A
git commit -m "Upgrade to SF7 + 8h/4h/2h adaptive sleep, fix node/gateway/backend bugs & sync docs"
git push
```

---

## Phase 2 — Flash & Bench-Check the Feather 32u4 Node *(~10 min)*

Target file: [`firmware/pooping_node/pooping_node.ino`](firmware/pooping_node/pooping_node.ino)

- [ ] **Hardware & cleanliness check:**
  - `82 mm` wire antenna is soldered to `ANT`.
  - Pololu 2810 slide switch is permanently **`Off`**.
  - Scrub any flux residue off `DFR-15088` (`BAT`/`A9`/`GND` pads) with `99% IPA` before conformal coating (`Plastik 70`).
  - *(Optional 2.5+ yr upgrade)* Swap Feather `D1` (`MBR120VLSFT1G`) for a low-leakage diode (`BAS16` / `1N4148WS`) to eliminate summer `VBUS` reverse leakage (`150–400 µA` at `45–50 °C`).
- [ ] **Verify constants at top of sketch:**
  - `NODE_ID` = `"septic"`
  - `DEV_MODE` = `0`
  - `LORA_SF` = `7`
  - `TEMP_OFFSET_C` = `7` *(adjust if your room temp reading was off)*
- [ ] **Flash via Arduino IDE** (*Board → Adafruit AVR Boards → Adafruit Feather 32u4*):
  - Click **Upload**, and **single-tap `RESET`** on the Feather right as compiling switches to `Uploading...` (enters the 8 s Caterina bootloader).
- [ ] **15-second deep-sleep current check (before sealing the box):**
  - Unplug Micro-USB completely.
  - Put your multimeter in series on the Li-Po **`+` (red)** lead, set strictly to **`mA` range** *(never `µA`)*.
  - With `VBUS = 0`, the node skips the 5 s USB wait, completes 1st ultrasonic read + `SF7` TX in `~1.5 s`, and enters deep sleep.
  - Confirm sleep current settles at **`~0.11–0.16 mA`** (`~20 °C`).

---

## Phase 3 — Reflash the Heltec WiFi LoRa 32 V3 Gateway (`SF7`) *(~5 min)*

Target file: [`firmware/pooping_gateway/pooping_gateway.ino`](firmware/pooping_gateway/pooping_gateway.ino)

- [ ] Ensure the `868 MHz` antenna (`ANT0004`) is attached to the U.FL jack before plugging in USB-C.
- [ ] Upload via Arduino IDE (*Board → esp32 → Heltec WiFi LoRa 32(V3)*).
- [ ] Open Serial Monitor at **`9600` baud** briefly to confirm:
  - `# [OK] Listening: 868.125 MHz, SF7, BW 125 kHz, CR 4/5, SyncWord 0x12, CRC ON`
  - Power-cycle the Feather once nearby and verify one JSON line arrives with `"n":8` (or `4`/`2`), `"rssi"`, and `"snr"`.
- [ ] Plug the Heltec V3 back into your Mac Mini via USB-C.

---

## Phase 4 — Update the Backend on Your Mac Mini *(~3 min)*

*(Note: `pooping_backend.py` now dynamically scales `stale_after_seconds` to `2.4×` the `"n"` wake hours sent by the node [`4.8 h` / `9.6 h` / `19.2 h` / `57.6 h`], so even an existing `./data/tanks.json` will not false-alarm on 8-hour sleep!)*

### Option A — Docker Compose
```bash
git pull
docker compose up -d --build
```
*(Optional: update `"stale_after_seconds": 68400` inside `./data/tanks.json` so the fallback matches.)*

### Option B — Native `systemd`
```bash
git pull
bash backend/install_backend.sh
```

### Verify Backend
```bash
curl -s http://localhost:8000/health | python3 -m json.tool
curl -s http://localhost:8000/api/pooping | python3 -m json.tool
```
Confirm `"ok": true`, `"gateway_ok": true`, valid `distance_mm`, `battery_v`, `next_wake_hours`, and `rssi_dbm`.

---

## Phase 5 — Refresh Home Assistant *(~3 min)*

- [ ] Re-fetch the auto-generated REST package (adds `next_wake_hours`, `stale_after_seconds` attributes, and `binary_sensor.pooping_septic_gateway_connected`):
  ```bash
  curl -s http://<MAC_MINI_IP>:8000/api/homeassistant/package -o /config/packages/pooping.yaml
  ```
- [ ] In Home Assistant: **Developer Tools → YAML → Check Configuration → Reload RESTful Entities** *(or full restart if adding `rest:` for the first time)*.
- [ ] Optional: update [`homeassistant/dashboard_and_automations.yaml`](homeassistant/dashboard_and_automations.yaml) in `/config/packages/pooping_alerts.yaml`.
