import json
import os
import threading
import time
from datetime import datetime, timezone
from pathlib import Path
from typing import Optional
import serial
from fastapi import FastAPI

DIST_EMPTY_MM = int(os.getenv("DIST_EMPTY_MM", "2000"))
DIST_FULL_MM = int(os.getenv("DIST_FULL_MM", "300"))
# Single-cycle (3h) upward level rise threshold that immediately triggers rapid_fill_alert (running toilet / forgotten open tap)
RAPID_FILL_ALERT_MM = int(os.getenv("RAPID_FILL_ALERT_MM", "120"))
# Maximum plausible single-cycle upward jump inside main 10m3 tank body (covers up to ~15 L/min full-blast leak;
# automatically bypassed once liquid is within 150mm of DIST_FULL_MM where the narrow 60cm riser neck fills rapidly)
MAX_JUMP_UP_MM = int(os.getenv("MAX_JUMP_UP_MM", "550"))
# Number of consecutive fouled/noisy/error cycles before sensor_health escalates to "needs_cleaning"
FOULING_ALERT_CYCLES = int(os.getenv("FOULING_ALERT_CYCLES", "3"))
SERIAL_PORT = os.getenv("SERIAL_PORT", "/dev/ttyUSB0")
BAUD_RATE = int(os.getenv("BAUD_RATE", "9600"))
STATE_FILE = Path(os.getenv("STATE_FILE", "/opt/pooping/last_state.json"))
# Mark sensor stale if more than 7 hours (25200s = >2 missed 3h cycles) elapse without a packet
STALE_AFTER_SECONDS = int(os.getenv("STALE_AFTER_SECONDS", "25200"))

QUALITY_LABELS = {
    0: "ok",
    1: "noisy_spread",
    2: "close_fouling",
    3: "timeout",
}

PERSISTED_KEYS = (
    "distance_mm",
    "fill_percent",
    "battery_v",
    "battery_percent",
    "enclosure_temp_c",
    "sample_spread_mm",
    "signal_quality",
    "rssi_dbm",
    "snr_db",
    "level_change_mm",
    "rapid_fill_alert",
    "consecutive_errors",
    "sensor_health",
    "pending_spike_mm",
    "last_update",
    "status",
)

app = FastAPI(title="PooPing LoRa REST API")
state_lock = threading.Lock()

state = {
    "distance_mm": None,
    "fill_percent": None,
    "battery_v": None,
    "battery_percent": None,
    "enclosure_temp_c": None,
    "sample_spread_mm": None,
    "signal_quality": None,
    "rssi_dbm": None,
    "snr_db": None,
    "level_change_mm": None,
    "rapid_fill_alert": False,
    "consecutive_errors": 0,
    "sensor_health": "unknown",
    "pending_spike_mm": None,
    "last_update": None,
    "status": "waiting_for_first_packet",
}


def load_persisted_state() -> None:
    if not STATE_FILE.exists():
        return
    try:
        saved = json.loads(STATE_FILE.read_text(encoding="utf-8"))
        if isinstance(saved, dict):
            with state_lock:
                for key in PERSISTED_KEYS:
                    if key in saved:
                        state[key] = saved[key]
    except Exception:
        pass


def persist_state() -> None:
    try:
        STATE_FILE.parent.mkdir(parents=True, exist_ok=True)
        tmp_path = STATE_FILE.with_suffix(".tmp")
        with state_lock:
            payload = dict(state)
        tmp_path.write_text(json.dumps(payload), encoding="utf-8")
        tmp_path.replace(STATE_FILE)
    except Exception:
        pass


def calc_fill_percent(dist_mm: Optional[int]) -> Optional[float]:
    if dist_mm is None or dist_mm <= 0:
        return None
    clamped = max(DIST_FULL_MM, min(DIST_EMPTY_MM, dist_mm))
    fill = ((DIST_EMPTY_MM - clamped) / (DIST_EMPTY_MM - DIST_FULL_MM)) * 100.0
    return round(fill, 1)


# Realistic low-load 1S Li-Po resting OCV curve (Akyga AKY0156 @ <0.05C)
# Stops at 3.35V (just above Feather 32u4 AP2112K-3.3 LDO brownout under 130mA winter LoRa TX)
LIPO_OCV_CURVE = (
    (4.18, 100),
    (4.10, 90),
    (4.00, 80),
    (3.92, 70),
    (3.85, 58),
    (3.80, 45),
    (3.75, 30),
    (3.70, 18),
    (3.65, 10),
    (3.55, 4),
    (3.45, 2),
    (3.35, 0),
)


def calc_battery_percent(v: Optional[float]) -> Optional[int]:
    if v is None:
        return None
    if v >= LIPO_OCV_CURVE[0][0]:
        return 100
    if v <= LIPO_OCV_CURVE[-1][0]:
        return 0
    for i in range(len(LIPO_OCV_CURVE) - 1):
        v_hi, p_hi = LIPO_OCV_CURVE[i]
        v_lo, p_lo = LIPO_OCV_CURVE[i + 1]
        if v >= v_lo:
            frac = (v - v_lo) / (v_hi - v_lo)
            return int(round(p_lo + frac * (p_hi - p_lo)))
    return 0


def process_packet(payload: dict) -> None:
    dist = payload.get("d")
    vbat = payload.get("v")
    temp = payload.get("t")
    spread = payload.get("s")
    raw_q = payload.get("q")
    rssi = payload.get("rssi")
    snr = payload.get("snr")

    if isinstance(raw_q, (int, float)) and int(raw_q) in QUALITY_LABELS:
        q_code = int(raw_q)
    elif isinstance(dist, (int, float)) and dist > 0:
        q_code = 0
    elif dist == -2:
        q_code = 2
    else:
        q_code = 3

    with state_lock:
        if isinstance(spread, (int, float)) and spread >= 0:
            state["sample_spread_mm"] = int(spread)
        else:
            state["sample_spread_mm"] = None
        state["signal_quality"] = QUALITY_LABELS[q_code]

        if not isinstance(dist, (int, float)) or dist <= 0 or q_code in (2, 3):
            # Preserve previous valid distance/fill_percent on fouling or timeout
            state["consecutive_errors"] = int(state.get("consecutive_errors") or 0) + 1
            state["pending_spike_mm"] = None
            state["rapid_fill_alert"] = False
            state["status"] = "close_fouling" if q_code == 2 else "sensor_error"
            state["sensor_health"] = (
                "needs_cleaning"
                if state["consecutive_errors"] >= FOULING_ALERT_CYCLES
                else "degraded"
            )
        else:
            dist_int = int(dist)
            prev_dist = state.get("distance_mm")
            delta_up = (prev_dist - dist_int) if isinstance(prev_dist, int) else 0

            # Auto-bypass jump guard once liquid nears the narrow 60cm concrete riser neck
            in_riser_neck_zone = isinstance(prev_dist, int) and prev_dist <= (DIST_FULL_MM + 150)
            is_huge_jump = isinstance(prev_dist, int) and (not in_riser_neck_zone) and (delta_up > MAX_JUMP_UP_MM)
            is_noisy_jump = (q_code == 1) and isinstance(prev_dist, int) and (delta_up > RAPID_FILL_ALERT_MM)

            pending = state.get("pending_spike_mm")
            confirms_pending = isinstance(pending, int) and abs(dist_int - pending) <= 120

            if (is_huge_jump or is_noisy_jump) and not confirms_pending:
                state["pending_spike_mm"] = dist_int
                state["consecutive_errors"] = int(state.get("consecutive_errors") or 0) + 1
                state["rapid_fill_alert"] = False
                state["status"] = "suspect_spike"
                state["sensor_health"] = (
                    "needs_cleaning"
                    if state["consecutive_errors"] >= FOULING_ALERT_CYCLES
                    else "suspect_spike"
                )
            else:
                state["pending_spike_mm"] = None
                state["distance_mm"] = dist_int
                state["fill_percent"] = calc_fill_percent(dist_int)
                state["level_change_mm"] = delta_up if isinstance(prev_dist, int) else 0
                state["rapid_fill_alert"] = bool(isinstance(prev_dist, int) and delta_up >= RAPID_FILL_ALERT_MM)

                if q_code == 1:
                    state["consecutive_errors"] = int(state.get("consecutive_errors") or 0) + 1
                    state["status"] = "ok_noisy"
                    state["sensor_health"] = (
                        "needs_cleaning"
                        if state["consecutive_errors"] >= FOULING_ALERT_CYCLES
                        else "noisy"
                    )
                else:
                    state["consecutive_errors"] = 0
                    state["status"] = "ok"
                    state["sensor_health"] = "healthy"

        if isinstance(vbat, (int, float)):
            state["battery_v"] = round(float(vbat), 2)
            state["battery_percent"] = calc_battery_percent(float(vbat))

        if isinstance(temp, (int, float)):
            state["enclosure_temp_c"] = round(float(temp), 1)

        if isinstance(rssi, (int, float)):
            state["rssi_dbm"] = round(float(rssi), 1)

        if isinstance(snr, (int, float)):
            state["snr_db"] = round(float(snr), 1)

        state["last_update"] = datetime.now(timezone.utc).isoformat()


def lora_serial_worker() -> None:
    while True:
        try:
            with serial.Serial(SERIAL_PORT, BAUD_RATE, timeout=2) as ser:
                while True:
                    line = ser.readline().decode("utf-8", errors="ignore").strip()
                    if not line:
                        continue
                    start_idx = line.find("{")
                    end_idx = line.rfind("}")
                    if start_idx != -1 and end_idx != -1 and end_idx > start_idx:
                        try:
                            payload = json.loads(line[start_idx : end_idx + 1])
                        except json.JSONDecodeError:
                            # Ignore corrupted radio frame without resetting serial port
                            continue

                        if isinstance(payload, dict):
                            process_packet(payload)
                            persist_state()
        except Exception as e:
            with state_lock:
                state["status"] = f"serial_error: {str(e)}"
            time.sleep(5)


@app.on_event("startup")
def start_background_listener() -> None:
    load_persisted_state()
    t = threading.Thread(target=lora_serial_worker, daemon=True)
    t.start()


@app.get("/api/pooping")
def get_pooping_status() -> dict:
    with state_lock:
        snapshot = dict(state)

    last_update = snapshot.get("last_update")
    current_status = str(snapshot.get("status") or "")
    if last_update and not current_status.startswith("serial_error") and current_status != "waiting_for_first_packet":
        try:
            dt = datetime.fromisoformat(last_update)
            age_s = (datetime.now(timezone.utc) - dt).total_seconds()
            if age_s > STALE_AFTER_SECONDS:
                snapshot["status"] = "stale"
        except Exception:
            pass

    return snapshot
