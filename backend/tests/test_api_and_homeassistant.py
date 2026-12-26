from pathlib import Path

import pytest
import yaml
from fastapi.testclient import TestClient

HA_DIR = Path(__file__).resolve().parents[2] / "homeassistant"


@pytest.fixture
def client(backend):
    return TestClient(backend.app)  # not entered, so the serial thread never starts


def load(name):
    return yaml.safe_load((HA_DIR / name).read_text(encoding="utf-8"))


def test_endpoints(client, node):
    node.send(900)
    default = client.get("/api/pooping").json()
    assert default["tank_id"] == "septic"
    assert client.get("/api/tanks/septic").json() == default
    assert client.get("/api/tanks").json()["tanks"]["septic"] == default
    assert client.get("/api/tanks/nope").status_code == 404
    assert client.get("/health").json()["ok"] is True
    assert not {"battery_samples", "pre_drop_mm"} & set(default)


def test_static_ha_config_matches_the_generated_package(client):
    generated = client.get("/api/homeassistant/package", params={"host": "YOUR_SERVER_IP:8000"}).text
    assert yaml.safe_load(generated) == load("configuration.yaml")


def test_package_rejects_a_bad_host(client):
    assert client.get("/api/homeassistant/package", params={"host": 'x"\ny'}).status_code == 400


def test_ha_config_reads_only_fields_the_api_returns(client, node):
    fields = set(node.send(900))
    for entity in [e for kind in ("sensor", "binary_sensor") for e in load("configuration.yaml")["rest"][0][kind]]:
        used = set(entity.get("json_attributes", []))
        used |= {w.split("value_json.")[1] for w in entity["value_template"].split() if w.startswith("value_json.")}
        assert used and used <= fields, entity["name"]


def test_dashboards_use_entities_the_config_defines():
    rest = load("configuration.yaml")["rest"][0]
    slug = lambda name: name.lower().replace(" ", "_")  # noqa: E731
    defined = {f"{kind}.{slug(e['name'])}" for kind in ("sensor", "binary_sensor") for e in rest[kind]}
    attributes = {f"sensor.{slug(e['name'])}": e.get("json_attributes", []) for e in rest["sensor"]}

    view = load("pooping_tab_card.yaml")
    assert load("pooping_dashboard.yaml")["views"] == [view]
    rows = [r for section in view["sections"] for card in section["cards"] for r in card.get("entities", [])]
    assert rows
    for row in rows:
        assert row["entity"] in defined
        if "attribute" in row:
            assert row["attribute"] in attributes[row["entity"]]


def test_automations_use_entities_the_config_defines():
    rest = load("configuration.yaml")["rest"][0]
    defined = {f"{k}.{e['name'].lower().replace(' ', '_')}" for k in ("sensor", "binary_sensor") for e in rest[k]}
    for automation in load("dashboard_and_automations.yaml")["automation"]:
        for trigger in automation["trigger"]:
            assert trigger["entity_id"] in defined
