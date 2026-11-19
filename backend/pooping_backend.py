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
SERIAL_PORT = os.getenv("SERIAL_PORT", "/dev/ttyUSB0")
BAUD_RATE = int(os.getenv("BAUD_RATE", "9600"))
STATE_FILE = Path(os.getenv("STATE_FILE", "/opt/pooping/last_state.json"))
# Mark sensor stale if more than 7 hours (25200s = >2 missed 3h cycles) elapse without a packet
STALE_AFTER_SECONDS = int(os.getenv("STALE_AFTER_SECONDS", "25200"))

app = FastAPI(title="PooPing LoRa REST API")
state_lock = threading.Lock()

state = {
    "distance_mm": None,
    "fill_percent": None,
    "battery_v": None,
    "battery_percent": None,
    "enclosure_temp_c": None,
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
                for key in ("distance_mm", "fill_percent", "battery_v", "battery_percent", "enclosure_temp_c", "last_update", "status"):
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


def calc_battery_percent(v: Optional[float]) -> Optional[int]:
    if v is None:
        return None
    if v >= 4.15:
        return 100
    if v <= 3.30:
        return 0
    return int(round(((v - 3.30) / (4.15 - 3.30)) * 100))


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

                        dist = payload.get("d")
                        vbat = payload.get("v")
                        temp = payload.get("t")

                        with state_lock:
                            if isinstance(dist, (int, float)) and dist > 0:
                                state["distance_mm"] = int(dist)
                                state["fill_percent"] = calc_fill_percent(int(dist))
                                state["status"] = "ok"
                            else:
                                # Preserve previous valid distance/fill_percent on transient ultrasonic error
                                state["status"] = "sensor_error"

                            if isinstance(vbat, (int, float)):
                                state["battery_v"] = round(float(vbat), 2)
                                state["battery_percent"] = calc_battery_percent(float(vbat))

                            if isinstance(temp, (int, float)):
                                state["enclosure_temp_c"] = round(float(temp), 1)

                            state["last_update"] = datetime.now(timezone.utc).isoformat()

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
    if last_update and snapshot.get("status") == "ok":
        try:
            dt = datetime.fromisoformat(last_update)
            age_s = (datetime.now(timezone.utc) - dt).total_seconds()
            if age_s > STALE_AFTER_SECONDS:
                snapshot["status"] = "stale"
        except Exception:
            pass

    return snapshot
