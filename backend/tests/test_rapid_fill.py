import pytest


@pytest.mark.parametrize("hours", [2, 4, 8, 9])
def test_fast_rise_within_one_wake_cycle_alerts(node, hours):
    node.send(900)
    snap = node.send(780, after=hours)
    assert snap["level_change_mm"] == 120
    assert snap["rapid_fill_alert"] is True


def test_slow_rise_does_not_alert(node):
    node.send(900)
    assert node.send(781, after=8)["rapid_fill_alert"] is False


def test_normal_rise_seen_after_a_blind_period_does_not_alert(node):
    node.send(900)
    for _ in range(60):
        node.send(-3, q=5, n=2, after=2)
    snap = node.send(550, after=2)
    assert snap["fill_percent"] == 78.0
    assert snap["level_change_mm"] == 350
    assert snap["rapid_fill_alert"] is False


def test_normal_rise_seen_after_an_outage_does_not_alert(node):
    node.send(900)
    assert node.send(620, after=96)["rapid_fill_alert"] is False


def test_fast_rise_across_a_missed_packet_still_alerts(node):
    node.send(900)
    assert node.send(600, after=16)["rapid_fill_alert"] is True


def test_return_from_a_false_far_echo_does_not_alert(node):
    node.send(900)
    assert node.send(1150, after=8)["rapid_fill_alert"] is False
    assert node.send(900, after=8)["rapid_fill_alert"] is False
    assert node.send(770, after=8)["rapid_fill_alert"] is True


def test_return_from_a_very_far_echo_does_not_alert(node):
    node.send(900)
    node.send(1600, after=8)
    assert node.send(900, after=8)["status"] == "suspect_spike"
    snap = node.send(895, after=2)
    assert snap["status"] == "ok"
    assert snap["rapid_fill_alert"] is False


def test_real_rise_beyond_the_level_before_a_far_echo_alerts(node):
    node.send(900)
    node.send(1150, after=8)
    assert node.send(700, after=8)["rapid_fill_alert"] is True


def test_fast_refill_after_pumping_alerts(node):
    node.send(250)
    snap = node.send(1700, after=2)
    assert snap["status"] == "ok"
    assert snap["rapid_fill_alert"] is False
    assert node.send(1500, after=8)["rapid_fill_alert"] is True


def test_disabled_threshold_never_alerts(backend, node):
    backend.tank_configs["septic"]["rapid_fill_alert_mm"] = None
    node.send(900)
    assert node.send(500, after=2)["rapid_fill_alert"] is False


def test_failed_reading_clears_the_alert(node):
    node.send(900)
    assert node.send(700, after=2)["rapid_fill_alert"] is True
    assert node.send(-3, q=5, after=2)["rapid_fill_alert"] is False
