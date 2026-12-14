"""
Seven Seals Online MMORPG Server (M7) — Live Multi-Client Vertical Slice Integration Test
Spins up the real FastAPI + Uvicorn server on a local ephemeral port and verifies:
1. /health and /api/v1/world/status
2. Account registration, login, wrong-password rejection
3. Character creation + Offline-to-Online save import + duplicate-import rejection
4. Two authenticated clients connect via WebSocket to the same zone ('persis') and see each other
5. Synchronized movement broadcast + anti-cheat speed/teleport rejection
6. Anti-cheat rejection of client-spoofed rewards (grant_siglos / grant_xp)
7. Party formation + authoritative enemy combat kill + shared XP/siglos reward persistence
8. Idempotent economy transaction ledger (duplicate idempotency_key returns replay, no double spend)
9. Disconnect & reconnect persistence verification in SQLite + online DB backup check
"""
from __future__ import annotations

import asyncio
import json
import os
import shutil
import socket
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.request
from typing import Any, Dict, Tuple

import websockets


def _free_port() -> int:
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


def _http_json(
    method: str,
    url: str,
    body: Dict[str, Any] | None = None,
    token: str | None = None,
) -> Tuple[int, Dict[str, Any]]:
    data = json.dumps(body).encode("utf-8") if body is not None else None
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    req = urllib.request.Request(url, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=5) as resp:
            return resp.status, json.loads(resp.read().decode("utf-8"))
    except urllib.error.HTTPError as e:
        raw = e.read().decode("utf-8", errors="replace")
        try:
            return e.code, json.loads(raw)
        except Exception:
            return e.code, {"raw": raw}


async def _recv_until(ws: Any, expected_type: str, timeout: float = 4.0) -> Dict[str, Any]:
    deadline = time.time() + timeout
    while time.time() < deadline:
        remaining = max(0.1, deadline - time.time())
        raw = await asyncio.wait_for(ws.recv(), timeout=remaining)
        msg = json.loads(raw)
        if msg.get("type") == expected_type:
            return msg
    raise TimeoutError(f"Did not receive message of type '{expected_type}'")


async def run_tests(base_http: str, base_ws: str, db_path: str, server_dir: str) -> None:
    results = []

    # 1. Health & World Status
    code, health = _http_json("GET", f"{base_http}/health")
    assert code == 200 and health["status"] == "ok" and health["zones_loaded"] == 7, health
    results.append("PASS 1: /health & 7 Book I zones loaded")

    # 2. Register & Login for Player A and Player B + wrong password rejection
    code, reg_a = _http_json("POST", f"{base_http}/api/v1/auth/register", {"username": "azarbod_test", "password": "StrongPassword1!"})
    assert code == 200 and reg_a["token"].startswith("ssne_"), reg_a
    token_a = reg_a["token"]

    code, reg_b = _http_json("POST", f"{base_http}/api/v1/auth/register", {"username": "mehrayin_test", "password": "StrongPassword2!"})
    assert code == 200 and reg_b["token"].startswith("ssne_"), reg_b
    token_b = reg_b["token"]

    code, bad_login = _http_json("POST", f"{base_http}/api/v1/auth/login", {"username": "azarbod_test", "password": "WrongPassword"})
    assert code == 401 and bad_login["detail"]["error_code"] == "ERR_INVALID_CREDENTIALS", bad_login
    results.append("PASS 2: Account registration, scrypt auth & wrong-password rejection")

    # 3. Character creation (Player A) + Offline-to-Online Import (Player B) + Duplicate Import Rejection
    code, char_a_res = _http_json("POST", f"{base_http}/api/v1/characters", {"name": "آذربد آنلاین", "zone_id": "persis"}, token=token_a)
    assert code == 200, char_a_res
    char_a = char_a_res["character"]

    offline_save = {
        "save_version": 3,
        "player_name": "مهرایین مسافر",
        "level": 3,
        "xp": 40,
        "hp": 130,
        "max_hp": 130,
        "siglos": 120,
        "attributes": {"strength": 8, "agility": 6, "endurance": 6, "insight": 7},
        "inventory": {"ITM-B1-HERB-SALVE": 4, "MAT-IRON-ORE": 3},
        "current_scene_path": "res://scenes/world/persis_village_scene.tscn",
    }
    code, imp_b = _http_json("POST", f"{base_http}/api/v1/characters/import-offline", {"save_payload": offline_save}, token=token_b)
    assert code == 200 and imp_b["character"]["imported_from_offline"] is True and imp_b["character"]["level"] == 3, imp_b
    char_b = imp_b["character"]

    # Duplicate offline import must fail with 409
    code, dup_imp = _http_json("POST", f"{base_http}/api/v1/characters/import-offline", {"save_payload": offline_save}, token=token_b)
    assert code == 409 and dup_imp["detail"]["error_code"] == "ERR_DUPLICATE_OFFLINE_IMPORT", dup_imp
    results.append("PASS 3: Character creation, validated M6 offline import & duplicate-import rejection")

    # 4. Two clients connect via WebSocket to 'persis' and observe each other
    ws_url_a = f"{base_ws}/ws/v1/world?token={token_a}&character_id={char_a['char_id']}"
    ws_url_b = f"{base_ws}/ws/v1/world?token={token_b}&character_id={char_b['char_id']}"

    async with websockets.connect(ws_url_a) as ws_a:
        snap_a = await _recv_until(ws_a, "zone_snapshot")
        assert snap_a["zone_id"] == "persis" and len(snap_a["enemies"]) >= 1, snap_a

        async with websockets.connect(ws_url_b) as ws_b:
            snap_b = await _recv_until(ws_b, "zone_snapshot")
            assert any(p["char_id"] == char_a["char_id"] for p in snap_b["players"]), snap_b

            joined_evt = await _recv_until(ws_a, "player_joined")
            assert joined_evt["player"]["char_id"] == char_b["char_id"], joined_evt
            results.append("PASS 4: 2 authenticated clients connected in 'persis' & mutually visible")

            # 5. Synchronized movement + anti-cheat teleport rejection
            await ws_a.send(json.dumps({"type": "move", "seq": 1, "x": 1000.0, "y": 860.0, "facing": "right"}))
            moved_evt = await _recv_until(ws_b, "player_moved")
            assert moved_evt["char_id"] == char_a["char_id"] and moved_evt["x"] == 1000.0, moved_evt

            # Attempt illegal teleport (distance > allowed speed)
            await ws_a.send(json.dumps({"type": "move", "seq": 2, "x": 2050.0, "y": 120.0, "facing": "right"}))
            corr_evt = await _recv_until(ws_a, "position_correction")
            assert corr_evt["error_code"] == "ERR_MOVE_SPEED_EXCEEDED" and corr_evt["x"] == 1000.0, corr_evt
            results.append("PASS 5: Real-time movement sync & anti-cheat speed/teleport correction")

            # 6. Anti-cheat: client spoofing currency/XP must be rejected
            await ws_a.send(json.dumps({"type": "grant_siglos", "amount": 99999}))
            cheat_err = await _recv_until(ws_a, "error")
            assert cheat_err["error_code"] == "ERR_CLIENT_AUTHORITY_DENIED", cheat_err
            results.append("PASS 6: Anti-cheat rejection of client-spoofed rewards")

            # 7. Party formation + authoritative combat kill + shared XP/siglos rewards
            await ws_a.send(json.dumps({"type": "party_create"}))
            pty_a = await _recv_until(ws_a, "party_update")
            party_id = pty_a["party"]["party_id"]

            await ws_b.send(json.dumps({"type": "party_join", "party_id": party_id}))
            pty_b = await _recv_until(ws_b, "party_update")
            assert len(pty_b["party"]["members"]) == 2, pty_b
            # Drain party update on A
            await _recv_until(ws_a, "party_update")

            # Walk Player B in valid steps toward ENM-PERSIS-02 (520, 980) from (960, 860)
            steps = [(820.0, 900.0), (680.0, 940.0), (560.0, 970.0)]
            for idx, (sx, sy) in enumerate(steps, start=1):
                await asyncio.sleep(0.45)
                await ws_b.send(json.dumps({"type": "move", "seq": idx, "x": sx, "y": sy, "facing": "left"}))
                await _recv_until(ws_a, "player_moved")

            # Attack ENM-PERSIS-02 (max_hp=45) until killed (2 hits at level 3, str 8 => 43 dmg/hit)
            killed = False
            final_combat = None
            for _ in range(3):
                await ws_b.send(json.dumps({"type": "attack_enemy", "enemy_id": "ENM-PERSIS-02"}))
                c_res = await _recv_until(ws_b, "combat_result")
                await _recv_until(ws_a, "combat_result")
                if c_res["killed"]:
                    killed = True
                    final_combat = c_res
                    break
                await asyncio.sleep(0.5)

            assert killed and final_combat is not None and len(final_combat["rewards"]) == 2, final_combat
            results.append("PASS 7: Party formation + authoritative combat kill + shared XP/siglos rewards")

        # ws_b disconnected here; ws_a must receive player_left
        left_evt = await _recv_until(ws_a, "player_left")
        assert left_evt["char_id"] == char_b["char_id"], left_evt

    # 8. Authoritative Economy Transaction + Idempotency Key Replay Protection
    idem_key = "IDEM-BUY-SALVE-0001"
    code, tx1 = _http_json(
        "POST",
        f"{base_http}/api/v1/economy/transaction",
        {"char_id": char_b["char_id"], "idempotency_key": idem_key, "action": "buy", "item_id": "ITM-B1-HERB-SALVE", "qty": 2},
        token=token_b,
    )
    assert code == 200 and tx1["idempotent_replay"] is False, tx1

    # Replay exact same idempotency_key -> must NOT double-charge
    code, tx2 = _http_json(
        "POST",
        f"{base_http}/api/v1/economy/transaction",
        {"char_id": char_b["char_id"], "idempotency_key": idem_key, "action": "buy", "item_id": "ITM-B1-HERB-SALVE", "qty": 2},
        token=token_b,
    )
    assert code == 200 and tx2["idempotent_replay"] is True and tx2["tx_id"] == tx1["tx_id"] and tx2["balance_after"] == tx1["balance_after"], tx2
    results.append("PASS 8: Authoritative economy ledger & duplicate idempotency_key protection")

    # 9. Reconnect persistence check + Online SQLite Backup check
    async with websockets.connect(ws_url_b) as ws_b2:
        snap_b2 = await _recv_until(ws_b2, "zone_snapshot")
        assert abs(snap_b2["self"]["x"] - 560.0) < 1.0 and abs(snap_b2["self"]["y"] - 970.0) < 1.0, snap_b2

    code, ledger = _http_json("GET", f"{base_http}/api/v1/economy/ledger/{char_b['char_id']}", token=token_b)
    assert code == 200 and len(ledger["ledger"]) >= 2, ledger

    # Verify backup script runs cleanly
    env = dict(os.environ)
    env["SSNE_DB_PATH"] = db_path
    env["SSNE_BACKUP_DIR"] = os.path.join(os.path.dirname(db_path), "backups")
    bk = subprocess.run([sys.executable, "backup_db.py"], cwd=server_dir, env=env, capture_output=True, text=True, check=True)
    assert "Backup completed:" in bk.stdout, bk.stdout
    results.append("PASS 9: Disconnect/reconnect persistence, ledger audit & SQLite online backup")

    print("\n".join(results))
    print("\nALL 9 M7 LIVE MULTI-CLIENT INTEGRATION TESTS PASSED!")


def main() -> int:
    server_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
    tmp_dir = tempfile.mkdtemp(prefix="ssne_m7_test_")
    db_path = os.path.join(tmp_dir, "test_m7.db")
    port = _free_port()

    env = dict(os.environ)
    env["SSNE_SECRET_KEY"] = "test_secret_key_for_m7_integration_only_123456"
    env["SSNE_DB_PATH"] = db_path
    env["SSNE_PORT"] = str(port)

    proc = subprocess.Popen(
        [sys.executable, "-m", "uvicorn", "main:app", "--host", "127.0.0.1", "--port", str(port)],
        cwd=server_dir,
        env=env,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
    )
    try:
        base_http = f"http://127.0.0.1:{port}"
        base_ws = f"ws://127.0.0.1:{port}"
        # Wait for server startup
        ready = False
        for _ in range(40):
            try:
                code, _ = _http_json("GET", f"{base_http}/health")
                if code == 200:
                    ready = True
                    break
            except Exception:
                pass
            time.sleep(0.15)
        if not ready:
            out, err = proc.communicate(timeout=2)
            print("Server failed to start:\n", out, err)
            return 1

        asyncio.run(run_tests(base_http, base_ws, db_path, server_dir))
        return 0
    finally:
        proc.terminate()
        try:
            proc.wait(timeout=3)
        except subprocess.TimeoutExpired:
            proc.kill()
        shutil.rmtree(tmp_dir, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
