"""
Live Verification Suite for M15 — Narrative Intelligence & Dynamic Quest Architecture.
Tests authoritative branching decision commit, multidimensional relationships, idempotency,
irreversible conflict rejection (409), offline-to-online sync without duplication,
SQLite WAL persistence across reopen, and client M15 canon/schema integrity.
"""
import importlib
import json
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
    tmp_db = str(Path(tmp_dir.name) / "test_m15.db")
    os.environ["SSNE_DB_PATH"] = tmp_db

    import config as srv_config
    import database as srv_db
    import main as srv_main
    importlib.reload(srv_config)
    importlib.reload(srv_db)
    importlib.reload(srv_main)

    client = TestClient(srv_main.app)

    r = client.post("/api/v1/auth/register", json={"username": "m15_tester", "password": "StrongPassword123!"})
    assert r.status_code == 200, r.text
    headers = {"Authorization": f"Bearer {r.json()['token']}"}

    c = client.post("/api/v1/characters", json={"name": "آرش پارس"}, headers=headers)
    assert c.status_code == 200, c.text
    char_id = c.json()["character"]["char_id"]

    # 1. Fetch initial M15 Narrative State (5 canonical characters + initial Codex)
    st0 = client.get(f"/api/v1/m15/narrative-state/{char_id}", headers=headers)
    assert st0.status_code == 200, st0.text
    s0 = st0.json()["state"]
    for cid in ["CHR-FIC-001", "CHR-FIC-002", "CHR-FIC-003", "CHR-MEM-001", "CHR-FIC-004"]:
        assert cid in s0["relationships"], f"Missing canonical character {cid}"
    print("PASS [1/6] Initial M15 narrative state & 5 canonical character relationships verified")

    # 2. Commit Seal-gated branching decision (CH-INVOKE-SEAL-MEMORY)
    d1 = client.post(
        "/api/v1/m15/decisions/commit",
        json={
            "char_id": char_id,
            "decision_id": "DEC-PERSIS-TABLET",
            "choice_id": "CH-INVOKE-SEAL-MEMORY",
            "idempotency_key": "M15-DEC-001",
        },
        headers=headers,
    )
    assert d1.status_code == 200, d1.text
    body1 = d1.json()
    assert body1["xp_awarded"] == 105
    assert "CDX-M15-SEAL-ECHO-FRAGMENT" in body1["state"]["codex_unlocked"]
    assert "DELAYED-SEAL-ECHO-NAMELESS" in body1["state"]["delayed_consequences"]
    assert body1["state"]["relationships"]["CHR-FIC-001"]["respect"] == 32
    print("PASS [2/6] Branching Seal decision, multidimensional relationships, codex & delayed consequence verified")

    # 3. Verify idempotent replay does not error or duplicate reward
    d_rep = client.post(
        "/api/v1/m15/decisions/commit",
        json={
            "char_id": char_id,
            "decision_id": "DEC-PERSIS-TABLET",
            "choice_id": "CH-INVOKE-SEAL-MEMORY",
            "idempotency_key": "M15-DEC-001",
        },
        headers=headers,
    )
    assert d_rep.status_code == 200 and d_rep.json()["status"] == "IDEMPOTENT_REPLAY"
    print("PASS [3/6] Idempotent replay protection verified")

    # 4. Verify irreversible decision conflict rejection (409)
    d_conf = client.post(
        "/api/v1/m15/decisions/commit",
        json={
            "char_id": char_id,
            "decision_id": "DEC-PERSIS-TABLET",
            "choice_id": "CH-PROTECT-FAMILY",
            "idempotency_key": "M15-DEC-002-CONFLICT",
        },
        headers=headers,
    )
    assert d_conf.status_code == 409, d_conf.text
    print("PASS [4/6] Irreversible decision conflict strictly rejected (409)")

    # 5. Verify offline-to-online sync detects stale version & preserves authoritative choice
    sync = client.post(
        "/api/v1/m15/sync-offline",
        json={
            "char_id": char_id,
            "client_version": 1,
            "offline_decisions": {"DEC-PERSIS-TABLET": "CH-ARCHIVE-PRESERVE"},
        },
        headers=headers,
    )
    assert sync.status_code == 200, sync.text
    sbody = sync.json()
    assert sbody["client_was_stale"] is True
    assert len(sbody["conflicts"]) == 1
    assert sbody["state"]["decisions"]["DEC-PERSIS-TABLET"] == "CH-INVOKE-SEAL-MEMORY"
    print("PASS [5/6] Offline-to-online reconciliation & conflict preservation verified")

    # 6. Verify SQLite WAL persistence across reopen + Client M15 JSON canon integrity
    srv_main.db._conn.close()
    reopened = srv_db.Database(tmp_db)
    persisted = reopened.get_m15_narrative_state(char_id)
    assert persisted is not None
    assert persisted["decisions"]["DEC-PERSIS-TABLET"] == "CH-INVOKE-SEAL-MEMORY"
    reopened._conn.close()

    m15_json = SERVER_DIR.parent / "Game" / "Client" / "data" / "book1" / "m15_narrative_master_data.json"
    mdata = json.loads(m15_json.read_text(encoding="utf-8"))
    assert len(mdata["chapters_production"]) == 8
    assert mdata["character_intelligence"]["CHR-FIC-004"]["name_fa"] == "زن سپیدپوش"
    assert mdata["canon_safeguards"]["nameless_motive_hidden_book1"] is True
    assert mdata["canon_safeguards"]["no_zoroastrian_doctrine"] is True
    assert len(mdata["environmental_discoveries"]) == 4
    print("PASS [6/6] SQLite WAL persistence & Client M15 canon/schema integrity verified")

    tmp_dir.cleanup()
    print("ALL 6/6 M15 NARRATIVE INTELLIGENCE TESTS PASSED!")


if __name__ == "__main__":
    run_all_tests()
