import os
import sys
import tempfile
from datetime import datetime, timedelta, timezone
from pathlib import Path

import pytest

# The backend reads its config on import, so point it away from /opt/pooping and any local overrides first
_IMPORT_DIR = Path(tempfile.mkdtemp(prefix="pooping-tests-"))
os.environ["TANKS_CONFIG"] = str(_IMPORT_DIR / "tanks.json")
os.environ["STATE_FILE"] = str(_IMPORT_DIR / "last_state.json")
for _name in ("DIST_EMPTY_MM", "DIST_FULL_MM", "RAPID_FILL_ALERT_MM", "CAPACITY_LITERS"):
    os.environ.pop(_name, None)

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import pooping_backend  # noqa: E402


class FakeClock(datetime):
    current = datetime(2026, 1, 1, tzinfo=timezone.utc)

    @classmethod
    def now(cls, tz=None):
        return cls.current


class Node:
    """Sends packets the way the firmware does, on a clock the test controls."""

    def __init__(self, backend, clock):
        self.backend = backend
        self.clock = clock
        self.wake = 0

    def wait(self, hours):
        self.clock.current += timedelta(hours=hours)

    def send(self, d, q=0, after=0, tank="septic", **fields):
        self.wait(after)
        self.wake += 1
        packet = {"id": tank, "d": d, "v": 4.0, "t": 5, "s": 4, "q": q, "n": 8, "c": self.wake, "rssi": -71, "snr": 9}
        packet.update(fields)
        self.backend.process_packet(packet)
        return self.snapshot(tank)

    def snapshot(self, tank="septic"):
        return self.backend.build_tank_snapshot(tank)


@pytest.fixture
def backend(tmp_path, monkeypatch):
    b = pooping_backend
    monkeypatch.setattr(b, "TANKS_CONFIG_ENV", str(tmp_path / "tanks.json"))
    monkeypatch.setattr(b, "STATE_FILE", tmp_path / "last_state.json")
    monkeypatch.setattr(b, "gateway_serial_error", None)
    b.tank_states.clear()
    b.auto_discovered_configs.clear()
    b.load_tanks_config(force=True)
    return b


@pytest.fixture
def node(backend, monkeypatch):
    clock = type("Clock", (FakeClock,), {})
    monkeypatch.setattr(backend, "datetime", clock)
    return Node(backend, clock)
