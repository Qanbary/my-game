"""
M19 Economy, Crafting, Trade & Resource Simulation Overhaul — Automated Verification Suite
Tests anti-arbitrage pricing across all 7 Book I zones, server-authoritative trade-good transactions,
idempotent supply contract fulfillment, SQLite WAL persistence, and Client M19 data/catalog integrity.
"""
import json
import os
import re
import sys
import tempfile

SERVER_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
CLIENT_DIR = os.path.abspath(os.path.join(SERVER_DIR, "..", "Game", "Client"))
if SERVER_DIR not in sys.path:
    sys.path.insert(0, SERVER_DIR)

# Use isolated temp SQLite WAL database for test run
_tmp_db = tempfile.NamedTemporaryFile(suffix=".db", delete=False)
_tmp_db.close()
os.environ["SSNE_DB_PATH"] = _tmp_db.name

from fastapi.testclient import TestClient  # noqa: E402
import main  # noqa: E402
from database import Database  # noqa: E402

client = TestClient(main.app)


def _register_and_create_char(username: str):
    r1 = client.post("/api/v1/auth/register", json={"username": username, "password": "StrongPassword123!"})
    assert r1.status_code == 200, r1.text
    token = r1.json()["token"]
    headers = {"Authorization": f"Bearer {token}"}
    r2 = client.post("/api/v1/characters", json={"name": f"تاجر_{username[-3:]}"}, headers=headers)
    assert r2.status_code == 200, r2.text
    return headers, r2.json()["character"]["char_id"]


def test_1_anti_arbitrage_all_7_zones():
    zones = ["persis", "royal_road", "nameless_ruin", "royal_court", "red_pass", "west_watchpost", "crown_in_dust"]
    for z in zones:
        res = client.get(f"/api/v1/m19/market/{z}")
        assert res.status_code == 200, res.text
        body = res.json()
        assert body["anti_arbitrage_enforced"] is True
        prices = body["prices"]
        assert "TRD-PERSIS-CERAMIC" in prices
        assert "MAT-REFINED-BRONZE" in prices
        for iid, pr in prices.items():
            assert pr["sell"] < pr["buy"], f"Arbitrage exploit in {z} for {iid}: {pr}"
    print("PASS [1/4] M19 market pricing & zero same-region arbitrage verified across all 7 zones")


def test_2_trade_goods_transactions_and_guards():
    headers, char_id = _register_and_create_char("m19_trader_01")
    # Seed starting siglos for trade testing via direct DB helper on test DB
    conn = main.db._conn
    if True:
        conn.execute("UPDATE characters SET siglos = 200 WHERE char_id = ?", (char_id,))
        conn.commit()

    # Buy 2 Persis Ceramics (idempotent)
    r_buy = client.post(
        "/api/v1/economy/transaction",
        json={"char_id": char_id, "action": "buy", "item_id": "TRD-PERSIS-CERAMIC", "qty": 2, "idempotency_key": "m19_buy_cer_1"},
        headers=headers,
    )
    assert r_buy.status_code == 200, r_buy.text
    b1 = r_buy.json(); sig_after_buy = b1.get("siglos", b1.get("balance_after", b1.get("character", {}).get("siglos")))

    # Replay same idempotency_key -> must not deduct again
    r_replay = client.post(
        "/api/v1/economy/transaction",
        json={"char_id": char_id, "action": "buy", "item_id": "TRD-PERSIS-CERAMIC", "qty": 2, "idempotency_key": "m19_buy_cer_1"},
        headers=headers,
    )
    assert r_replay.status_code == 200
    b2 = r_replay.json(); assert b2.get("siglos", b2.get("balance_after", b2.get("character", {}).get("siglos"))) == sig_after_buy

    # Attempt to sell 5 when only 2 owned -> strictly rejected (negative inventory prevention)
    r_bad_sell = client.post(
        "/api/v1/economy/transaction",
        json={"char_id": char_id, "action": "sell", "item_id": "TRD-PERSIS-CERAMIC", "qty": 5, "idempotency_key": "m19_sell_bad_1"},
        headers=headers,
    )
    assert r_bad_sell.status_code == 400
    print("PASS [2/4] M19 trade-good transactions, idempotent replay & negative-inventory guard verified")


def test_3_supply_contract_and_wal_persistence():
    headers, char_id = _register_and_create_char("m19_artisan_02")
    conn = main.db._conn
    if True:
        conn.execute(
            "UPDATE characters SET siglos = 120, inventory_json = ? WHERE char_id = ?",
            (json.dumps({"MAT-REFINED-BRONZE": 2}), char_id),
        )
        conn.commit()

    payload = {
        "char_id": char_id,
        "contract_id": "CNT-M19-PERSIS-BRONZE",
        "region_key": "persis",
        "method": "DELIVERED",
        "idempotency_key": "m19_cnt_persis_1",
        "req_item": "MAT-REFINED-BRONZE",
        "req_qty": 2,
        "siglos_reward": 55,
        "xp_reward": 110,
    }
    r1 = client.post("/api/v1/m19/contract/fulfill", json=payload, headers=headers)
    assert r1.status_code == 200, r1.text
    d1 = r1.json()
    assert d1["status"] == "FULFILLED"
    assert d1["siglos"] == 175
    assert "MAT-REFINED-BRONZE" not in d1["inventory"]

    # Replay same idempotency_key -> IDEMPOTENT_REPLAY
    r_rep = client.post("/api/v1/m19/contract/fulfill", json=payload, headers=headers)
    assert r_rep.status_code == 200
    assert r_rep.json()["status"] == "IDEMPOTENT_REPLAY"
    assert r_rep.json()["siglos"] == 175

    # Different idempotency_key for same contract -> 409 Conflict (zero duplicate rewards)
    payload2 = dict(payload, idempotency_key="m19_cnt_persis_2")
    r_dup = client.post("/api/v1/m19/contract/fulfill", json=payload2, headers=headers)
    assert r_dup.status_code == 409

    # Reopen SQLite WAL database fresh and verify persistence
    db2 = Database(_tmp_db.name)
    conn = db2._conn
    if True:
        row = conn.execute("SELECT siglos, xp FROM characters WHERE char_id = ?", (char_id,)).fetchone()
        assert int(row["siglos"]) == 175
        assert int(row["xp"]) >= 110
    print("PASS [3/4] M19 supply contract fulfillment, idempotency, 409 conflict & SQLite WAL reopen verified")


def test_4_client_m19_master_and_catalog_integrity():
    m19_path = os.path.join(CLIENT_DIR, "data", "book1", "m19_economy_master.json")
    with open(m19_path, "r", encoding="utf-8") as fh:
        m19 = json.load(fh)
    assert len(m19["regions"]) == 7
    assert len(m19["production_chains"]) >= 5

    with open(os.path.join(CLIENT_DIR, "scripts", "economy", "merchant_catalog.gd"), "r", encoding="utf-8") as fh:
        mc_txt = fh.read()
    defined_items = set(re.findall(r'^\t"([A-Z0-9\-]+)":\s*\{', mc_txt, re.M))
    assert len(defined_items) >= 30

    for rk, rd in m19["regions"].items():
        for iid in list(rd["merchant"]["stock"].keys()) + [rd["supply_contract"]["req_item"]]:
            assert iid in defined_items, f"Item {iid} in region {rk} missing from merchant_catalog.gd!"

    with open(os.path.join(CLIENT_DIR, "scripts", "economy", "crafting_service.gd"), "r", encoding="utf-8") as fh:
        cs_txt = fh.read()
    for out_id in re.findall(r'"output_id":\s*"([A-Z0-9\-]+)"', cs_txt):
        assert out_id in defined_items, f"Recipe output {out_id} missing from merchant_catalog.gd!"
    print("PASS [4/4] Client M19 master JSON, merchant_catalog.gd & crafting_service.gd cross-references verified")


if __name__ == "__main__":
    try:
        test_1_anti_arbitrage_all_7_zones()
        test_2_trade_goods_transactions_and_guards()
        test_3_supply_contract_and_wal_persistence()
        test_4_client_m19_master_and_catalog_integrity()
        print("ALL 4/4 M19 ECONOMY, TRADE & PERSISTENCE TESTS PASSED!")
    finally:
        for suf in ("", "-wal", "-shm"):
            p = _tmp_db.name + suf
            if os.path.exists(p):
                os.remove(p)
