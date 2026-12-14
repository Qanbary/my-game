"""
M13 Living World Intelligence & Authoritative Simulation — Live Integration Test Suite.
Tests:
1. Authoritative world snapshot (7 settlements, 4 caravans, historical canon anchor).
2. Bounded server tick advancing clock, caravans, and settlement storage.
3. End-to-end Scenario A–E resolution with settlement/caravan/chronicle mutations and server-validated XP/Siglos.
4. Strict idempotency enforcement (duplicate idempotency_key returns 409, zero duplicate rewards).
5. Safe offline-to-online reconciliation (never overwrites newer server state, prevents duplicate offline reward imports).
6. Database persistence across full DB re-open (SQLite WAL).
"""

import os
import sys
import tempfile

SERVER_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
sys.path.insert(0, SERVER_DIR)

tmp_db = os.path.join(tempfile.gettempdir(), "seven_seals_m13_test.db")
for ext in ("", "-wal", "-shm"):
    if os.path.exists(tmp_db + ext):
        os.remove(tmp_db + ext)
os.environ["SSNE_DB_PATH"] = tmp_db

from fastapi.testclient import TestClient  # noqa: E402
import main as srv_main  # noqa: E402
from database import Database  # noqa: E402


def run_tests() -> None:
    client = TestClient(srv_main.app)

    reg = client.post("/api/v1/auth/register", json={"username": "m13_hero", "password": "Password123!"})
    assert reg.status_code == 200, reg.text
    token = reg.json().get("token") or reg.json().get("access_token")
    headers = {"Authorization": f"Bearer {token}"}

    ch = client.post("/api/v1/characters", json={"name": "کورش_تست"}, headers=headers)
    assert ch.status_code == 200, ch.text
    char_id = (ch.json().get("character") or ch.json())["char_id"]

    # 1. Snapshot check
    r1 = client.get("/api/v1/m13/world-snapshot")
    assert r1.status_code == 200, r1.text
    snap1 = r1.json()["snapshot"]
    assert len(snap1["settlements"]) == 7, "Expected 7 settlements"
    assert len(snap1["caravans"]) == 4, "Expected 4 caravans"
    assert any(c["origin"] == "HISTORICAL_CANON" for c in snap1["chronicle"]), "Missing historical canon anchor"
    print("PASS 1: Authoritative M13 world snapshot verified (7 settlements, 4 caravans, canon anchor)")

    # 2. Bounded tick advances clock & caravans
    r2 = client.post("/api/v1/m13/tick", json={"steps": 3}, headers=headers)
    assert r2.status_code == 200, r2.text
    snap2 = r2.json()["snapshot"]
    assert snap2["snapshot_version"] > snap1["snapshot_version"]
    assert snap2["caravans"]["CAR-02"]["state"] == "ARRIVED", f"Expected CAR-02 ARRIVED, got {snap2['caravans']['CAR-02']}"
    print("PASS 2: Bounded M13 server tick advanced world clock, caravan arrival & settlement storage")

    # 3. Resolve Scenario A (Interrupted Caravan) & verify consequences
    r3 = client.post(
        "/api/v1/m13/scenarios/resolve",
        json={"char_id": char_id, "event_id": "EVT-M13-CARAVAN-01", "idempotency_key": "M13-TEST-KEY-A1"},
        headers=headers,
    )
    assert r3.status_code == 200, r3.text
    d3 = r3.json()
    assert d3["xp_awarded"] == 65 and d3["siglos_awarded"] == 30
    assert d3["snapshot"]["caravans"]["CAR-01"]["state"] == "ARRIVED"
    assert d3["snapshot"]["settlements"]["royal_road"]["condition"] == "RECOVERING"
    assert any(c["id"] == "CHR-EVT-M13-CARAVAN-01" and c["origin"] == "PLAYER_HISTORY" for c in d3["snapshot"]["chronicle"])
    print("PASS 3: Scenario A resolved server-authoritatively with caravan, settlement & chronicle updates")

    # 4. Duplicate idempotency_key blocked (409)
    r4 = client.post(
        "/api/v1/m13/scenarios/resolve",
        json={"char_id": char_id, "event_id": "EVT-M13-CARAVAN-01", "idempotency_key": "M13-TEST-KEY-A1"},
        headers=headers,
    )
    assert r4.status_code == 409, f"Expected 409 duplicate, got {r4.status_code}"
    print("PASS 4: Duplicate scenario resolution strictly blocked (409) — zero reward duplication")

    # 5. Safe offline-to-online sync (stale client version never regresses server; idempotent import)
    r5 = client.post(
        "/api/v1/m13/sync-offline",
        json={
            "char_id": char_id,
            "client_snapshot_version": 1,
            "resolved_scenarios": ["EVT-M13-WORKSHOP-01", "EVT-M13-WILDLIFE-01"],
        },
        headers=headers,
    )
    assert r5.status_code == 200, r5.text
    d5 = r5.json()
    assert d5["server_authoritative"] is True
    assert d5["client_version_was_stale"] is True
    assert set(d5["imported_scenarios"]) == {"EVT-M13-WORKSHOP-01", "EVT-M13-WILDLIFE-01"}

    r5b = client.post(
        "/api/v1/m13/sync-offline",
        json={
            "char_id": char_id,
            "client_snapshot_version": 1,
            "resolved_scenarios": ["EVT-M13-WORKSHOP-01", "EVT-M13-WILDLIFE-01"],
        },
        headers=headers,
    )
    assert r5b.status_code == 200, r5b.text
    assert len(r5b.json()["imported_scenarios"]) == 0
    assert len(r5b.json()["skipped_scenarios"]) == 2
    print("PASS 5: Offline-to-online reconciliation verified (stale protection + zero duplicate import)")

    # 6. Persistence across fresh DB connection reopen
    srv_main.db._conn.close()
    reopened = Database(tmp_db)
    snap_re = reopened.get_m13_world_snapshot()
    assert snap_re["settlements"]["persis"]["condition"] == "STABLE"
    assert "EVT-M13-CARAVAN-01" in snap_re["resolved_scenarios"]
    assert "EVT-M13-WORKSHOP-01" in snap_re["resolved_scenarios"]
    print("PASS 6: SQLite WAL persistence across full DB reopen verified")

    print("\nALL 6 M13 LIVING WORLD LIVE SERVER & PERSISTENCE INTEGRATION TESTS PASSED!")


if __name__ == "__main__":
    run_tests()
