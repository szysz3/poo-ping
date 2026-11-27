# PooPing — Next Steps Plan

A bite-sized checklist you can return to whenever you have time. Each phase is independent, so you can pause between phases.

> **Note:** Your current ProtoBoard (no external capacitors or resistors soldered) is electrically safe and lower-leakage for your `2500 mAh` Li-Po at `14 dBm` TX — **no hardware rework is needed**.

---

## Phase 1 — Commit & Push Local Changes *(~2 min)*

Review and push the updated files from your laptop so your Mac Mini can pull them:

```bash
git status
git diff --stat
git add -A
git commit -m "Fix node power/sleep bugs, gateway recovery, backend stale timeout & HA availability"
git push
```

---

## Phase 2 — Flash & Bench-Check the Feather 32u4 Node *(~10 min)*

Target file: [`firmware/pooping_node/pooping_node.ino`](firmware/pooping_node/pooping_node.ino)

- [ ] **Verify hardware before powering:**
  - `82 mm` wire antenna is soldered to `ANT`.
  - Pololu 2810 slide switch is permanently **`Off`**.
- [ ] **Check config constants at top of sketch:**
  - `NODE_ID` = `"septic"`
  - `DEV_MODE` = `0`
  - `TEMP_OFFSET_C` = `7` *(adjust if your room temp reading was off)*
- [ ] **Flash via Arduino IDE** (*Board → Adafruit AVR Boards → Adafruit Feather 32u4*):
  - Click **Upload**, and if USB was already disabled by `DEV_MODE 0`, **single-tap `RESET`** on the Feather right as compiling switches to `Uploading...` (enters the 8 s Caterina bootloader).
- [ ] **30-second deep-sleep current check (critical before sealing the box):**
  - Unplug Micro-USB.
  - Put your multimeter in series on the Li-Po **`+` (red)** lead, set strictly to **`mA` range** *(never `µA`, whose shunt resistance browns out the Feather during TX)*.
  - Observe boot sequence: `5 s` solid red LED → `2` short blinks → 1st ultrasonic read + LoRa TX → deep sleep.
  - Confirm sleep current settles at **`~0.11–0.16 mA`** (~8–10 s after boot).

> **Tip:** If sleep current reads `>0.30 mA`, double-check that `#define DEV_MODE 0` was actually flashed (not `1`) and that Micro-USB is fully unplugged.

---

## Phase 3 — Flash the Heltec WiFi LoRa 32 V3 Gateway *(~5 min)*

Target file: [`firmware/pooping_gateway/pooping_gateway.ino`](firmware/pooping_gateway/pooping_gateway.ino)

- [ ] Ensure the `868 MHz` antenna (`ANT0004`) is attached to the U.FL jack before plugging in USB-C.
- [ ] Optional: keep `OLED_SLEEP_MS = 300000UL` (sleeps screen after 5 min to prevent burn-in; wakes on every LoRa packet or `PRG` button tap), or set to `0` if you want it always on.
- [ ] Upload via Arduino IDE (*Board → esp32 → Heltec WiFi LoRa 32(V3)*).
- [ ] Open Serial Monitor at **`9600` baud** briefly to confirm `# [OK] Listening: 868.125 MHz...` and verify one test packet from the Feather prints valid JSON with `"rssi"` and `"snr"`.
- [ ] Plug the Heltec V3 back into your Mac Mini via USB-C.

---

## Phase 4 — Update the Backend on Your Mac Mini *(~5 min)*

Pull the latest repo on your Mac Mini, then follow whichever deployment mode you use:

### Option A — Docker Compose
- [ ] Update `"stale_after_seconds": 32400` inside your existing `./data/tanks.json` *(Docker preserves `./data/tanks.json` and will not overwrite it automatically)*.
- [ ] Rebuild and restart:
  ```bash
  git pull
  docker compose up -d --build
  ```

### Option B — Native `systemd`
- [ ] Update `"stale_after_seconds": 32400` in `/opt/pooping/tanks.json`.
- [ ] Re-run installer:
  ```bash
  git pull
  bash backend/install_backend.sh
  ```

### Verify Backend
- [ ] Run on the Mac Mini:
  ```bash
  curl -s http://localhost:8000/health | python3 -m json.tool
  curl -s http://localhost:8000/api/pooping | python3 -m json.tool
  ```
- [ ] Confirm `"ok": true` on `/health`, and `"gateway_ok": true`, `"serial_error": null`, valid `distance_mm`, `battery_v`, and `rssi_dbm` on `/api/pooping`.

---

## Phase 5 — Refresh Home Assistant *(~5 min)*

- [ ] Re-fetch the auto-generated REST package so all 14 entities pick up `availability:` templates and `gateway_ok` / `serial_error` attributes:
  ```bash
  curl -s http://<MAC_MINI_IP>:8000/api/homeassistant/package -o /config/packages/pooping.yaml
  ```
  *(Or update your `rest:` block from [`homeassistant/configuration.yaml`](homeassistant/configuration.yaml).)*
- [ ] In Home Assistant: **Developer Tools → YAML → Check Configuration → Reload RESTful Entities**.
- [ ] Optional push alerts ([`homeassistant/dashboard_and_automations.yaml`](homeassistant/dashboard_and_automations.yaml)):
  - Update the high-level automation threshold to `above: 84.9` (so it fires at `85.0%`).
  - Add the new `pooping_septic_stale_alert` automation (notifies you if no telemetry arrives for > 9 hours).

---

## Phase 6 — Final Field Verification *(24 hours after mounting)*

- [ ] Confirm `distance_mm`, `fill_percent`, and `sample_spread_mm` (`< 20 mm`) look sensible in Home Assistant once mounted on the tank.
- [ ] After 24 hours, check the 7-day history graph to confirm:
  - Packets arrive cleanly every ~3.0–3.5 hours (normal ATmega32u4 WDT RC drift).
  - `battery_v` stays flat with no unexpected drop.
  - `rssi_dbm` stays well above `-105 dBm`.
