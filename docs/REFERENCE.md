# PooPing API and Telemetry Reference

The backend ([`backend/pooping_backend.py`](../backend/pooping_backend.py)) listens on port `8000` and has no authentication, so keep it on your private network.

| Endpoint | Returns |
| :--- | :--- |
| `GET /api/pooping` | The default tank as JSON |
| `GET /api/tanks` | All tanks, plus `serial_port` and `serial_error` of the gateway |
| `GET /api/tanks/{tank_id}` | One tank as JSON |
| `GET /api/homeassistant/package` | Home Assistant `rest:` YAML for every tank in `tanks.json` |
| `GET /health` | Backend and gateway state |

## 1. Firmware Quality Code (`q`) → `signal_quality`

| Firmware `q` | Firmware `d` | Backend `signal_quality` | Meaning |
| :-: | :-: | :--- | :--- |
| **`0`** | `120..4499` mm | `ok` | Clean 3-frame median with spread `≤ 80 mm` (`MAX_SPREAD_MM`). |
| **`1`** | `120..4499` mm | `noisy_spread` | Valid echoes received, but max–min spread across the 3-frame burst exceeded `80 mm` (turbulence, foam, or condensation jitter). |
| **`2`** | `-2` | `close_fouling` | Median echo `< 120 mm` (`MIN_VALID_DIST_MM`) — droplet or spiderweb directly on the ultrasonic eyes (rejected so it never fakes `100% FULL`). |
| **`3`** | `-1` | `timeout` | Zero valid UART frames received from `SEN0311` across both bursts (power/wiring/disconnected sensor fault). |
| **`4`** | `-1` | `low_battery_hibernate` | Resting battery voltage dropped below **`3.42 V`** (`3.32 V` when `< 0 °C`) for 2 consecutive wakes — node skipped ultrasonic sensing and entered `24 h` hibernation to protect the Li-Po cell. |
| **`5`** | `-3` | `acoustic_blind` | Valid-checksum `0x0000`/out-of-range frames received from `SEN0311` — proves Pololu 2810, cable, and sensor MCU are alive, isolating the fault strictly to water droplets/frost/foam damping the ultrasonic eyes. |

## 2. Backend `status` (`sensor.pooping_septic_status`)

| `status` value | Source / Precedence | Meaning & Behavior |
| :--- | :--- | :--- |
| **`ok`** | Packet (`q = 0`) | Clean reading accepted; `distance_mm`, `fill_percent`, and volumes updated. |
| **`ok_noisy`** | Packet (`q = 1`) | Reading accepted, but acoustic spread was `> 80 mm` and jump wasn't suspicious. Increments `consecutive_errors`. |
| **`suspect_spike`** | Backend filter | Sudden upward level jump (`> 550 mm` when clean, or `> 120 mm` when noisy) held for 1 cycle (`pending_spike_mm`) until confirmed by the next wake. Preserves last good `distance_mm`. |
| **`close_fouling`** | Packet (`q = 2`) | Echo `< 120 mm` (droplet/cobweb on eyes). Preserves last good `distance_mm` and increments `consecutive_errors`. |
| **`acoustic_blind`** | Packet (`q = 5`) | Sensor UART & power healthy, but piezo eyes damped by droplets/frost/foam (`0x0000` frames). Preserves last good `distance_mm` and increments `consecutive_errors`. |
| **`sensor_error`** | Packet (`q = 3` or invalid `d`) | Zero valid UART frames received (wiring/power/sensor fault). Preserves last good `distance_mm` and increments `consecutive_errors`. |
| **`low_battery_hibernate`** | Packet (`q = 4`) | Node conserving battery in `24 h` sleep (`< 3.42 V`, or `< 3.32 V` below `0 °C`). Preserves last good `distance_mm` and does **not** increment `consecutive_errors`. |
| **`waiting_for_first_packet`** | Initial boot | Backend started with no saved `last_state.json` and hasn't received a packet yet. |
| **`serial_error: <msg>`** | USB error (before 1st packet) | USB serial port to Heltec V3 could not be opened before any packet was received. |
| **`gateway_disconnected`** | USB error (after 1st packet) | Heltec V3 USB-C port disconnected/errored while last packet is still fresh (`gateway_ok = false`, `binary_sensor...gateway_connected = off`). |
| **`stale`** | **Highest override** | No packet received within `stale_after_seconds` (dynamically `2.4×` the node's `next_wake_hours`: `4.8 h` / `9.6 h` / `19.2 h` / `57.6 h`). Triggers `pooping_septic_stale_alert`. |

## 3. Backend `sensor_health` (`sensor.pooping_septic_sensor_health`)

| `sensor_health` value | Meaning |
| :--- | :--- |
| **`unknown`** | No packets received yet. |
| **`healthy`** | Last measurement was clean (`q = 0`, resetting `consecutive_errors = 0`). Also preserved during `low_battery_hibernate`. |
| **`noisy`** | `1–2` consecutive `ok_noisy` (`q = 1`) cycles. |
| **`suspect_spike`** | `1–2` consecutive unconfirmed upward jump rejections. |
| **`degraded`** | `1–2` consecutive `close_fouling` (`q = 2`), `acoustic_blind` (`q = 5`), or `sensor_error` (`q = 3`) cycles. |
| **`needs_cleaning`** | **`≥ 3` consecutive** error, fouling, noisy, or spike cycles (`fouling_alert_cycles`). Flips `binary_sensor.pooping_septic_sensor_cleaning_needed` to **`on`**. |

## 4. Key Diagnostic JSON Fields

| JSON Field | Source | Meaning |
| :--- | :--- | :--- |
| `distance_mm`, `fill_percent`, `volume_liters`, `remaining_liters` | Computed | Latest accepted level reading & tank volumes from `tanks.json` calibration (`1720 / 220 mm`, `10,000 L`). Held on `sensor_error` / `close_fouling` / `low_battery_hibernate`. |
| `battery_v`, `battery_percent` | Firmware `v` (16× ADC) | Resting 3-decimal Li-Po open-circuit voltage (`V`) and temperature-independent 1S Li-Po lookup `%`. |
| `battery_mv_per_day` | Backend OLS slope | Rolling linear-regression battery drain rate (`mV/day`, populated after ≥ 3 wakes spanning ≥ 24 h). `< 3 mV/day` at steady temp = zero hardware leak. |
| `enclosure_temp_c` | Firmware `t` | Internal ATmega32u4 die temperature (`°C`, calibrated via `TEMP_OFFSET_C`). |
| `sample_spread_mm` | Firmware `s` | Max − min ultrasonic spread (`mm`) across the 3-frame burst (`null` on timeout/fouling). |
| `rssi_dbm`, `snr_db` | Heltec V3 gateway | Received `868.125 MHz` LoRa signal strength (`dBm`) & signal-to-noise ratio (`dB`). |
| `last_update`, `last_level_at`, `level_outdated` | Backend | Time of the last packet, time of the last **accepted level reading**, and a flag set when that reading is older than `19 h`. Packets keep arriving while the sensor is blind or the node hibernates, so only `last_level_at` tells you how old the level is. |
| `level_change_mm`, `rapid_fill_alert`, `pending_spike_mm` | Backend filter | Delta vs previous accepted reading, rapid-inflow alert flag (`≥ 120 mm` per wake cycle; the threshold grows with elapsed time after gaps over `9 h`, and a return to the level before a false far echo is ignored), and unconfirmed jump held for 1-cycle confirmation. |
| `wake_count`, `unexpected_reboots` | Firmware `c` / Backend | Monotonic boot-session wake counter; if `c` resets to `1` unexpectedly, `unexpected_reboots` increments (spots brownouts or manual resets). |
| `next_wake_hours`, `stale_after_seconds` | Firmware `n` / Backend | Node's scheduled next deep sleep (`8` / `4` / `2` / `24 h`) and dynamic staleness deadline (`2.4×` `next_wake_hours`). |
| `gateway_ok`, `serial_error` | Backend serial thread | Live USB-C connection state to the Heltec V3 gateway (`false` + error string if unplugged). |

## 5. Settings in `tanks.json`

Changes apply on the next request or packet, with no restart. A file with a syntax error is ignored and the previous settings stay active.

| Key | Default | Meaning |
| :--- | :---: | :--- |
| `name` | tank id | Prefix for the Home Assistant entity names |
| `dist_empty_mm`, `dist_full_mm` | `1720`, `220` | Distance from the sensor to the liquid at 0% and 100% |
| `capacity_liters` | `10000` | Used for the volume and remaining-space figures; `null` hides them |
| `rapid_fill_alert_mm` | `120` | Rise within one wake cycle that triggers the rapid-fill alert; `null` turns it off |
| `max_jump_up_mm` | `550` | A larger rise is held until the next reading confirms it; `null` turns it off |
| `riser_bypass_margin_mm` | `0` | Skips that check while the level is within this distance of full, for tanks that narrow at the top |
| `fouling_alert_cycles` | `3` | Bad readings in a row before "cleaning needed" |
| `stale_after_seconds` | `68400` | Fallback for "stale" when the node has not announced its next wake |
