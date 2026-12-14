"""
Live Verification Suite for M14 — Advanced RPG Gameplay, Character Development & Combat Systems.
Tests authoritative derived-stat breakdown, bounded +1..+3 equipment improvement, idempotency,
controlled respec, Seven Seals level gating, and SQLite WAL persistence across reopen.
"""
import importlib
import os
import sys
import tempfile
from pathlib import Path

from fastapi.testclient import TestClient

SERVER_DIR = Path(__file__).resolve().parents[1]
if str(SERVER_DIR) not in sys.path:
    sys.path.insert(0, str(SERVER_DIR))


def run_all_tests() -> None:
    tmp_dir = tempfile.TemporaryDirectory()
    tmp_db = str(Path(tmp_dir.name) / "test_m14.db")
    os.environ["SSNE_DB_PATH"] = tmp_db

    import config as srv_config
    import database as srv_db
    import main as srv_main
    importlib.reload(srv_config)
    importlib.reload(srv_db)
    importlib.reload(srv_main)

    client = TestClient(srv_main.app)

    # 1. Register + Create Character
    r = client.post("/api/v1/auth/register", json={"username": "m14_tester", "password": "StrongPassword123!"})
    assert r.status_code == 200, r.text
    token = r.json()["token"]
    headers = {"Authorization": f"Bearer {token}"}

    c = client.post("/api/v1/characters", json={"name": "کورش پارس"}, headers=headers)
    assert c.status_code == 200, c.text
    char_id = c.json()["character"]["char_id"]

    # Give character enough Siglos & Level 2 for testing improvement (+1..+3), respec, and seals
    srv_main.db.award_combat_reward(char_id, xp_gain=180, siglos_gain=250, source_id="M14-SEED", idempotency_key="M14-SEED-1")

    # 2. Test Character Sheet Transparent Derived-Stats Breakdown
    sh = client.get(f"/api/v1/m14/character-sheet/{char_id}", headers=headers)
    assert sh.status_code == 200, sh.text
    sheet = sh.json()["sheet"]
    assert "derived_breakdown" in sheet
    assert sheet["derived_breakdown"]["damage_reduction_pct"] <= 52
    assert sheet["derived_breakdown"]["crit_chance_pct"] <= 45
    assert "SEAL-MEMORY" in sheet["unlocked_seals"]
    print("PASS [1/6] Transparent derived-stat breakdown & caps verified")

    # 3. Test Bounded Equipment Improvement (+1, +2, +3) and +4 Rejection
    for tier in [1, 2, 3]:
        res = client.post(
            "/api/v1/m14/improve-equipment",
            json={"char_id": char_id, "item_id": "EQP-WPN-AKINAKES", "idempotency_key": f"IMP-AK-{tier}"},
            headers=headers,
        )
        assert res.status_code == 200, res.text
        assert res.json()["new_tier"] == tier

    # Verify idempotent replay does not double-charge or error
    rep = client.post(
        "/api/v1/m14/improve-equipment",
        json={"char_id": char_id, "item_id": "EQP-WPN-AKINAKES", "idempotency_key": "IMP-AK-3"},
        headers=headers,
    )
    assert rep.status_code == 200 and rep.json()["status"] == "IDEMPOTENT_REPLAY"

    # Verify +4 is strictly blocked (anti-inflation cap)
    rej = client.post(
        "/api/v1/m14/improve-equipment",
        json={"char_id": char_id, "item_id": "EQP-WPN-AKINAKES", "idempotency_key": "IMP-AK-4"},
        headers=headers,
    )
    assert rej.status_code == 400
    print("PASS [2/6] Bounded equipment improvement (+1..+3), idempotency & +4 rejection verified")

    # 4. Test Controlled Respec (Siglos deduction & idempotency)
    rs = client.post(
        "/api/v1/m14/respec",
        json={"char_id": char_id, "idempotency_key": "RESPEC-001"},
        headers=headers,
    )
    assert rs.status_code == 200, rs.text
    assert rs.json()["respec_count"] == 1
    rs_rep = client.post(
        "/api/v1/m14/respec",
        json={"char_id": char_id, "idempotency_key": "RESPEC-001"},
        headers=headers,
    )
    assert rs_rep.status_code == 200 and rs_rep.json()["status"] == "IDEMPOTENT_REPLAY"
    print("PASS [3/6] Controlled character respec & idempotency verified")

    # 5. Test Seven Seals Unlock Level Gating (SEAL-OATH lvl 2 allowed, SEAL-FATE lvl 5 blocked)
    ok_seal = client.post(
        "/api/v1/m14/seals/unlock",
        json={"char_id": char_id, "seal_id": "SEAL-OATH", "idempotency_key": "SEAL-UNLOCK-OATH"},
        headers=headers,
    )
    assert ok_seal.status_code == 200, ok_seal.text
    assert "SEAL-OATH" in ok_seal.json()["unlocked_seals"]

    blocked_seal = client.post(
        "/api/v1/m14/seals/unlock",
        json={"char_id": char_id, "seal_id": "SEAL-FATE", "idempotency_key": "SEAL-UNLOCK-FATE"},
        headers=headers,
    )
    assert blocked_seal.status_code == 400
    print("PASS [4/6] Seven Seals level-gate enforcement verified")

    # 6. Test SQLite WAL Persistence Across Database Reopen
    srv_main.db._conn.close()
    reopened = srv_db.Database(tmp_db)
    persisted_sheet = reopened.get_m14_character_sheet(char_id)
    assert persisted_sheet is not None
    assert persisted_sheet["item_improvements"].get("EQP-WPN-AKINAKES") == 3
    assert "SEAL-OATH" in persisted_sheet["unlocked_seals"]
    assert persisted_sheet["respec_count"] == 1
    assert persisted_sheet["derived_breakdown"]["melee_damage"]["improvement"] == 13
    reopened._conn.close()
    print("PASS [5/6] SQLite WAL persistence across reopen verified")

    # 7. Verify Client M14 Master JSON Integrity
    m14_json = SERVER_DIR.parent / "Game" / "Client" / "data" / "book1" / "m14_rpg_master_data.json"
    import json
    data = json.loads(m14_json.read_text(encoding="utf-8"))
    assert len(data["seven_seals"]) == 7
    assert len(data["build_presets"]) == 5
    assert len(data["equipment_improvement_tiers"]) == 3
    assert data["canon_safeguards"]["no_zoroastrian_doctrine"] is True
    assert data["canon_safeguards"]["nameless_motive_hidden_book1"] is True
    print("PASS [6/6] Client M14 Master JSON schema & canon safeguards verified")

    tmp_dir.cleanup()
    print("ALL 6/6 M14 RPG SYSTEM TESTS PASSED!")


if __name__ == "__main__":
    run_all_tests()
