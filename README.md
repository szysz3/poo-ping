<p align="center">
  <a href="https://szysz3.github.io/poo-ping/"><img src="docs/images/web/social-card.jpg" alt="PooPing: know how full the tank is without lifting the lid" width="820" /></a>
</p>

<h1 align="center">PooPing</h1>

<p align="center">
  A battery-powered level sensor for septic and rainwater tanks.<br />
  Ultrasonic measurement, LoRa radio, 3D-printed hardware, Home Assistant. No cloud.
</p>

<p align="center">
  <a href="https://github.com/szysz3/poo-ping/actions/workflows/tests.yml"><img src="https://github.com/szysz3/poo-ping/actions/workflows/tests.yml/badge.svg" alt="Tests" /></a>
  <a href="https://github.com/szysz3/poo-ping/releases/latest"><img src="https://img.shields.io/github/v/release/szysz3/poo-ping?label=release" alt="Latest release" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0-blue" alt="License: GPL-3.0" /></a>
</p>

<p align="center">
  <a href="https://szysz3.github.io/poo-ping/"><b>Project page</b></a> ·
  <a href="DEV_SETUP.md"><b>Build guide</b></a> ·
  <a href="docs/REFERENCE.md"><b>API reference</b></a> ·
  <a href="https://github.com/szysz3/poo-ping/releases/latest"><b>STL files</b></a>
</p>

---

## What it does

A small box on the tank lid wakes up every 2 to 8 hours, measures the distance to the liquid and sends it by radio to a receiver indoors. Home Assistant then shows the fill level, litres and battery, and warns you before the tank is full.

* **Runs for a long time on one charge.** An estimated 14 to 22 months on a 2,500 mAh cell, or 2.3 to 3.3 years on 5,000 mAh.
* **Copes with winter.** An insulating disc and a self-draining sensor cup keep frost and condensation off the sensor in a wet concrete chimney.
* **Tells you when it can't see.** Drops on the sensor, a loose cable, a sudden jump and a silent node are reported as different problems, never as a full tank.
* **Easy to service.** Flip three levers to take the electronics indoors for charging. The sensor stays in the tank.
* **Handles several tanks.** One USB receiver serves them all, and calibration changes apply without a restart.

<table>
  <tr>
    <td width="42%"><a href="docs/images/build_full_assembly.jpg"><img src="docs/images/web/assembly-900.jpg" alt="The complete printed rig: rim ring, three spokes, drop pipe with the sensor at the end, and the node box" /></a></td>
    <td width="28%"><a href="docs/images/ha_dashboard_card.jpg"><img src="docs/images/web/dashboard-560.jpg" alt="Home Assistant on a phone showing the tank at 54.4 percent" /></a></td>
    <td width="30%" valign="top">
      <b>Left:</b> the rig before installation. The ring sits on the chimney rim, the pipe lowers the sensor 84 cm, and the box clamps to the lid.
      <br /><br />
      <b>Middle:</b> the included tank card and dashboard in Home Assistant.
    </td>
  </tr>
</table>

## How it works

```mermaid
flowchart LR
    N["<b>Node on the lid</b><br/>Feather 32u4 RFM95<br/>SEN0311 sensor, Li-Po"]
    G["<b>Gateway indoors</b><br/>Heltec WiFi LoRa 32 V3"]
    B["<b>Backend</b><br/>FastAPI in Docker"]
    H["<b>Home Assistant</b><br/>level, litres, alerts"]
    N -- "LoRa 868 MHz" --> G -- "USB serial" --> B -- "REST" --> H
```

The node takes the middle value of three echoes and sleeps at about 100 µA in between. It wakes every 8 hours below 70% full, every 4 hours up to 83%, and every 2 hours above that or after a bad reading. One packet takes about 125 ms on air (SF7, 14 dBm). The signal has measured between −71 and −82 dBm so far, about 40 dB or more above the receiver's limit.

## What you need

| Part | Used for |
| :--- | :--- |
| Adafruit Feather 32u4 RFM95 (868 MHz) | Node controller and radio |
| DFRobot SEN0311 (A02YYUW) | Waterproof ultrasonic sensor |
| Pololu 2810 | Cuts sensor power during sleep |
| DFR-15088 board, 3× Wago 221-413, 2× M12×1.5 glands | Wiring and quick disconnect |
| 1S Li-Po, 2,500 or 5,000 mAh | Power, see [Battery](#battery) |
| Heltec WiFi LoRa 32 V3 and an 868 MHz antenna | Gateway |
| 20 mm PVC pipe and a 50 mm XPS sheet | Drop pipe and insulation |
| Linux computer with Docker | Backend |

The 14 printed parts are PETG and need no supports. Download them from the [latest release](https://github.com/szysz3/poo-ping/releases/latest), or export them from the OpenSCAD files with `./export_stl.sh`.

The **[build guide](DEV_SETUP.md)** covers wiring, soldering, flashing both boards, printing and installation in ten steps.

## Start the backend

Plug the flashed gateway into a Linux computer and run:

```bash
git clone https://github.com/szysz3/poo-ping.git
cd poo-ping
docker compose up -d --build
curl -s http://localhost:8000/api/pooping | python3 -m json.tool
```

The first start creates `data/tanks.json` with your tank settings. The container owns that file, so edit it with `sudo`.

> [!IMPORTANT]
> The API has no login. Keep port `8000` on your home network and don't expose it to the internet.

<details>
<summary>More than one USB serial device, or no Docker</summary>

**Fix the USB port** so that it stays the same after a reboot:

```bash
echo "SERIAL_PORT=$(ls /dev/serial/by-id/*Silicon_Labs* | head -n1)" > .env
docker compose up -d
```

**Install without Docker** as a systemd service on Ubuntu or Debian. Settings then live in `/opt/pooping/tanks.json`:

```bash
bash backend/install_backend.sh
```

</details>

## Connect Home Assistant

<a href="docs/images/ha_dashboard_desktop.jpg"><img src="docs/images/web/dashboard-week-1200.jpg" alt="Home Assistant on a desktop: the tank card in amber at 72.9 percent, and seven-day charts of the fill level and battery voltage" /></a>

<sub>A week of real readings on a customised dashboard. The included tank card turns amber from 60%, orange from 75% and red from 85%.</sub>

**1. Add the sensors.** The backend writes the configuration for you. Run this in the Home Assistant terminal, using the address of your Linux computer:

```bash
HOST=192.168.1.50
mkdir -p /config/packages
curl -s "http://$HOST:8000/api/homeassistant/package" -o /config/packages/pooping.yaml
```

Make sure `/config/configuration.yaml` loads packages, then check the configuration and restart Home Assistant:

```yaml
homeassistant:
  packages: !include_dir_named packages
```

**2. Add the tank card.** Copy [`pooping-septic-card.js`](homeassistant/www/pooping-septic-card.js) to `/config/www/`. Then go to **Settings → Dashboards → ⋮ → Resources** and add `/local/pooping-septic-card.js` as a JavaScript module.

**3. Add the dashboard.** Paste one of these in the YAML editor:

* [`pooping_tab_card.yaml`](homeassistant/pooping_tab_card.yaml) for a new tab in a dashboard you already have
* [`pooping_dashboard.yaml`](homeassistant/pooping_dashboard.yaml) for a separate dashboard

**4. Add phone alerts (optional).** [`dashboard_and_automations.yaml`](homeassistant/dashboard_and_automations.yaml) has alerts for a tank at 85%, rapid filling, low battery, a dirty sensor, an outdated level and a silent node.

> [!TIP]
> Home Assistant rounds the battery to whole volts. Open **Battery Voltage → ⚙ → Display precision** and choose two decimals.

## Calibrate and add tanks

Set the distance from the sensor to the liquid when the tank is empty and full, and its capacity, in `data/tanks.json`:

```json
{
  "default_tank": "septic",
  "tanks": {
    "septic": {
      "name": "PooPing Septic",
      "dist_empty_mm": 1720,
      "dist_full_mm": 220,
      "capacity_liters": 10000
    }
  }
}
```

The [reference](docs/REFERENCE.md#5-settings-in-tanksjson) lists the other settings, and [`tanks.example.json`](backend/tanks.example.json) shows two tanks.

The node decides how often to wake from its own copy of the distances, so set these in [`pooping_node.ino`](firmware/pooping_node/pooping_node.ino) before flashing a node for a different tank:

| Setting | Value | For a tank with 1800 mm empty, 300 mm full |
| :--- | :--- | :---: |
| `NODE_ID` | The tank's name in `tanks.json` | `"rainwater"` |
| `DIST_MOD_FILL_MM` | empty − 0.70 × (empty − full) | `750` |
| `DIST_HIGH_ALERT_MM` | empty − 0.83 × (empty − full) | `555` |

After adding a tank, fetch the Home Assistant package again.

## Battery

| Cell | Rated down to | Estimated life |
| :--- | :---: | :---: |
| 2,500 mAh Li-Po | −10 °C | 14–22 months |
| 3,500 mAh Molicel INR18650-M35A with protection board | −40 °C | 1.7–2.4 years |
| 5,000 mAh Li-Po (LP105085) | −20 °C | 2.3–3.3 years |

These are calculated from an average draw of 140–200 µA over four seasons. An [optional mod](DEV_SETUP.md#83-optional-low-power-mod-69108-µa-average) brings that down to 69–108 µA. If the battery drains faster than 5 mV a day, use the [leak test](DEV_SETUP.md#step-8-sleep-current-fault-isolation-mcp73831-leak-test--external-li-po-charging).

At 3.42 V (3.32 V below freezing) the node stops measuring and reports once a day to protect the cell.

3.6 V Li-SOCl2 cells such as the ER26500M are **not supported yet**. They read as about 7%, and after the required diode they can fall below that cutoff, so the node would never measure.

## What's in the repository

| Path | Contents |
| :--- | :--- |
| [`firmware/`](firmware/) | Arduino sketches for the node and the gateway |
| [`backend/`](backend/) | FastAPI service, installer and tests |
| [`homeassistant/`](homeassistant/) | Tank card, dashboards, alerts and a sample sensor configuration |
| [`cad/`](cad/) | OpenSCAD sources for the enclosure, rim ring, sensor cup and gateway case |
| [`docs/`](docs/) | Project page, drawings and [API reference](docs/REFERENCE.md) |

Run the backend tests with:

```bash
pip install -r backend/requirements-dev.txt
pytest backend/tests
```

## License

[GPL-3.0](LICENSE), covering the firmware, backend, documentation and CAD files. You can use, change and share it, as long as versions you distribute stay under the same license and include their source.
