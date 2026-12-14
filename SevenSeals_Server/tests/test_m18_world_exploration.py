"""
M18 Open-World Exploration, Puzzle & Regional Activity Persistence Tests.
Verifies SQLite WAL idempotency for discoveries, puzzles, and regional activities,
plus validates all 7 region definitions and asset paths in m18_world_exploration_master.json.
"""
import json
import uuid
from pathlib import Path
from fastapi.testclient import TestClient
from main import app

client = TestClient(app)


def _register_and_create_char():
    uname = f"m18_{uuid.uuid4().hex[:8]}"
    r = client.post("/api/v1/auth/register", json={"username": uname, "password": "Password123!"})
    assert r.status_code == 200, r.text
    token = r.json()["token"]
    headers = {"Authorization": f"Bearer {token}"}
    cr = client.post("/api/v1/characters", json={"name": f"Exp_{uname[-4:]}", "zone_id": "persis"}, headers=headers)
    assert cr.status_code == 200, cr.text
    return headers, cr.json()["character"]["char_id"]


def test_m18_exploration_claim_idempotency():
    headers, char_id = _register_and_create_char()
    key = f"puz_{uuid.uuid4().hex[:10]}"
    payload = {
        "char_id": char_id,
        "activity_id": "PUZ-M18-PERSIS-QANAT",
        "region_key": "persis",
        "kind": "puzzle",
        "idempotency_key": key,
        "xp_reward": 85,
        "siglos_reward": 55,
    }
    r1 = client.post("/api/v1/m18/exploration/claim", json=payload, headers=headers)
    assert r1.status_code == 200, r1.text
    assert r1.json()["status"] == "CLAIMED"
    assert r1.json()["duplicate_prevented"] is False

    r2 = client.post("/api/v1/m18/exploration/claim", json=payload, headers=headers)
    assert r2.status_code == 200, r2.text
    assert r2.json()["status"] == "IDEMPOTENT_REPLAY"
    assert r2.json()["duplicate_prevented"] is True


def test_m18_client_master_json_integrity():
    root = Path(__file__).resolve().parents[2] / "Game" / "Client"
    master = root / "data" / "book1" / "m18_world_exploration_master.json"
    data = json.loads(master.read_text(encoding="utf-8"))
    regions = data["regions"]
    expected = {"persis", "royal_road", "nameless_ruin", "royal_court", "red_pass", "west_watchpost", "crown_in_dust"}
    assert set(regions.keys()) == expected
    for rkey, reg in regions.items():
        assert len(reg["discoveries"]) >= 3, f"{rkey} needs >=3 discoveries"
        assert "puzzle" in reg and len(reg["puzzle"]["options"]) >= 3
        assert "regional_activity" in reg
        for d in reg["discoveries"]:
            rp = d["sprite"].replace("res://", "")
            assert (root / rp).exists(), f"Missing sprite {rp} in {rkey}"
        for blk in (reg["puzzle"], reg["regional_activity"]):
            rp = blk["sprite"].replace("res://", "")
            assert (root / rp).exists(), f"Missing sprite {rp} in {rkey}"


if __name__ == "__main__":
    test_m18_exploration_claim_idempotency()
    test_m18_client_master_json_integrity()
    print("ALL 2/2 M18 WORLD EXPLORATION & PERSISTENCE TESTS PASSED!")
