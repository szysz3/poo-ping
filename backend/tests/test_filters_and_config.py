import json
import os

import pytest


def test_spike_is_held_until_the_next_reading_confirms_it(node):
    node.send(1500)
    snap = node.send(700, after=8)
    assert (snap["status"], snap["distance_mm"], snap["pending_spike_mm"]) == ("suspect_spike", 1500, 700)
    snap = node.send(690, after=2)
    assert (snap["status"], snap["distance_mm"], snap["pending_spike_mm"]) == ("ok", 690, None)
    assert snap["rapid_fill_alert"] is True


def test_unconfirmed_spike_is_dropped(node):
    node.send(1500)
    node.send(300, after=8)
    snap = node.send(1490, after=2)
    assert (snap["status"], snap["distance_mm"]) == ("ok", 1490)


def test_noisy_reading_is_accepted_unless_it_jumps(node):
    node.send(900)
    snap = node.send(880, q=1, after=8)
    assert (snap["status"], snap["sensor_health"], snap["distance_mm"]) == ("ok_noisy", "noisy", 880)
    assert node.send(700, q=1, after=2)["status"] == "suspect_spike"


def test_cleaning_needed_after_three_failures_and_cleared_by_a_good_one(node):
    node.send(900)
    health = [node.send(-3, q=5, after=2)["sensor_health"] for _ in range(3)]
    assert health == ["degraded", "degraded", "needs_cleaning"]
    assert node.send(900, after=2)["sensor_health"] == "healthy"


@pytest.mark.parametrize("wake_hours, window_h", [(2, 4.8), (4, 9.6), (8, 19.2), (24, 57.6)])
def test_stale_window_follows_the_wake_interval(node, wake_hours, window_h):
    node.send(900, n=wake_hours)
    node.wait(window_h - 0.1)
    assert node.snapshot()["status"] == "ok"
    node.wait(0.2)
    assert node.snapshot()["status"] == "stale"


def test_unexpected_reboot_is_counted_but_a_recharge_is_not(node):
    node.send(900, c=40, v=3.80)
    assert node.send(900, c=1, v=3.80, after=8)["unexpected_reboots"] == 1
    assert node.send(900, c=1, v=4.15, after=8)["unexpected_reboots"] == 0


def test_battery_slope_needs_a_full_day(node):
    for i in range(3):
        snap = node.send(900, v=4.0 - i * 0.001, after=8)
    assert snap["battery_mv_per_day"] is None
    assert node.send(900, v=3.997, after=8)["battery_mv_per_day"] == -3.0


@pytest.mark.parametrize("volts, percent", [(4.25, 100), (4.10, 90), (3.70, 18), (3.35, 0), (3.0, 0)])
def test_battery_percent(backend, volts, percent):
    assert backend.calc_battery_percent(volts) == percent


def test_config_edit_applies_without_restart_and_a_broken_one_is_ignored(backend, node):
    node.send(900)
    path = backend.config_path
    cfg = json.loads(path.read_text())
    cfg["tanks"]["septic"]["capacity_liters"] = 5000
    path.write_text(json.dumps(cfg))
    os.utime(path, (1, 1))
    assert node.snapshot()["volume_liters"] == 2735
    path.write_text("{ broken")
    os.utime(path, (2, 2))
    assert node.snapshot()["volume_liters"] == 2735


def test_unknown_tank_is_tracked_and_an_invalid_id_is_rejected(backend, node):
    assert node.send(900, tank="rainwater")["fill_percent"] == 54.7
    assert backend.process_packet({"id": "../etc", "d": 900}) is None
    assert set(backend.tank_states) == {"septic", "rainwater"}
