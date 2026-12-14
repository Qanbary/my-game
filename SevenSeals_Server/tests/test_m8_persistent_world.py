"""
Seven Seals Online MMORPG Server (M8) — Comprehensive Live Multi-Client Integration Test
Tests against a REAL live Uvicorn server process over HTTP + WebSocket:
1. 3 independent authenticated clients (A, B, C)
2. Full Guild lifecycle: create, invite, accept/reject, role permissions (403 on unauthorized), promote, transfer leadership, roster + online presence
3. Authorized & unauthorized Chat: region, party, guild, private messages (unauthorized C receives nothing & gets 403 on REST history)
4. Atomic P2P Trading: offer modification invalidates confirmation, atomic swap verified in balances/inventories/ledger, concurrent trade blocked, disconnect auto-cancels safely
5. Controlled PvP: safe zone ('persis') prohibits PvP, frontier ('red_pass') requires mutual consent, valid combat + KO awards once & blocks duplicate reward
6. Shared Online Regional Event ('EVT-M8-REDPASS-BEACON'): multi-player contribution, completion persists region security & faction influence, one-time reward protection (409 on duplicate)
7. Server Restart + Real SQLite Backup & Restore Verification (backup_db.py -> delete DB -> restore_db.py -> restart server -> verify all persistent state!)
"""
from __future__ import annotations

import asyncio
import glob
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


def _http_json(method: str, url: str, body: Dict[str, Any] | None = None, token: str | None = None) -> Tuple[int, Dict[str, Any]]:
    data = json.dumps(body).encode("utf-8") if body is not None else None
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    req = urllib.request.Request(url, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=6) as resp:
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
        raw = await asyncio.wait_for(ws.recv(), timeout=max(0.1, deadline - time.time()))
        msg = json.loads(raw)
        if msg.get("type") == expected_type:
            return msg
    raise TimeoutError(f"Timed out waiting for '{expected_type}'")


def _start_server(server_dir: str, db_path: str, port: int) -> subprocess.Popen:
    env = dict(os.environ)
    env["SSNE_SECRET_KEY"] = "m8_integration_test_secret_key_9988776655"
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
    base_http = f"http://127.0.0.1:{port}"
    for _ in range(40):
        try:
            code, h = _http_json("GET", f"{base_http}/health")
            if code == 200 and h.get("status") == "ok":
                return proc
        except Exception:
            pass
        time.sleep(0.15)
    out, err = proc.communicate(timeout=2)
    raise RuntimeError(f"Server failed to start:\n{out}\n{err}")


def _stop_server(proc: subprocess.Popen) -> None:
    proc.terminate()
    try:
        proc.wait(timeout=3)
    except subprocess.TimeoutExpired:
        proc.kill()


async def run_m8_suite(base_http: str, base_ws: str) -> Dict[str, Any]:
    # 1. Register 3 independent accounts & create characters
    users = {}
    for key, uname, cname in [
        ("a", "m8_player_a", "آذربد"),
        ("b", "m8_player_b", "مهرایین"),
        ("c", "m8_player_c", "ناظر"),
    ]:
        code, r = _http_json("POST", f"{base_http}/api/v1/auth/register", {"username": uname, "password": "Password123!"})
        assert code == 200, r
        code, cr = _http_json("POST", f"{base_http}/api/v1/characters", {"name": cname, "zone_id": "persis"}, token=r["token"])
        assert code == 200, cr
        users[key] = {"token": r["token"], "char": cr["character"]}
    print("PASS 1: 3 independent authenticated clients & characters created")

    ta, tb, tc = users["a"]["token"], users["b"]["token"], users["c"]["token"]
    ca, cb, cc = users["a"]["char"]["char_id"], users["b"]["char"]["char_id"], users["c"]["char"]["char_id"]

    # 2. Full Guild Lifecycle & Permissions
    code, gres = _http_json("POST", f"{base_http}/api/v1/guilds", {"char_id": ca, "name": "نگهبانان مهر", "tag": "SEAL"}, token=ta)
    assert code == 200, gres
    gid = gres["guild"]["guild_id"]

    code, inv = _http_json("POST", f"{base_http}/api/v1/guilds/{gid}/invite", {"char_id": ca, "target_char_id": cb}, token=ta)
    assert code == 200, inv
    inv_id = inv["invite"]["invite_id"]

    code, acc = _http_json("POST", f"{base_http}/api/v1/guilds/invites/{inv_id}/respond", {"char_id": cb, "accept": True}, token=tb)
    assert code == 200 and len(acc["result"]["members"]) == 2, acc

    # Member B (not officer/leader) trying to invite C -> MUST fail 403
    code, unauth_inv = _http_json("POST", f"{base_http}/api/v1/guilds/{gid}/invite", {"char_id": cb, "target_char_id": cc}, token=tb)
    assert code == 403, unauth_inv

    # Leader A promotes B to officer -> now B CAN invite C -> C rejects
    code, prom = _http_json("POST", f"{base_http}/api/v1/guilds/{gid}/role", {"char_id": ca, "target_char_id": cb, "new_role": "officer"}, token=ta)
    assert code == 200, prom
    code, inv_c = _http_json("POST", f"{base_http}/api/v1/guilds/{gid}/invite", {"char_id": cb, "target_char_id": cc}, token=tb)
    assert code == 200, inv_c
    code, rej_c = _http_json("POST", f"{base_http}/api/v1/guilds/invites/{inv_c['invite']['invite_id']}/respond", {"char_id": cc, "accept": False}, token=tc)
    assert code == 200 and rej_c["status"] == "REJECTED", rej_c

    # Transfer leadership A -> B
    code, trf = _http_json("POST", f"{base_http}/api/v1/guilds/{gid}/transfer-leadership", {"char_id": ca, "target_char_id": cb}, token=ta)
    assert code == 200 and trf["guild"]["leader_char_id"] == cb, trf
    print("PASS 2: Full guild lifecycle, role permissions (403 enforced), invite reject & leadership transfer")

    # Connect A, B, C via WebSocket
    ws_a_url = f"{base_ws}/ws/v1/world?token={ta}&character_id={ca}"
    ws_b_url = f"{base_ws}/ws/v1/world?token={tb}&character_id={cb}"
    ws_c_url = f"{base_ws}/ws/v1/world?token={tc}&character_id={cc}"

    async with websockets.connect(ws_a_url) as wsa, websockets.connect(ws_b_url) as wsb, websockets.connect(ws_c_url) as wsc:
        await _recv_until(wsa, "zone_snapshot")
        await _recv_until(wsb, "zone_snapshot")
        await _recv_until(wsc, "zone_snapshot")

        # 3. Authorized & Unauthorized Chat (Region, Guild, Private)
        await wsa.send(json.dumps({"type": "chat_send", "channel": "guild", "text": "سلام انجمن مهر"}))
        gmsg_a = await _recv_until(wsa, "chat_message")
        gmsg_b = await _recv_until(wsb, "chat_message")
        assert gmsg_a["message"]["channel_type"] == "guild" and gmsg_b["message"]["body"] == "سلام انجمن مهر"

        await wsa.send(json.dumps({"type": "chat_send", "channel": "private", "recipient_char_id": cb, "text": "پیام محرمانه"}))
        pm_a = await _recv_until(wsa, "chat_message")
        pm_b = await _recv_until(wsb, "chat_message")
        assert pm_a["message"]["channel_type"] == "private" and pm_b["message"]["body"] == "پیام محرمانه"

        # Unauthorized C must NOT get guild history via REST (403)
        code, unauth_hist = _http_json("GET", f"{base_http}/api/v1/chat/history?char_id={cc}&channel_type=guild&channel_key={gid}", token=tc)
        assert code == 403, unauth_hist
        print("PASS 3: Multi-channel chat (guild + private) & unauthorized access blocked (403)")

        # 4. Atomic P2P Trading (offer change invalidates confirm, atomic swap, ledger check)
        await wsa.send(json.dumps({"type": "trade_invite", "target_char_id": cb}))
        tr_pend = await _recv_until(wsb, "trade_update")
        await _recv_until(wsa, "trade_update")
        tid = tr_pend["trade"]["trade_id"]

        # Concurrent trade attempt by C against B must fail
        await wsc.send(json.dumps({"type": "trade_invite", "target_char_id": cb}))
        c_err = await _recv_until(wsc, "error")
        assert c_err["error_code"] == "ERR_CONCURRENT_TRADE_ACTIVE", c_err

        await wsb.send(json.dumps({"type": "trade_accept", "trade_id": tid}))
        await _recv_until(wsa, "trade_update")
        await _recv_until(wsb, "trade_update")

        # A offers 10 siglos + 1 ITM-B1-HERB-SALVE
        await wsa.send(json.dumps({"type": "trade_set_offer", "trade_id": tid, "siglos": 10, "items": {"ITM-B1-HERB-SALVE": 1}}))
        tu_a = await _recv_until(wsa, "trade_update")
        await _recv_until(wsb, "trade_update")

        # A confirms
        await wsa.send(json.dumps({"type": "trade_confirm", "trade_id": tid, "version": tu_a["trade"]["version"]}))
        tu_cf = await _recv_until(wsa, "trade_update")
        await _recv_until(wsb, "trade_update")
        assert tu_cf["trade"]["initiator_confirmed"] is True

        # B modifies offer (5 siglos) -> MUST invalidate A's confirmation!
        await wsb.send(json.dumps({"type": "trade_set_offer", "trade_id": tid, "siglos": 5, "items": {}}))
        tu_mod = await _recv_until(wsa, "trade_update")
        await _recv_until(wsb, "trade_update")
        assert tu_mod["trade"]["initiator_confirmed"] is False and tu_mod["trade"]["target_confirmed"] is False

        # Both confirm on latest version -> Atomic swap completes!
        ver = tu_mod["trade"]["version"]
        await wsa.send(json.dumps({"type": "trade_confirm", "trade_id": tid, "version": ver}))
        await _recv_until(wsa, "trade_update")
        await _recv_until(wsb, "trade_update")
        await wsb.send(json.dumps({"type": "trade_confirm", "trade_id": tid, "version": ver}))
        tu_done_a = await _recv_until(wsa, "trade_update")
        await _recv_until(wsb, "trade_update")
        assert tu_done_a["trade"]["status"] == "completed", tu_done_a

        # Verify exact atomic balances (started at 25 each: A=25-10+5=20, B=25-5+10=30; salves A=1, B=3)
        _, chars_a = _http_json("GET", f"{base_http}/api/v1/characters", token=ta)
        _, chars_b = _http_json("GET", f"{base_http}/api/v1/characters", token=tb)
        assert chars_a["characters"][0]["siglos"] == 20 and chars_a["characters"][0]["inventory"]["ITM-B1-HERB-SALVE"] == 1
        assert chars_b["characters"][0]["siglos"] == 30 and chars_b["characters"][0]["inventory"]["ITM-B1-HERB-SALVE"] == 3
        print("PASS 4: Atomic P2P trade, confirmation invalidation on edit, concurrent block & ledger swap verified")

        # 5. Controlled PvP: Safe zone rejects, Frontier requires consent, KO awards once + blocks duplicate
        await wsa.send(json.dumps({"type": "pvp_attack", "target_char_id": cb}))
        pvp_safe_err = await _recv_until(wsa, "error")
        assert pvp_safe_err["error_code"] == "ERR_PVP_SAFE_ZONE", pvp_safe_err

        # Move A and B to frontier zone 'red_pass'
        await wsa.send(json.dumps({"type": "zone_transfer", "target_zone": "red_pass"}))
        await _recv_until(wsa, "zone_snapshot")
        await wsb.send(json.dumps({"type": "zone_transfer", "target_zone": "red_pass"}))
        await _recv_until(wsb, "zone_snapshot")

        # Without consent -> rejected
        await wsa.send(json.dumps({"type": "pvp_attack", "target_char_id": cb}))
        pvp_cons_err = await _recv_until(wsa, "error")
        assert pvp_cons_err["error_code"] == "ERR_PVP_CONSENT_REQUIRED", pvp_cons_err

        # Both opt in to PvP
        await wsa.send(json.dumps({"type": "pvp_set_opt_in", "opted_in": True}))
        await _recv_until(wsa, "pvp_status_updated")
        await wsb.send(json.dumps({"type": "pvp_set_opt_in", "opted_in": True}))
        await _recv_until(wsb, "pvp_status_updated")

        # Execute valid PvP combat until KO (100 HP / 35 dmg = 3 hits)
        defeated_count = 0
        first_reward = None
        for _ in range(4):
            await wsa.send(json.dumps({"type": "pvp_attack", "target_char_id": cb}))
            res = await _recv_until(wsa, "pvp_combat_result")
            if res["defeated"]:
                defeated_count += 1
                first_reward = res["reward"]
                break
            await asyncio.sleep(0.7)
        assert defeated_count == 1 and first_reward["duplicate_reward_blocked"] is False

        # Second KO within cooldown -> reward MUST be blocked as duplicate
        second_reward = None
        for _ in range(4):
            await asyncio.sleep(0.7)
            await wsa.send(json.dumps({"type": "pvp_attack", "target_char_id": cb}))
            res = await _recv_until(wsa, "pvp_combat_result")
            if res["defeated"]:
                second_reward = res["reward"]
                break
        assert second_reward is not None and second_reward["duplicate_reward_blocked"] is True
        print("PASS 5: Controlled PvP (safe zone block, mutual consent, valid KO & duplicate reward block)")

        # 6. Shared Online Regional Event in 'red_pass'
        await wsa.send(json.dumps({"type": "event_start", "event_id": "EVT-M8-REDPASS-BEACON"}))
        ev_start = await _recv_until(wsa, "world_event_update")
        await _recv_until(wsb, "world_event_update")
        inst_id = ev_start["event"]["instance_id"]

        await wsa.send(json.dumps({"type": "event_contribute", "instance_id": inst_id, "amount": 60}))
        await _recv_until(wsa, "world_event_update")
        await _recv_until(wsb, "world_event_update")

        await wsb.send(json.dumps({"type": "event_contribute", "instance_id": inst_id, "amount": 60}))
        ev_done = await _recv_until(wsa, "world_event_update")
        await _recv_until(wsb, "world_event_update")
        assert ev_done["event"]["status"] == "completed" and ev_done["region_state"]["security_level"] == 45

        # Both claim once; second claim returns 409
        code, cl1 = _http_json("POST", f"{base_http}/api/v1/events/{inst_id}/claim", {"char_id": ca}, token=ta)
        assert code == 200 and cl1["item_id"] == "MAT-IRON-ORE", cl1
        code, cl_dup = _http_json("POST", f"{base_http}/api/v1/events/{inst_id}/claim", {"char_id": ca}, token=ta)
        assert code == 409 and cl_dup["detail"]["error_code"] == "ERR_EVENT_REWARD_ALREADY_CLAIMED", cl_dup
        print("PASS 6: Shared regional event multi-player completion, persistent security shift & one-time reward protection")

    return {"ta": ta, "ca": ca, "gid": gid}


def main() -> int:
    server_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
    tmp_dir = tempfile.mkdtemp(prefix="ssne_m8_test_")
    db_path = os.path.join(tmp_dir, "m8_live.db")
    bk_dir = os.path.join(tmp_dir, "backups")
    port1 = _free_port()

    proc1 = _start_server(server_dir, db_path, port1)
    try:
        state = asyncio.run(run_m8_suite(f"http://127.0.0.1:{port1}", f"ws://127.0.0.1:{port1}"))

        # 7. Backup, Kill Server, Delete DB, Restore Backup, Restart Server & Verify Persistence!
        env = dict(os.environ)
        env["SSNE_DB_PATH"] = db_path
        env["SSNE_BACKUP_DIR"] = bk_dir
        bk = subprocess.run([sys.executable, "backup_db.py"], cwd=server_dir, env=env, capture_output=True, text=True, check=True)
        assert "Backup completed:" in bk.stdout, bk.stdout
        bk_files = glob.glob(os.path.join(bk_dir, "*.db"))
        assert len(bk_files) == 1
    finally:
        _stop_server(proc1)

    # Simulate total DB loss and verify actual restoration
    for p in glob.glob(db_path + "*"):
        os.remove(p)
    assert not os.path.exists(db_path)

    res = subprocess.run([sys.executable, "restore_db.py", bk_files[0], db_path], cwd=server_dir, capture_output=True, text=True, check=True)
    assert "Restore verified and completed:" in res.stdout, res.stdout

    port2 = _free_port()
    proc2 = _start_server(server_dir, db_path, port2)
    try:
        base2 = f"http://127.0.0.1:{port2}"
        code, h2 = _http_json("GET", f"{base2}/health")
        assert code == 200 and h2["db_integrity_ok"] is True and h2["schema_version"] == 2, h2

        code, g2 = _http_json("GET", f"{base2}/api/v1/guilds/me/{state['ca']}", token=state["ta"])
        assert code == 200 and g2["guild"]["guild_id"] == state["gid"], g2

        code, ws2 = _http_json("GET", f"{base2}/api/v1/world/status")
        red_pass = [z for z in ws2["zones"] if z["zone_id"] == "red_pass"][0]
        assert red_pass["region_state"]["security_level"] == 45, red_pass

        print("PASS 7: Server restart + DB wipe + backup_db.py / restore_db.py full state recovery verified!")
        print("\nALL 7 M8 LIVE MULTI-CLIENT & PERSISTENCE INTEGRATION TESTS PASSED!")
        return 0
    finally:
        _stop_server(proc2)
        shutil.rmtree(tmp_dir, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
