"""
M17 Combat Feel & Online Consistency Verification Tests.
Validates authoritative combat action checks, stamina/focus enforcement,
damage capping, 6-status validation, and idempotent encounter reward claims.
"""
import uuid
from fastapi.testclient import TestClient
from main import app

client = TestClient(app)


def _register_and_create_char():
    uname = f"m17_{uuid.uuid4().hex[:8]}"
    r = client.post("/api/v1/auth/register", json={"username": uname, "password": "Password123!"})
    assert r.status_code == 200, r.text
    token = r.json()["token"]
    headers = {"Authorization": f"Bearer {token}"}
    cr = client.post("/api/v1/characters", json={"name": f"Hero_{uname[-4:]}", "zone_id": "persis"}, headers=headers)
    assert cr.status_code == 200, cr.text
    return headers, cr.json()["character"]["char_id"]


def test_m17_validate_parry_riposte_and_statuses():
    headers, char_id = _register_and_create_char()
    res = client.post(
        "/api/v1/m17/combat/validate-action",
        json={
            "char_id": char_id,
            "action_type": "parry_riposte",
            "reported_damage": 145,
            "stamina_available": 40.0,
            "focus_available": 55.0,
            "status_applied": "ARMOR_BREAK",
        },
        headers=headers,
    )
    assert res.status_code == 200, res.text
    body = res.json()
    assert body["accepted"] is True
    assert body["authoritative_damage"] == 145
    assert body["was_clamped"] is False


def test_m17_rejects_low_stamina_and_clamps_spike():
    headers, char_id = _register_and_create_char()
    bad = client.post(
        "/api/v1/m17/combat/validate-action",
        json={
            "char_id": char_id,
            "action_type": "heavy",
            "reported_damage": 100,
            "stamina_available": 5.0,
        },
        headers=headers,
    )
    assert bad.status_code == 400
    assert bad.json()["detail"]["error_code"] == "ERR_INSUFFICIENT_STAMINA"

    spike = client.post(
        "/api/v1/m17/combat/validate-action",
        json={
            "char_id": char_id,
            "action_type": "melee",
            "reported_damage": 999,
            "stamina_available": 50.0,
            "status_applied": "POISON",
        },
        headers=headers,
    )
    assert spike.status_code == 200
    assert spike.json()["was_clamped"] is True
    assert spike.json()["authoritative_damage"] == 180


def test_m17_encounter_claim_idempotency():
    headers, char_id = _register_and_create_char()
    key = f"enc_{uuid.uuid4().hex[:10]}"
    payload = {
        "char_id": char_id,
        "encounter_id": "ENC-BOSS-001",
        "idempotency_key": key,
        "xp_reward": 240,
        "siglos_reward": 120,
    }
    r1 = client.post("/api/v1/m17/combat/claim-encounter", json=payload, headers=headers)
    assert r1.status_code == 200
    assert r1.json()["status"] == "CLAIMED"
    assert r1.json()["duplicate_prevented"] is False

    r2 = client.post("/api/v1/m17/combat/claim-encounter", json=payload, headers=headers)
    assert r2.status_code == 200
    assert r2.json()["status"] == "IDEMPOTENT_REPLAY"
    assert r2.json()["duplicate_prevented"] is True
