import json
import logging
import math
import os
import re
import threading
import time
from contextlib import asynccontextmanager
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Optional

import serial
from fastapi import FastAPI, HTTPException, Request
from fastapi.responses import PlainTextResponse

logger = logging.getLogger("pooping")

SERIAL_PORT = os.getenv("SERIAL_PORT", "/dev/ttyUSB0")
BAUD_RATE = int(os.getenv("BAUD_RATE", "9600"))
STATE_FILE = Path(os.getenv("STATE_FILE", "/opt/pooping/last_state.json"))
TANKS_CONFIG_ENV = os.getenv("TANKS_CONFIG", "")

# Legacy single-tank env fallbacks (also override default tank when explicitly set in CLI dev runs)
ENV_DIST_EMPTY = os.getenv("DIST_EMPTY_MM")
ENV_DIST_FULL = os.getenv("DIST_FULL_MM")
ENV_RAPID_FILL = os.getenv("RAPID_FILL_ALERT_MM")
ENV_CAPACITY_L = os.getenv("CAPACITY_LITERS")

QUALITY_LABELS = {
    0: "ok",
    1: "noisy_spread",
    2: "close_fouling",
    3: "timeout",
    4: "low_battery_hibernate",
    5: "acoustic_blind",
}

# Realistic low-load 1S Li-Po resting OCV curve (Akyga AKY0156 @ <0.05C)
# Stops at 3.35V (node enters 24h deep-discharge hibernate below 3.42V)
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

PERSISTED_KEYS = (
    "distance_mm",
    "fill_percent",
    "volume_liters",
    "remaining_liters",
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
    "next_wake_hours",
    "wake_count",
    "unexpected_reboots",
    "battery_samples",
    "last_update",
    "last_level_at",
    "pre_drop_mm",
    "status",
)

MAX_BATTERY_SAMPLES = 24
MIN_BATTERY_SAMPLE_SPACING_S = 3600
RECHARGE_JUMP_V = 0.08

# rapid_fill_alert_mm is the rise allowed within one normal wake cycle: 8h max sleep + AVR WDT cold drift.
# After a longer gap (outage, blind sensor, hibernate) the threshold grows with the elapsed time.
RAPID_FILL_REF_HOURS = 9.0

# A level older than this is reported as level_outdated: 8h max sleep + AVR WDT drift + 1 missed packet.
# Deliberately not stale_after_seconds: that is tunable per tank and may be shorter than one 8h sleep.
LEVEL_OUTDATED_AFTER_S = 68400

# 68400s (19h) fallback accommodates 8h max adaptive sleep + AVR WDT drift + 1 missed packet;
# when firmware sends `"n"` (2/4/8/24h), build_tank_snapshot() scales staleness dynamically (2.4x wake interval).
DEFAULT_TANK_SPEC = {
    "name": "PooPing Septic",
    "dist_empty_mm": 1720,
    "dist_full_mm": 220,
    "capacity_liters": 10000,
    "rapid_fill_alert_mm": 120,
    "max_jump_up_mm": 550,
    "riser_bypass_margin_mm": 0,
    "fouling_alert_cycles": 3,
    "stale_after_seconds": 68400,
}

VALID_TANK_ID_RE = re.compile(r"^[A-Za-z0-9_-]{1,32}$")
VALID_HOST_RE = re.compile(r"^[A-Za-z0-9._:\[\]-]{1,128}$")
MAX_AUTO_TANKS = 16


@asynccontextmanager
async def lifespan(_app: FastAPI):
    with state_lock:
        load_tanks_config(force=True)
    load_persisted_state()
    t = threading.Thread(target=lora_serial_worker, daemon=True)
    t.start()
    yield


app = FastAPI(title="PooPing Multi-Tank LoRa REST API", lifespan=lifespan)
state_lock = threading.Lock()


def _is_num(val: Any) -> bool:
    return isinstance(val, (int, float)) and not isinstance(val, bool) and math.isfinite(val)


def _seconds_since(iso_ts: Any, now_dt: datetime) -> Optional[float]:
    if not isinstance(iso_ts, str):
        return None
    try:
        return max(0.0, (now_dt - datetime.fromisoformat(iso_ts)).total_seconds())
    except Exception:
        return None


config_path: Optional[Path] = None
config_mtime: float = -1.0
default_tank_id: str = "septic"
tank_configs: dict[str, dict[str, Any]] = {}
auto_discovered_configs: dict[str, dict[str, Any]] = {}
tank_states: dict[str, dict[str, Any]] = {}
gateway_serial_error: Optional[str] = None


def _empty_tank_state() -> dict[str, Any]:
    return {
        "distance_mm": None,
        "fill_percent": None,
        "volume_liters": None,
        "remaining_liters": None,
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
        "next_wake_hours": None,
        "wake_count": None,
        "unexpected_reboots": 0,
        "battery_samples": [],
        "last_update": None,
        "last_level_at": None,
        "pre_drop_mm": None,
        "status": "waiting_for_first_packet",
    }


def _discover_config_path() -> Optional[Path]:
    candidates = []
    if TANKS_CONFIG_ENV:
        candidates.append(Path(TANKS_CONFIG_ENV))
    candidates.extend(
        [
            Path("/opt/pooping/tanks.json"),
            Path(__file__).resolve().parent / "tanks.json",
            Path("tanks.json"),
        ]
    )
    for p in candidates:
        if p.exists() and p.is_file():
            return p
    return Path(TANKS_CONFIG_ENV) if TANKS_CONFIG_ENV else None


def _normalize_tank_cfg(tank_id: str, raw: dict[str, Any]) -> dict[str, Any]:
    cfg = dict(DEFAULT_TANK_SPEC)
    cfg["name"] = str(raw.get("name") or tank_id.replace("_", " ").title())
    for key in ("dist_empty_mm", "dist_full_mm", "riser_bypass_margin_mm", "fouling_alert_cycles", "stale_after_seconds"):
        if key in raw and raw[key] is not None:
            cfg[key] = int(raw[key])
    for opt_key in ("capacity_liters", "rapid_fill_alert_mm", "max_jump_up_mm"):
        if opt_key in raw:
            cfg[opt_key] = None if raw[opt_key] is None else int(raw[opt_key])
    return cfg


def load_tanks_config(force: bool = False) -> None:
    """Load or hot-reload tanks.json whenever modified on disk."""
    global config_path, config_mtime, default_tank_id, tank_configs

    # Auto-seed TANKS_CONFIG (e.g. /data/tanks.json on first Docker boot) from bundled tanks.json if missing
    if TANKS_CONFIG_ENV:
        target_cfg = Path(TANKS_CONFIG_ENV)
        bundled_cfg = Path(__file__).resolve().parent / "tanks.json"
        if not target_cfg.exists() and bundled_cfg.exists() and bundled_cfg.resolve() != target_cfg.resolve():
            try:
                target_cfg.parent.mkdir(parents=True, exist_ok=True)
                target_cfg.write_text(bundled_cfg.read_text(encoding="utf-8"), encoding="utf-8")
            except Exception as exc:
                logger.warning("Failed to seed %s from %s: %s", target_cfg, bundled_cfg, exc)

    path = _discover_config_path()
    if path and path.exists():
        mtime = path.stat().st_mtime
        if not force and path == config_path and mtime == config_mtime and tank_configs:
            return
        try:
            data = json.loads(path.read_text(encoding="utf-8"))
            raw_tanks = data.get("tanks", {}) if isinstance(data, dict) else {}
            new_default = str(data.get("default_tank") or "septic")
            new_configs: dict[str, dict[str, Any]] = {}
            for tid, spec in raw_tanks.items():
                if isinstance(spec, dict):
                    new_configs[str(tid)] = _normalize_tank_cfg(str(tid), spec)
            if not new_configs:
                new_configs[new_default] = _normalize_tank_cfg(new_default, {})
            if new_default not in new_configs:
                new_default = next(iter(new_configs))
            for tid in list(auto_discovered_configs.keys()):
                if tid in new_configs:
                    auto_discovered_configs.pop(tid, None)
            config_path = path
            config_mtime = mtime
            default_tank_id = new_default
            tank_configs = new_configs
        except Exception as exc:
            logger.error("Failed to parse %s (keeping previous config): %s", path, exc)
            if not tank_configs:
                tank_configs = {"septic": dict(DEFAULT_TANK_SPEC)}
    elif not tank_configs:
        tank_configs = {"septic": dict(DEFAULT_TANK_SPEC)}

    # Allow explicit CLI env overrides on the default tank (convenient for dev/testing)
    dcfg = tank_configs[default_tank_id]
    if ENV_DIST_EMPTY is not None:
        dcfg["dist_empty_mm"] = int(ENV_DIST_EMPTY)
    if ENV_DIST_FULL is not None:
        dcfg["dist_full_mm"] = int(ENV_DIST_FULL)
    if ENV_RAPID_FILL is not None:
        dcfg["rapid_fill_alert_mm"] = int(ENV_RAPID_FILL)
    if ENV_CAPACITY_L is not None:
        dcfg["capacity_liters"] = int(ENV_CAPACITY_L)

    for tid in tank_configs:
        tank_states.setdefault(tid, _empty_tank_state())


def calc_fill_percent(dist_mm: Optional[int], cfg: dict[str, Any]) -> Optional[float]:
    if dist_mm is None or dist_mm <= 0:
        return None
    empty_mm = cfg["dist_empty_mm"]
    full_mm = cfg["dist_full_mm"]
    span = empty_mm - full_mm
    if span <= 0:
        return None
    clamped = max(full_mm, min(empty_mm, dist_mm))
    fill = ((empty_mm - clamped) / span) * 100.0
    return round(fill, 1)


def calc_volumes(fill_pct: Optional[float], cfg: dict[str, Any]) -> tuple[Optional[int], Optional[int]]:
    cap = cfg.get("capacity_liters")
    if fill_pct is None or cap is None or cap <= 0:
        return None, None
    vol = int(round((fill_pct / 100.0) * cap))
    rem = max(0, int(cap) - vol)
    return vol, rem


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


def calc_battery_mv_per_day(samples: Any) -> Optional[float]:
    """Compute OLS voltage slope (mV/day, negative = discharging) over >= 24 hours of history."""
    if not isinstance(samples, list) or len(samples) < 3:
        return None
    pts: list[tuple[float, float]] = []
    for item in samples:
        if not isinstance(item, dict):
            continue
        ts = item.get("ts")
        v = item.get("v")
        if not isinstance(ts, str) or not _is_num(v):
            continue
        try:
            t_s = datetime.fromisoformat(ts).timestamp()
        except Exception:
            continue
        pts.append((t_s, float(v)))
    if len(pts) < 3:
        return None
    t0 = pts[0][0]
    span_s = pts[-1][0] - t0
    if span_s < 86400.0:
        return None
    xs = [(t - t0) / 86400.0 for t, _ in pts]
    ys = [v * 1000.0 for _, v in pts]
    mean_x = sum(xs) / len(xs)
    mean_y = sum(ys) / len(ys)
    denom = sum((x - mean_x) ** 2 for x in xs)
    if denom <= 0:
        return None
    slope = sum((x - mean_x) * (y - mean_y) for x, y in zip(xs, ys)) / denom
    return round(slope, 1)


def _restore_tank_state(st: dict[str, Any], saved: dict[str, Any]) -> None:
    for key in PERSISTED_KEYS:
        if key in saved:
            st[key] = saved[key]
    # State files written before last_level_at existed: the last packet carried the level only if it was accepted
    if "last_level_at" not in saved and st.get("status") in ("ok", "ok_noisy"):
        st["last_level_at"] = st.get("last_update")


def load_persisted_state() -> None:
    if not STATE_FILE.exists():
        return
    try:
        saved = json.loads(STATE_FILE.read_text(encoding="utf-8"))
        if not isinstance(saved, dict):
            return
        with state_lock:
            if "tanks" in saved and isinstance(saved["tanks"], dict):
                for tid, tdata in saved["tanks"].items():
                    tid_str = str(tid)
                    if isinstance(tdata, dict) and VALID_TANK_ID_RE.match(tid_str):
                        _restore_tank_state(tank_states.setdefault(tid_str, _empty_tank_state()), tdata)
            else:
                # Seamless migration from legacy single-tank flat last_state.json
                _restore_tank_state(tank_states.setdefault(default_tank_id, _empty_tank_state()), saved)
    except Exception as exc:
        logger.warning("Failed to load persisted state from %s: %s", STATE_FILE, exc)


def persist_state() -> None:
    try:
        STATE_FILE.parent.mkdir(parents=True, exist_ok=True)
        tmp_path = STATE_FILE.with_suffix(".tmp")
        with state_lock:
            active_ids = set(tank_configs.keys()) | set(auto_discovered_configs.keys())
            payload = {
                "version": 2,
                "tanks": {tid: dict(st) for tid, st in tank_states.items() if tid in active_ids},
            }
        tmp_path.write_text(json.dumps(payload, indent=2), encoding="utf-8")
        tmp_path.replace(STATE_FILE)
    except Exception as exc:
        logger.warning("Failed to persist state to %s: %s", STATE_FILE, exc)


def process_packet(payload: dict[str, Any]) -> Optional[str]:
    with state_lock:
        load_tanks_config()
        raw_id = payload.get("id")
        tank_id = str(raw_id).strip() if isinstance(raw_id, str) and raw_id.strip() else default_tank_id
        if not VALID_TANK_ID_RE.match(tank_id):
            logger.warning("Ignoring packet with invalid tank id: %r", raw_id)
            return None

        cfg = tank_configs.get(tank_id) or auto_discovered_configs.get(tank_id)
        if cfg is None:
            if len(auto_discovered_configs) >= MAX_AUTO_TANKS:
                logger.warning("Ignoring unconfigured tank '%s' (MAX_AUTO_TANKS=%d reached)", tank_id, MAX_AUTO_TANKS)
                return None
            # Unconfigured node ID arrived — track it cleanly until added to tanks.json
            cfg = _normalize_tank_cfg(
                tank_id,
                {"capacity_liters": None, "rapid_fill_alert_mm": None, "max_jump_up_mm": None},
            )
            auto_discovered_configs[tank_id] = cfg

        st = tank_states.setdefault(tank_id, _empty_tank_state())
        now_dt = datetime.now(timezone.utc)
        now_iso = now_dt.isoformat()

        dist = payload.get("d")
        vbat = payload.get("v")
        temp = payload.get("t")
        spread = payload.get("s")
        raw_q = payload.get("q")
        raw_n = payload.get("n")
        raw_c = payload.get("c")
        rssi = payload.get("rssi")
        snr = payload.get("snr")

        if _is_num(raw_q) and int(raw_q) in QUALITY_LABELS:
            q_code = int(raw_q)
        elif _is_num(dist) and dist > 0:
            q_code = 0
        elif _is_num(dist) and dist == -2:
            q_code = 2
        elif _is_num(dist) and dist == -3:
            q_code = 5
        else:
            q_code = 3

        fouling_cycles = int(cfg["fouling_alert_cycles"])
        rapid_thresh = cfg.get("rapid_fill_alert_mm")
        max_jump = cfg.get("max_jump_up_mm")
        riser_margin = int(cfg.get("riser_bypass_margin_mm") or 0)

        if _is_num(spread) and spread >= 0:
            st["sample_spread_mm"] = int(spread)
        else:
            st["sample_spread_mm"] = None
        st["signal_quality"] = QUALITY_LABELS[q_code]

        if _is_num(raw_n) and 0 < float(raw_n) <= 168:
            st["next_wake_hours"] = int(round(float(raw_n)))

        if q_code == 4:
            # Node intentionally skipped ultrasonic measurement to protect Li-Po below 3.42V:
            # preserve last known distance/fill and do not flag sensor_cleaning_needed!
            st["pending_spike_mm"] = None
            st["rapid_fill_alert"] = False
            st["status"] = "low_battery_hibernate"
            if st.get("sensor_health") in (None, "unknown"):
                st["sensor_health"] = "healthy"
        elif not _is_num(dist) or dist <= 0 or q_code in (2, 3, 5):
            st["consecutive_errors"] = int(st.get("consecutive_errors") or 0) + 1
            st["pending_spike_mm"] = None
            st["rapid_fill_alert"] = False
            if q_code == 2:
                st["status"] = "close_fouling"
            elif q_code == 5:
                st["status"] = "acoustic_blind"
            else:
                st["status"] = "sensor_error"
            st["sensor_health"] = (
                "needs_cleaning" if st["consecutive_errors"] >= fouling_cycles else "degraded"
            )
        else:
            dist_int = int(dist)
            prev_dist = st.get("distance_mm")
            delta_up = (prev_dist - dist_int) if isinstance(prev_dist, int) else 0

            in_riser_neck_zone = (
                isinstance(prev_dist, int)
                and riser_margin > 0
                and prev_dist <= (cfg["dist_full_mm"] + riser_margin)
            )
            is_huge_jump = (
                max_jump is not None
                and isinstance(prev_dist, int)
                and (not in_riser_neck_zone)
                and (delta_up > max_jump)
            )
            is_noisy_jump = (
                rapid_thresh is not None
                and q_code == 1
                and isinstance(prev_dist, int)
                and (delta_up > rapid_thresh)
            )

            pending = st.get("pending_spike_mm")
            # Confirm a large jump if the next reading settles near `pending` OR continues rising cleanly
            confirms_pending = isinstance(pending, int) and (
                abs(dist_int - pending) <= 120
                or (q_code == 0 and max_jump is not None and 0 < (pending - dist_int) <= max_jump)
            )

            if (is_huge_jump or is_noisy_jump) and not confirms_pending:
                st["pending_spike_mm"] = dist_int
                st["consecutive_errors"] = int(st.get("consecutive_errors") or 0) + 1
                st["rapid_fill_alert"] = False
                st["status"] = "suspect_spike"
                st["sensor_health"] = (
                    "needs_cleaning" if st["consecutive_errors"] >= fouling_cycles else "suspect_spike"
                )
            else:
                st["pending_spike_mm"] = None
                st["distance_mm"] = dist_int
                fill_pct = calc_fill_percent(dist_int, cfg)
                vol_l, rem_l = calc_volumes(fill_pct, cfg)
                st["fill_percent"] = fill_pct
                st["volume_liters"] = vol_l
                st["remaining_liters"] = rem_l
                st["level_change_mm"] = delta_up if isinstance(prev_dist, int) else 0

                rapid_fill = False
                pre_drop = None
                if rapid_thresh is not None and isinstance(prev_dist, int):
                    level_age_s = _seconds_since(st.get("last_level_at"), now_dt) or 0.0
                    allowed_rise = rapid_thresh * max(1.0, level_age_s / (RAPID_FILL_REF_HOURS * 3600))
                    # Back at the level seen just before a sudden drop: the drop was a false far echo, not an inflow
                    last_pre_drop = st.get("pre_drop_mm")
                    returned = isinstance(last_pre_drop, int) and abs(dist_int - last_pre_drop) <= rapid_thresh
                    rapid_fill = delta_up >= allowed_rise and not returned
                    if -delta_up >= rapid_thresh:
                        pre_drop = prev_dist
                st["rapid_fill_alert"] = rapid_fill
                st["pre_drop_mm"] = pre_drop
                st["last_level_at"] = now_iso

                if q_code == 1:
                    st["consecutive_errors"] = int(st.get("consecutive_errors") or 0) + 1
                    st["status"] = "ok_noisy"
                    st["sensor_health"] = (
                        "needs_cleaning" if st["consecutive_errors"] >= fouling_cycles else "noisy"
                    )
                else:
                    st["consecutive_errors"] = 0
                    st["status"] = "ok"
                    st["sensor_health"] = "healthy"

        prev_vbat = st.get("battery_v")
        prev_wake = st.get("wake_count")
        recharged = (
            _is_num(prev_vbat)
            and _is_num(vbat)
            and (float(vbat) - float(prev_vbat) >= RECHARGE_JUMP_V)
        )
        if recharged:
            st["battery_samples"] = []
            st["unexpected_reboots"] = 0

        if _is_num(raw_c) and int(raw_c) >= 1:
            curr_wake = int(raw_c)
            if (not recharged) and curr_wake == 1 and isinstance(prev_wake, int) and prev_wake > 1:
                st["unexpected_reboots"] = int(st.get("unexpected_reboots") or 0) + 1
            st["wake_count"] = curr_wake

        if _is_num(vbat):
            vbat_3 = round(float(vbat), 3)
            st["battery_v"] = vbat_3
            st["battery_percent"] = calc_battery_percent(vbat_3)

            samples = st.get("battery_samples")
            if not isinstance(samples, list):
                samples = []
            should_append = True
            if samples:
                last_ts = samples[-1].get("ts") if isinstance(samples[-1], dict) else None
                if isinstance(last_ts, str):
                    try:
                        age_s = (now_dt - datetime.fromisoformat(last_ts)).total_seconds()
                        if age_s < MIN_BATTERY_SAMPLE_SPACING_S:
                            should_append = False
                    except Exception:
                        pass
            if should_append:
                entry: dict[str, Any] = {"ts": now_iso, "v": vbat_3}
                if _is_num(temp):
                    entry["t"] = round(float(temp), 1)
                samples.append(entry)
                st["battery_samples"] = samples[-MAX_BATTERY_SAMPLES:]

        if _is_num(temp):
            st["enclosure_temp_c"] = round(float(temp), 1)

        if _is_num(rssi):
            st["rssi_dbm"] = round(float(rssi), 1)

        if _is_num(snr):
            st["snr_db"] = round(float(snr), 1)

        st["last_update"] = now_iso
        return tank_id


def build_tank_snapshot(tank_id: str) -> dict[str, Any]:
    with state_lock:
        load_tanks_config()
        cfg = tank_configs.get(tank_id) or auto_discovered_configs.get(tank_id)
        if cfg is None:
            raise KeyError(tank_id)
        st = dict(tank_states.get(tank_id, _empty_tank_state()))
        serial_err = gateway_serial_error

    # Recompute fill_percent & volumes dynamically so live edits to tanks.json take effect immediately!
    if isinstance(st.get("distance_mm"), int) and st["distance_mm"] > 0:
        fill_pct = calc_fill_percent(st["distance_mm"], cfg)
        vol_l, rem_l = calc_volumes(fill_pct, cfg)
        st["fill_percent"] = fill_pct
        st["volume_liters"] = vol_l
        st["remaining_liters"] = rem_l

    next_wake_h = st.get("next_wake_hours")
    if _is_num(next_wake_h) and float(next_wake_h) > 0:
        # Dynamic staleness tracks adaptive 8h / 4h / 2h / 24h sleep automatically (~2.4x wake interval)
        stale_after = max(int(round(float(next_wake_h) * 3600 * 2.4)), 7200)
    else:
        stale_after = int(cfg.get("stale_after_seconds") or 68400)

    now_dt = datetime.now(timezone.utc)
    current_status = str(st.get("status") or "")
    packet_age_s = _seconds_since(st.get("last_update"), now_dt)
    is_stale = (
        current_status != "waiting_for_first_packet" and packet_age_s is not None and packet_age_s > stale_after
    )

    # Packets keep arriving while the sensor is blind or the node hibernates, so the level needs its own age check
    level_age_s = _seconds_since(st.get("last_level_at"), now_dt)
    st["level_outdated"] = st.get("distance_mm") is not None and (
        level_age_s is None or level_age_s > LEVEL_OUTDATED_AFTER_S
    )

    if is_stale:
        st["status"] = "stale"
    elif serial_err:
        if current_status == "waiting_for_first_packet":
            st["status"] = f"serial_error: {serial_err}"
        else:
            st["status"] = "gateway_disconnected"

    st.pop("pre_drop_mm", None)
    raw_samples = st.pop("battery_samples", [])
    st["battery_mv_per_day"] = calc_battery_mv_per_day(raw_samples)
    st["stale_after_seconds"] = stale_after
    st["gateway_ok"] = serial_err is None
    st["serial_error"] = serial_err
    st["tank_id"] = tank_id
    st["tank_name"] = cfg["name"]
    st["dist_empty_mm"] = cfg["dist_empty_mm"]
    st["dist_full_mm"] = cfg["dist_full_mm"]
    st["capacity_liters"] = cfg.get("capacity_liters")
    return st


def render_homeassistant_yaml(base_url: str) -> str:
    """Generate a ready-to-drop-in Home Assistant REST package for all tanks in tanks.json."""
    with state_lock:
        load_tanks_config()
        cfgs = dict(tank_configs)

    base_url = base_url.rstrip("/")
    lines = [
        "# Auto-generated by PooPing Backend from tanks.json",
        "# Drop into Home Assistant `/config/packages/pooping.yaml` (or paste into configuration.yaml)",
        "# and reload RESTful Entities in Developer Tools -> YAML.",
        "rest:",
    ]

    for tid, cfg in cfgs.items():
        slug = re.sub(r"[^a-z0-9_]+", "_", tid.lower()).strip("_") or "tank"
        # Tie unique_id deterministically to tank slug ("septic" keeps legacy "pooping_*" IDs)
        prefix = "pooping" if slug == "septic" else f"pooping_{slug}"
        label = str(cfg["name"])
        endpoint_q = json.dumps(f"{base_url}/api/tanks/{tid}")

        def _qname(suffix: str) -> str:
            return json.dumps(f"{label} {suffix}")

        lines.extend(
            [
                f"  - resource: {endpoint_q}",
                "    scan_interval: 300",
                "    sensor:",
                f"      - name: {_qname('Fill Level')}",
                f"        unique_id: {prefix}_fill_percent",
                "        value_template: \"{{ value_json.fill_percent }}\"",
                "        unit_of_measurement: \"%\"",
                "        icon: mdi:gauge",
                "        state_class: measurement",
                "        availability: \"{{ value_json is mapping and value_json.fill_percent is not none }}\"",
                "",
            ]
        )
        if cfg.get("capacity_liters"):
            lines.extend(
                [
                    f"      - name: {_qname('Volume')}",
                    f"        unique_id: {prefix}_volume_liters",
                    "        value_template: \"{{ value_json.volume_liters }}\"",
                    "        unit_of_measurement: \"L\"",
                    "        device_class: volume_storage",
                    "        state_class: measurement",
                    "        availability: \"{{ value_json is mapping and value_json.volume_liters is not none }}\"",
                    "",
                    f"      - name: {_qname('Remaining Space')}",
                    f"        unique_id: {prefix}_remaining_liters",
                    "        value_template: \"{{ value_json.remaining_liters }}\"",
                    "        unit_of_measurement: \"L\"",
                    "        device_class: volume_storage",
                    "        state_class: measurement",
                    "        availability: \"{{ value_json is mapping and value_json.remaining_liters is not none }}\"",
                    "",
                ]
            )
        lines.extend(
            [
                f"      - name: {_qname('Distance')}",
                f"        unique_id: {prefix}_distance_mm",
                "        value_template: \"{{ value_json.distance_mm }}\"",
                "        unit_of_measurement: \"mm\"",
                "        device_class: distance",
                "        state_class: measurement",
                "        availability: \"{{ value_json is mapping and value_json.distance_mm is not none }}\"",
                "",
                f"      - name: {_qname('Battery Voltage')}",
                f"        unique_id: {prefix}_battery_v",
                "        value_template: \"{{ value_json.battery_v }}\"",
                "        unit_of_measurement: \"V\"",
                "        device_class: voltage",
                "        state_class: measurement",
                "        availability: \"{{ value_json is mapping and value_json.battery_v is not none }}\"",
                "        json_attributes:",
                "          - battery_mv_per_day",
                "",
                f"      - name: {_qname('Battery Level')}",
                f"        unique_id: {prefix}_battery_percent",
                "        value_template: \"{{ value_json.battery_percent }}\"",
                "        unit_of_measurement: \"%\"",
                "        device_class: battery",
                "        state_class: measurement",
                "        availability: \"{{ value_json is mapping and value_json.battery_percent is not none }}\"",
                "",
                f"      - name: {_qname('Enclosure Temperature')}",
                f"        unique_id: {prefix}_enclosure_temp_c",
                "        value_template: \"{{ value_json.enclosure_temp_c }}\"",
                "        unit_of_measurement: \"°C\"",
                "        device_class: temperature",
                "        state_class: measurement",
                "        availability: \"{{ value_json is mapping and value_json.enclosure_temp_c is not none }}\"",
                "",
                f"      - name: {_qname('LoRa Signal')}",
                f"        unique_id: {prefix}_rssi_dbm",
                "        value_template: \"{{ value_json.rssi_dbm }}\"",
                "        unit_of_measurement: \"dBm\"",
                "        device_class: signal_strength",
                "        state_class: measurement",
                "        availability: \"{{ value_json is mapping and value_json.rssi_dbm is not none }}\"",
                "        json_attributes:",
                "          - snr_db",
                "",
                f"      - name: {_qname('Status')}",
                f"        unique_id: {prefix}_sensor_status",
                "        value_template: \"{{ value_json.status }}\"",
                "        icon: mdi:transmission-tower",
                "        availability: \"{{ value_json is mapping and value_json.status is not none }}\"",
                "        json_attributes:",
                "          - last_update",
                "          - last_level_at",
                "          - signal_quality",
                "          - next_wake_hours",
                "          - stale_after_seconds",
                "          - wake_count",
                "          - unexpected_reboots",
                "          - gateway_ok",
                "          - serial_error",
                "",
                f"      - name: {_qname('Last Update')}",
                f"        unique_id: {prefix}_last_update",
                "        value_template: \"{{ value_json.last_update }}\"",
                "        device_class: timestamp",
                "        icon: mdi:clock-outline",
                "        availability: \"{{ value_json is mapping and value_json.last_update is not none }}\"",
                "",
                f"      - name: {_qname('Sensor Health')}",
                f"        unique_id: {prefix}_sensor_health",
                "        value_template: \"{{ value_json.sensor_health }}\"",
                "        icon: mdi:heart-pulse",
                "        availability: \"{{ value_json is mapping and value_json.sensor_health is not none }}\"",
                "        json_attributes:",
                "          - sample_spread_mm",
                "          - consecutive_errors",
                "          - signal_quality",
                "",
                f"      - name: {_qname('Level Change')}",
                f"        unique_id: {prefix}_level_change_mm",
                "        value_template: \"{{ value_json.level_change_mm }}\"",
                "        unit_of_measurement: \"mm\"",
                "        state_class: measurement",
                "        icon: mdi:waves-arrow-up",
                "        availability: \"{{ value_json is mapping and value_json.level_change_mm is not none }}\"",
                "        json_attributes:",
                "          - rapid_fill_alert",
                "",
                "    binary_sensor:",
            ]
        )
        if cfg.get("rapid_fill_alert_mm") is not None:
            lines.extend(
                [
                    f"      - name: {_qname('Rapid Fill Alert')}",
                    f"        unique_id: {prefix}_rapid_fill_alert",
                    "        value_template: \"{{ value_json.rapid_fill_alert | default(false) }}\"",
                    "        device_class: moisture",
                    "        icon: mdi:water-alert",
                    "        availability: \"{{ value_json is mapping }}\"",
                    "",
                ]
            )
        lines.extend(
            [
                f"      - name: {_qname('Sensor Cleaning Needed')}",
                f"        unique_id: {prefix}_sensor_cleaning_needed",
                "        value_template: \"{{ value_json.sensor_health == 'needs_cleaning' }}\"",
                "        device_class: problem",
                "        icon: mdi:spray-bottle",
                "        availability: \"{{ value_json is mapping }}\"",
                "",
                f"      - name: {_qname('Level Outdated')}",
                f"        unique_id: {prefix}_level_outdated",
                "        value_template: \"{{ value_json.level_outdated | default(false) }}\"",
                "        device_class: problem",
                "        icon: mdi:clock-alert-outline",
                "        availability: \"{{ value_json is mapping }}\"",
                "",
                f"      - name: {_qname('Battery Low')}",
                f"        unique_id: {prefix}_battery_low",
                "        value_template: \"{{ value_json.battery_percent is not none and value_json.battery_percent <= 15 }}\"",
                "        device_class: battery",
                "        availability: \"{{ value_json is mapping and value_json.battery_percent is not none }}\"",
                "",
                f"      - name: {_qname('Gateway Connected')}",
                f"        unique_id: {prefix}_gateway_connected",
                "        value_template: \"{{ value_json.gateway_ok | default(false) }}\"",
                "        device_class: connectivity",
                "        availability: \"{{ value_json is mapping }}\"",
                "",
            ]
        )

    return "\n".join(lines).rstrip() + "\n"


def lora_serial_worker() -> None:
    global gateway_serial_error
    while True:
        try:
            with serial.Serial(SERIAL_PORT, BAUD_RATE, timeout=2) as ser:
                with state_lock:
                    gateway_serial_error = None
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
                            continue
                        if isinstance(payload, dict):
                            if process_packet(payload) is not None:
                                persist_state()
        except Exception as e:
            with state_lock:
                gateway_serial_error = str(e)
            time.sleep(5)


@app.get("/health")
def health() -> dict[str, Any]:
    with state_lock:
        load_tanks_config()
        tids = list(tank_configs.keys())
        err = gateway_serial_error
        cfg_file = str(config_path) if config_path else None
        def_id = default_tank_id
    return {
        "ok": err is None,
        "serial_port": SERIAL_PORT,
        "serial_error": err,
        "config_file": cfg_file,
        "default_tank": def_id,
        "tanks": tids,
    }


@app.get("/api/pooping")
def get_default_tank_status() -> dict[str, Any]:
    with state_lock:
        load_tanks_config()
        def_id = default_tank_id
    return build_tank_snapshot(def_id)


@app.get("/api/tanks")
def get_all_tanks() -> dict[str, Any]:
    with state_lock:
        load_tanks_config()
        tids = sorted(set(tank_configs.keys()) | set(auto_discovered_configs.keys()))
        def_id = default_tank_id
        err = gateway_serial_error
    return {
        "default_tank": def_id,
        "serial_port": SERIAL_PORT,
        "serial_error": err,
        "tanks": {tid: build_tank_snapshot(tid) for tid in tids},
    }


@app.get("/api/tanks/{tank_id}")
def get_tank_status(tank_id: str) -> dict[str, Any]:
    try:
        return build_tank_snapshot(tank_id)
    except KeyError:
        raise HTTPException(status_code=404, detail=f"Unknown tank_id '{tank_id}'")


@app.get("/api/homeassistant/package", response_class=PlainTextResponse)
def get_homeassistant_package(request: Request, host: Optional[str] = None) -> str:
    if host is not None:
        host = host.strip()
        if not VALID_HOST_RE.match(host):
            raise HTTPException(status_code=400, detail="Invalid host parameter")
        base_url = f"http://{host}"
    else:
        base_url = str(request.base_url).rstrip("/")
    return render_homeassistant_yaml(base_url)


# Ensure module works cleanly even when imported in tests outside FastAPI startup event
load_tanks_config(force=True)
