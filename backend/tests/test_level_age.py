import json

import pytest


def test_good_reading_is_current(node):
    snap = node.send(900)
    assert snap["fill_percent"] == 54.7
    assert snap["last_level_at"] == snap["last_update"]
    assert snap["level_outdated"] is False


def test_no_level_yet_is_not_outdated(node):
    assert node.snapshot()["level_outdated"] is False
    snap = node.send(-1, q=3)
    assert snap["last_level_at"] is None
    assert snap["level_outdated"] is False


@pytest.mark.parametrize("d, q, status", [(-2, 2, "close_fouling"), (-1, 3, "sensor_error"), (-3, 5, "acoustic_blind")])
def test_failed_readings_keep_the_level_but_not_its_timestamp(node, d, q, status):
    measured_at = node.send(900)["last_level_at"]
    snap = node.send(d, q=q, n=2, after=8)
    assert snap["status"] == status
    assert snap["fill_percent"] == 54.7
    assert snap["last_level_at"] == measured_at
    assert snap["last_update"] > measured_at
    assert snap["level_outdated"] is False

    for _ in range(6):
        snap = node.send(d, q=q, n=2, after=2)
    assert snap["status"] == status
    assert snap["level_outdated"] is True

    assert node.send(890, after=2)["level_outdated"] is False


def test_hibernation_marks_the_level_outdated(node):
    node.send(900)
    for _ in range(14):
        snap = node.send(-1, q=4, n=24, v=3.40, after=24)
    assert snap["status"] == "low_battery_hibernate"
    assert snap["level_outdated"] is True


def test_held_spike_does_not_refresh_the_level(node):
    measured_at = node.send(1500)["last_level_at"]
    snap = node.send(300, after=8)
    assert snap["status"] == "suspect_spike"
    assert snap["last_level_at"] == measured_at


def test_silent_node_is_stale_and_outdated(node):
    node.send(900)
    node.wait(19.1)
    assert node.snapshot()["status"] == "ok"
    node.wait(0.2)
    snap = node.snapshot()
    assert snap["status"] == "stale"
    assert snap["level_outdated"] is True


def test_short_stale_setting_does_not_flag_a_normal_8h_sleep(backend, node):
    backend.tank_configs["septic"]["stale_after_seconds"] = 25200
    node.send(900)
    node.wait(9)
    assert node.snapshot()["level_outdated"] is False


def test_level_age_survives_a_restart(backend, node):
    measured_at = node.send(900)["last_level_at"]
    node.send(-3, q=5, n=2, after=20)
    backend.persist_state()
    backend.tank_states.clear()
    backend.load_persisted_state()
    snap = node.snapshot()
    assert snap["last_level_at"] == measured_at
    assert snap["level_outdated"] is True


@pytest.mark.parametrize("status, known", [("ok", True), ("ok_noisy", True), ("acoustic_blind", False)])
@pytest.mark.parametrize("flat", [False, True])
def test_state_file_from_before_last_level_at(backend, node, status, known, flat):
    ts = node.clock.current.isoformat()
    old = {"distance_mm": 900, "status": status, "last_update": ts}
    backend.STATE_FILE.write_text(json.dumps(old if flat else {"version": 2, "tanks": {"septic": old}}))
    backend.tank_states.clear()
    backend.load_persisted_state()
    snap = node.snapshot()
    assert snap["last_level_at"] == (ts if known else None)
    assert snap["level_outdated"] is not known
