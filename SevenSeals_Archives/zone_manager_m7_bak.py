"""
Seven Seals Online MMORPG Server — Authoritative World & Zone Session Manager
Manages real-time multiplayer presence, server-validated movement, authoritative combat,
party reward sharing, zone transfers, and clean disconnect/reconnect persistence.
"""
from __future__ import annotations

import asyncio
import math
import time
import uuid
from dataclasses import dataclass, field
from typing import Any, Dict, List, Optional

from fastapi import WebSocket

from config import BOOK1_ZONES, CONFIG
from database import Database


@dataclass
class LiveEnemy:
    enemy_id: str
    template: str
    name_fa: str
    x: float
    y: float
    hp: int
    max_hp: int
    xp_reward: int
    siglos_reward: int
    alive: bool = True
    respawn_at: float = 0.0

    def to_public(self) -> Dict[str, Any]:
        return {
            "enemy_id": self.enemy_id,
            "template": self.template,
            "name_fa": self.name_fa,
            "x": round(self.x, 1),
            "y": round(self.y, 1),
            "hp": self.hp,
            "max_hp": self.max_hp,
            "alive": self.alive,
        }


@dataclass
class PlayerSession:
    char_id: str
    account_id: str
    name: str
    level: int
    zone_id: str
    x: float
    y: float
    facing: str
    websocket: WebSocket
    last_seq: int = 0
    last_move_ts: float = field(default_factory=time.time)
    last_attack_ts: float = 0.0
    ws_msg_timestamps: List[float] = field(default_factory=list)

    def to_public(self) -> Dict[str, Any]:
        return {
            "char_id": self.char_id,
            "name": self.name,
            "level": self.level,
            "zone_id": self.zone_id,
            "x": round(self.x, 1),
            "y": round(self.y, 1),
            "facing": self.facing,
        }


class ZoneManager:
    def __init__(self, db: Database) -> None:
        self.db = db
        self._lock = asyncio.Lock()
        # char_id -> PlayerSession
        self.sessions: Dict[str, PlayerSession] = {}
        # zone_id -> {enemy_id -> LiveEnemy}
        self.zone_enemies: Dict[str, Dict[str, LiveEnemy]] = {}
        for z_id, z_cfg in BOOK1_ZONES.items():
            self.zone_enemies[z_id] = {}
            for e in z_cfg["enemies"]:
                self.zone_enemies[z_id][e["id"]] = LiveEnemy(
                    enemy_id=e["id"],
                    template=e["template"],
                    name_fa=e["name_fa"],
                    x=float(e["x"]),
                    y=float(e["y"]),
                    hp=int(e["max_hp"]),
                    max_hp=int(e["max_hp"]),
                    xp_reward=int(e["xp"]),
                    siglos_reward=int(e["siglos"]),
                )

    def _refresh_zone_respawns(self, zone_id: str) -> None:
        now = time.time()
        for e in self.zone_enemies.get(zone_id, {}).values():
            if not e.alive and now >= e.respawn_at:
                e.alive = True
                e.hp = e.max_hp

    async def _send_safe(self, ws: WebSocket, payload: Dict[str, Any]) -> None:
        try:
            await ws.send_json(payload)
        except Exception:
            pass

    async def broadcast_zone(
        self, zone_id: str, payload: Dict[str, Any], exclude_char_id: Optional[str] = None
    ) -> None:
        targets = [
            s.websocket
            for s in list(self.sessions.values())
            if s.zone_id == zone_id and s.char_id != exclude_char_id
        ]
        if targets:
            await asyncio.gather(*(self._send_safe(ws, payload) for ws in targets))

    async def connect_player(
        self, char: Dict[str, Any], websocket: WebSocket
    ) -> PlayerSession:
        zone_id = char["zone_id"] if char["zone_id"] in BOOK1_ZONES else "persis"
        async with self._lock:
            # Kick any stale duplicate session for the same character
            old = self.sessions.pop(char["char_id"], None)
            if old is not None:
                try:
                    await old.websocket.close(code=4001, reason="New session connected")
                except Exception:
                    pass

            session = PlayerSession(
                char_id=char["char_id"],
                account_id=char["account_id"],
                name=char["name"],
                level=int(char["level"]),
                zone_id=zone_id,
                x=float(char["pos_x"]),
                y=float(char["pos_y"]),
                facing="down",
                websocket=websocket,
            )
            self.sessions[char["char_id"]] = session
            self._refresh_zone_respawns(zone_id)

            snapshot = {
                "type": "zone_snapshot",
                "zone_id": zone_id,
                "zone_name_fa": BOOK1_ZONES[zone_id]["name_fa"],
                "world_event": BOOK1_ZONES[zone_id]["world_event"],
                "self": session.to_public(),
                "players": [
                    s.to_public()
                    for s in self.sessions.values()
                    if s.zone_id == zone_id and s.char_id != session.char_id
                ],
                "enemies": [e.to_public() for e in self.zone_enemies[zone_id].values()],
                "party": self.db.get_party_for_character(session.char_id),
                "server_time": round(time.time(), 3),
            }

        await self._send_safe(websocket, snapshot)
        await self.broadcast_zone(
            zone_id,
            {"type": "player_joined", "player": session.to_public()},
            exclude_char_id=session.char_id,
        )
        return session

    async def disconnect_player(self, char_id: str) -> None:
        async with self._lock:
            session = self.sessions.pop(char_id, None)
        if session:
            # Persist final authoritative position to DB
            self.db.update_character_position(
                session.char_id, session.zone_id, session.x, session.y
            )
            await self.broadcast_zone(
                session.zone_id,
                {"type": "player_left", "char_id": session.char_id, "name": session.name},
            )

    def _check_ws_rate_limit(self, session: PlayerSession) -> bool:
        now = time.time()
        session.ws_msg_timestamps = [t for t in session.ws_msg_timestamps if now - t < 1.0]
        if len(session.ws_msg_timestamps) >= CONFIG.rate_limit_ws_per_sec:
            return False
        session.ws_msg_timestamps.append(now)
        return True

    async def handle_message(self, session: PlayerSession, msg: Dict[str, Any]) -> None:
        if not self._check_ws_rate_limit(session):
            await self._send_safe(
                session.websocket,
                {
                    "type": "error",
                    "error_code": "ERR_RATE_LIMITED",
                    "message_fa": "تعداد درخواست‌ها بیش از حد مجاز است.",
                    "message_en": "WebSocket rate limit exceeded.",
                },
            )
            return

        msg_type = str(msg.get("type", "")).strip()

        # Explicit anti-cheat guard: reject any client attempt to self-grant rewards/stats
        if msg_type in ("grant_xp", "grant_siglos", "grant_item", "set_level", "set_hp"):
            self.db.log_audit(
                "ANTI_CHEAT_REJECT",
                {"msg_type": msg_type, "raw": msg},
                account_id=session.account_id,
                char_id=session.char_id,
                severity="WARN",
            )
            await self._send_safe(
                session.websocket,
                {
                    "type": "error",
                    "error_code": "ERR_CLIENT_AUTHORITY_DENIED",
                    "message_fa": "کلاینت مجاز به تغییر مستقیم سکه، تجربه یا اقلام نیست.",
                    "message_en": "Client is not authorized to mutate rewards, currency, or stats.",
                },
            )
            return

        if msg_type == "ping":
            await self._send_safe(
                session.websocket,
                {"type": "pong", "client_ts": msg.get("client_ts"), "server_ts": round(time.time(), 3)},
            )
            return

        if msg_type == "move":
            await self._handle_move(session, msg)
        elif msg_type == "zone_transfer":
            await self._handle_zone_transfer(session, msg)
        elif msg_type == "attack_enemy":
            await self._handle_attack_enemy(session, msg)
        elif msg_type == "party_create":
            await self._handle_party_create(session)
        elif msg_type == "party_join":
            await self._handle_party_join(session, msg)
        elif msg_type == "party_leave":
            await self._handle_party_leave(session)
        elif msg_type == "zone_chat":
            await self._handle_zone_chat(session, msg)
        else:
            await self._send_safe(
                session.websocket,
                {
                    "type": "error",
                    "error_code": "ERR_UNKNOWN_ACTION",
                    "message_fa": "دستور ارسالی ناشناخته است.",
                    "message_en": f"Unknown message type: {msg_type}",
                },
            )

    async def _handle_move(self, session: PlayerSession, msg: Dict[str, Any]) -> None:
        seq = int(msg.get("seq", 0))
        if seq <= session.last_seq:
            return  # Drop stale or duplicate packet

        try:
            tx = float(msg["x"])
            ty = float(msg["y"])
        except (KeyError, ValueError, TypeError):
            return

        bounds = BOOK1_ZONES[session.zone_id]["bounds"]
        tx = max(bounds[0], min(bounds[1], tx))
        ty = max(bounds[2], min(bounds[3], ty))

        now = time.time()
        dt = max(0.05, min(2.0, now - session.last_move_ts))
        dist = math.hypot(tx - session.x, ty - session.y)
        max_allowed = CONFIG.max_move_speed_px_s * dt + CONFIG.move_jitter_allowance_px

        if dist > max_allowed:
            self.db.log_audit(
                "MOVEMENT_SPEED_REJECT",
                {"dist": round(dist, 1), "max_allowed": round(max_allowed, 1), "zone_id": session.zone_id},
                account_id=session.account_id,
                char_id=session.char_id,
                severity="WARN",
            )
            await self._send_safe(
                session.websocket,
                {
                    "type": "position_correction",
                    "error_code": "ERR_MOVE_SPEED_EXCEEDED",
                    "message_fa": "حرکت غیرمجاز اصلاح شد.",
                    "x": round(session.x, 1),
                    "y": round(session.y, 1),
                    "seq": seq,
                },
            )
            return

        session.last_seq = seq
        session.last_move_ts = now
        session.x = tx
        session.y = ty
        facing = str(msg.get("facing", session.facing))[:12]
        if facing in ("up", "down", "left", "right"):
            session.facing = facing

        await self.broadcast_zone(
            session.zone_id,
            {
                "type": "player_moved",
                "char_id": session.char_id,
                "x": round(session.x, 1),
                "y": round(session.y, 1),
                "facing": session.facing,
                "seq": seq,
            },
            exclude_char_id=session.char_id,
        )

    async def _handle_zone_transfer(self, session: PlayerSession, msg: Dict[str, Any]) -> None:
        target_zone = str(msg.get("target_zone", "")).strip()
        if target_zone not in BOOK1_ZONES:
            await self._send_safe(
                session.websocket,
                {
                    "type": "error",
                    "error_code": "ERR_INVALID_ZONE",
                    "message_fa": "منطقه انتخاب‌شده معتبر نیست.",
                    "message_en": f"Invalid zone: {target_zone}",
                },
            )
            return

        old_zone = session.zone_id
        spawn_x, spawn_y = BOOK1_ZONES[target_zone]["spawn"]

        await self.broadcast_zone(
            old_zone,
            {"type": "player_left", "char_id": session.char_id, "name": session.name},
            exclude_char_id=session.char_id,
        )

        async with self._lock:
            session.zone_id = target_zone
            session.x = spawn_x
            session.y = spawn_y
            session.last_move_ts = time.time()
            self._refresh_zone_respawns(target_zone)
            self.db.update_character_position(session.char_id, target_zone, spawn_x, spawn_y)
            snapshot = {
                "type": "zone_snapshot",
                "zone_id": target_zone,
                "zone_name_fa": BOOK1_ZONES[target_zone]["name_fa"],
                "world_event": BOOK1_ZONES[target_zone]["world_event"],
                "self": session.to_public(),
                "players": [
                    s.to_public()
                    for s in self.sessions.values()
                    if s.zone_id == target_zone and s.char_id != session.char_id
                ],
                "enemies": [e.to_public() for e in self.zone_enemies[target_zone].values()],
                "party": self.db.get_party_for_character(session.char_id),
                "server_time": round(time.time(), 3),
            }

        await self._send_safe(session.websocket, snapshot)
        await self.broadcast_zone(
            target_zone,
            {"type": "player_joined", "player": session.to_public()},
            exclude_char_id=session.char_id,
        )

    async def _handle_attack_enemy(self, session: PlayerSession, msg: Dict[str, Any]) -> None:
        now = time.time()
        if now - session.last_attack_ts < CONFIG.attack_cooldown_s:
            await self._send_safe(
                session.websocket,
                {
                    "type": "error",
                    "error_code": "ERR_ATTACK_COOLDOWN",
                    "message_fa": "حمله هنوز آماده نیست.",
                    "message_en": "Attack cooldown active.",
                },
            )
            return

        enemy_id = str(msg.get("enemy_id", "")).strip()
        zone_enemies = self.zone_enemies.get(session.zone_id, {})
        self._refresh_zone_respawns(session.zone_id)
        enemy = zone_enemies.get(enemy_id)
        if not enemy or not enemy.alive:
            await self._send_safe(
                session.websocket,
                {
                    "type": "error",
                    "error_code": "ERR_ENEMY_UNAVAILABLE",
                    "message_fa": "دشمن مورد نظر در دسترس نیست.",
                    "message_en": "Enemy not found or already defeated.",
                },
            )
            return

        dist = math.hypot(enemy.x - session.x, enemy.y - session.y)
        if dist > CONFIG.attack_range_px:
            await self._send_safe(
                session.websocket,
                {
                    "type": "error",
                    "error_code": "ERR_OUT_OF_RANGE",
                    "message_fa": "برای حمله باید به دشمن نزدیک‌تر شوید.",
                    "message_en": f"Target out of range ({round(dist, 1)}px > {CONFIG.attack_range_px}px).",
                },
            )
            return

        session.last_attack_ts = now
        # Authoritative damage calculation from DB stats (never client-supplied damage!)
        char = self.db.get_character(session.char_id)
        if not char:
            return
        strength = int(char["attributes"].get("strength", 5))
        damage = 18 + (strength * 2) + (int(char["level"]) * 3)
        enemy.hp = max(0, enemy.hp - damage)
        killed = enemy.hp == 0

        rewards: List[Dict[str, Any]] = []
        if killed:
            enemy.alive = False
            enemy.respawn_at = now + 20.0
            kill_nonce = uuid.uuid4().hex[:10]

            # Share rewards with online party members in the same zone
            recipients = [session.char_id]
            party = self.db.get_party_for_character(session.char_id)
            if party:
                for m in party["members"]:
                    cid = m["char_id"]
                    if cid != session.char_id and cid in self.sessions and self.sessions[cid].zone_id == session.zone_id:
                        recipients.append(cid)

            share_xp = max(5, int(enemy.xp_reward / len(recipients)))
            share_siglos = max(2, int(enemy.siglos_reward / len(recipients)))
            for cid in recipients:
                updated = self.db.award_combat_reward(
                    char_id=cid,
                    xp_gain=share_xp,
                    siglos_gain=share_siglos,
                    enemy_id=enemy.enemy_id,
                    idempotency_key=f"KILL-{enemy.enemy_id}-{kill_nonce}-{cid}",
                )
                if updated:
                    if cid in self.sessions:
                        self.sessions[cid].level = int(updated["level"])
                    rewards.append(
                        {
                            "char_id": cid,
                            "xp_gain": share_xp,
                            "siglos_gain": share_siglos,
                            "new_level": updated["level"],
                            "new_xp": updated["xp"],
                            "new_siglos": updated["siglos"],
                        }
                    )

        await self.broadcast_zone(
            session.zone_id,
            {
                "type": "combat_result",
                "attacker_char_id": session.char_id,
                "attacker_name": session.name,
                "enemy": enemy.to_public(),
                "damage": damage,
                "killed": killed,
                "rewards": rewards,
            },
        )

    async def _handle_party_create(self, session: PlayerSession) -> None:
        party = self.db.create_party(session.char_id, session.zone_id)
        await self._send_safe(session.websocket, {"type": "party_update", "party": party})

    async def _handle_party_join(self, session: PlayerSession, msg: Dict[str, Any]) -> None:
        party_id = str(msg.get("party_id", "")).strip()
        party = self.db.join_party(party_id, session.char_id)
        if not party:
            await self._send_safe(
                session.websocket,
                {
                    "type": "error",
                    "error_code": "ERR_PARTY_JOIN_FAILED",
                    "message_fa": "ورود به گروه ممکن نشد (گروه یافت نشد یا پر است).",
                    "message_en": "Could not join party.",
                },
            )
            return
        for m in party["members"]:
            ms = self.sessions.get(m["char_id"])
            if ms:
                await self._send_safe(ms.websocket, {"type": "party_update", "party": party})

    async def _handle_party_leave(self, session: PlayerSession) -> None:
        old_party_id = self.db.leave_party(session.char_id)
        await self._send_safe(session.websocket, {"type": "party_update", "party": None})
        if old_party_id:
            updated = self.db.get_party(old_party_id)
            if updated:
                for m in updated["members"]:
                    ms = self.sessions.get(m["char_id"])
                    if ms:
                        await self._send_safe(ms.websocket, {"type": "party_update", "party": updated})

    async def _handle_zone_chat(self, session: PlayerSession, msg: Dict[str, Any]) -> None:
        text = str(msg.get("text", "")).strip()
        if not text or len(text) > 200:
            return
        await self.broadcast_zone(
            session.zone_id,
            {
                "type": "zone_chat",
                "char_id": session.char_id,
                "name": session.name,
                "text": text,
                "ts": round(time.time(), 2),
            },
        )

    def get_world_status(self) -> Dict[str, Any]:
        counts: Dict[str, int] = {z: 0 for z in BOOK1_ZONES}
        for s in self.sessions.values():
            if s.zone_id in counts:
                counts[s.zone_id] += 1
        return {
            "online_players": len(self.sessions),
            "zones": [
                {
                    "zone_id": z_id,
                    "name_fa": cfg["name_fa"],
                    "world_event": cfg["world_event"],
                    "price_mod": cfg["price_mod"],
                    "players": counts[z_id],
                }
                for z_id, cfg in BOOK1_ZONES.items()
            ],
        }
