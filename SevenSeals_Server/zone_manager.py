"""
Seven Seals Online MMORPG Server — Authoritative World, Social, Trade, PvP & Events Manager (M8)
"""
from __future__ import annotations

import asyncio
import math
import time
import uuid
from dataclasses import dataclass, field
from typing import Any, Dict, List, Optional

from fastapi import WebSocket

from config import BOOK1_ZONES, CONFIG, SHARED_WORLD_EVENTS
from database import Database, canonical_pm_key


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
    hp: int
    max_hp: int
    pvp_opted_in: bool
    zone_id: str
    x: float
    y: float
    facing: str
    websocket: WebSocket
    last_seq: int = 0
    last_move_ts: float = field(default_factory=time.time)
    last_attack_ts: float = 0.0
    last_pvp_attack_ts: float = 0.0
    ws_msg_timestamps: List[float] = field(default_factory=list)
    chat_timestamps: List[float] = field(default_factory=list)
    last_chat_body: str = ""

    def to_public(self) -> Dict[str, Any]:
        return {
            "char_id": self.char_id,
            "name": self.name,
            "level": self.level,
            "hp": self.hp,
            "max_hp": self.max_hp,
            "pvp_opted_in": self.pvp_opted_in,
            "zone_id": self.zone_id,
            "x": round(self.x, 1),
            "y": round(self.y, 1),
            "facing": self.facing,
        }


class ZoneManager:
    def __init__(self, db: Database) -> None:
        self.db = db
        self._lock = asyncio.Lock()
        self.sessions: Dict[str, PlayerSession] = {}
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

    def online_char_ids(self) -> set:
        return set(self.sessions.keys())

    def _refresh_zone_respawns(self, zone_id: str) -> None:
        now = time.time()
        for e in self.zone_enemies.get(zone_id, {}).values():
            if not e.alive and now >= e.respawn_at:
                e.alive = True
                e.hp = e.max_hp

    async def send_to_char(self, char_id: str, payload: Dict[str, Any]) -> None:
        sess = self.sessions.get(char_id)
        if sess:
            await self._send_safe(sess.websocket, payload)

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

    def _build_zone_snapshot(self, session: PlayerSession) -> Dict[str, Any]:
        z_id = session.zone_id
        z_cfg = BOOK1_ZONES[z_id]
        party = self.db.get_party_for_character(session.char_id)
        guild = self.db.get_guild_for_character(session.char_id, online_char_ids=self.online_char_ids())
        recent_chat = {
            "region": self.db.get_chat_history("region", z_id, limit=15),
            "party": self.db.get_chat_history("party", party["party_id"], limit=15) if party else [],
            "guild": self.db.get_chat_history("guild", guild["guild_id"], limit=15) if guild else [],
        }
        return {
            "type": "zone_snapshot",
            "zone_id": z_id,
            "zone_name_fa": z_cfg["name_fa"],
            "pvp_mode": z_cfg["pvp_mode"],
            "region_state": self.db.get_region_state(z_id),
            "world_event": z_cfg["world_event"],
            "active_events": self.db.list_active_events(z_id),
            "self": session.to_public(),
            "players": [
                s.to_public()
                for s in self.sessions.values()
                if s.zone_id == z_id and s.char_id != session.char_id
            ],
            "enemies": [e.to_public() for e in self.zone_enemies[z_id].values()],
            "party": party,
            "guild": guild,
            "recent_chat": recent_chat,
            "server_time": round(time.time(), 3),
        }

    async def connect_player(self, char: Dict[str, Any], websocket: WebSocket) -> PlayerSession:
        zone_id = char["zone_id"] if char["zone_id"] in BOOK1_ZONES else "persis"
        async with self._lock:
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
                hp=int(char["hp"]),
                max_hp=int(char["max_hp"]),
                pvp_opted_in=bool(char.get("pvp_opted_in", False)),
                zone_id=zone_id,
                x=float(char["pos_x"]),
                y=float(char["pos_y"]),
                facing="down",
                websocket=websocket,
            )
            self.sessions[char["char_id"]] = session
            self._refresh_zone_respawns(zone_id)
            snapshot = self._build_zone_snapshot(session)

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
            self.db.update_character_position(session.char_id, session.zone_id, session.x, session.y)
            self.db.set_character_hp(session.char_id, session.hp)
            # Safely cancel any open trades involving disconnecting player & notify peer
            cancelled_trades = self.db.cancel_active_trades_for_char(session.char_id, reason="peer_disconnected")
            for tr in cancelled_trades:
                peer = tr["target_char_id"] if tr["initiator_char_id"] == session.char_id else tr["initiator_char_id"]
                await self.send_to_char(peer, {"type": "trade_update", "trade": tr})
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
        elif msg_type == "move":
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
        elif msg_type in ("zone_chat", "chat_send"):
            await self._handle_chat_send(session, msg)
        elif msg_type == "pvp_set_opt_in":
            await self._handle_pvp_opt_in(session, msg)
        elif msg_type == "pvp_attack":
            await self._handle_pvp_attack(session, msg)
        elif msg_type == "trade_invite":
            await self._handle_trade_invite(session, msg)
        elif msg_type == "trade_accept":
            await self._handle_trade_accept(session, msg)
        elif msg_type == "trade_set_offer":
            await self._handle_trade_set_offer(session, msg)
        elif msg_type == "trade_confirm":
            await self._handle_trade_confirm(session, msg)
        elif msg_type == "trade_cancel":
            await self._handle_trade_cancel(session, msg)
        elif msg_type == "event_start":
            await self._handle_event_start(session, msg)
        elif msg_type == "event_contribute":
            await self._handle_event_contribute(session, msg)
        elif msg_type == "event_claim_reward":
            await self._handle_event_claim_reward(session, msg)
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

    # ---------- Movement & Zone Transfer ----------

    async def _handle_move(self, session: PlayerSession, msg: Dict[str, Any]) -> None:
        seq = int(msg.get("seq", 0))
        if seq <= session.last_seq:
            return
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
            snapshot = self._build_zone_snapshot(session)

        await self._send_safe(session.websocket, snapshot)
        await self.broadcast_zone(
            target_zone,
            {"type": "player_joined", "player": session.to_public()},
            exclude_char_id=session.char_id,
        )

    # ---------- PvE Combat ----------

    async def _handle_attack_enemy(self, session: PlayerSession, msg: Dict[str, Any]) -> None:
        now = time.time()
        if now - session.last_attack_ts < CONFIG.attack_cooldown_s:
            await self._send_safe(
                session.websocket,
                {"type": "error", "error_code": "ERR_ATTACK_COOLDOWN", "message_fa": "حمله هنوز آماده نیست."},
            )
            return

        enemy_id = str(msg.get("enemy_id", "")).strip()
        self._refresh_zone_respawns(session.zone_id)
        enemy = self.zone_enemies.get(session.zone_id, {}).get(enemy_id)
        if not enemy or not enemy.alive:
            await self._send_safe(
                session.websocket,
                {"type": "error", "error_code": "ERR_ENEMY_UNAVAILABLE", "message_fa": "دشمن در دسترس نیست."},
            )
            return

        dist = math.hypot(enemy.x - session.x, enemy.y - session.y)
        if dist > CONFIG.attack_range_px:
            await self._send_safe(
                session.websocket,
                {"type": "error", "error_code": "ERR_OUT_OF_RANGE", "message_fa": "برای حمله باید نزدیک‌تر شوید."},
            )
            return

        session.last_attack_ts = now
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
                    source_id=enemy.enemy_id,
                    idempotency_key=f"KILL-{enemy.enemy_id}-{kill_nonce}-{cid}",
                )
                if updated:
                    if cid in self.sessions:
                        self.sessions[cid].level = int(updated["level"])
                        self.sessions[cid].max_hp = int(updated["max_hp"])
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

    # ---------- Party ----------

    async def _handle_party_create(self, session: PlayerSession) -> None:
        party = self.db.create_party(session.char_id, session.zone_id)
        await self._send_safe(session.websocket, {"type": "party_update", "party": party})

    async def _handle_party_join(self, session: PlayerSession, msg: Dict[str, Any]) -> None:
        party_id = str(msg.get("party_id", "")).strip()
        party = self.db.join_party(party_id, session.char_id)
        if not party:
            await self._send_safe(
                session.websocket,
                {"type": "error", "error_code": "ERR_PARTY_JOIN_FAILED", "message_fa": "ورود به گروه ممکن نشد."},
            )
            return
        for m in party["members"]:
            await self.send_to_char(m["char_id"], {"type": "party_update", "party": party})

    async def _handle_party_leave(self, session: PlayerSession) -> None:
        old_party_id = self.db.leave_party(session.char_id)
        await self._send_safe(session.websocket, {"type": "party_update", "party": None})
        if old_party_id:
            updated = self.db.get_party(old_party_id)
            if updated:
                for m in updated["members"]:
                    await self.send_to_char(m["char_id"], {"type": "party_update", "party": updated})

    # ---------- Multi-Channel Authorized Chat ----------

    async def _handle_chat_send(self, session: PlayerSession, msg: Dict[str, Any]) -> None:
        now = time.time()
        session.chat_timestamps = [t for t in session.chat_timestamps if now - t < 10.0]
        if len(session.chat_timestamps) >= CONFIG.chat_rate_limit_per_10s:
            await self._send_safe(
                session.websocket,
                {"type": "error", "error_code": "ERR_CHAT_RATE_LIMITED", "message_fa": "ارسال پیام بیش از حد سریع است."},
            )
            return

        body = str(msg.get("text", msg.get("body", ""))).strip()
        if not body or len(body) > CONFIG.chat_max_len:
            await self._send_safe(
                session.websocket,
                {"type": "error", "error_code": "ERR_CHAT_INVALID_LENGTH", "message_fa": "طول پیام نامعتبر است (حداکثر ۲۲۰ کاراکتر)."},
            )
            return

        if body == session.last_chat_body and session.chat_timestamps and (now - session.chat_timestamps[-1]) < 3.0:
            await self._send_safe(
                session.websocket,
                {"type": "error", "error_code": "ERR_CHAT_SPAM", "message_fa": "ارسال پیام تکراری پشت سر هم مجاز نیست."},
            )
            return

        channel_type = str(msg.get("channel", "region")).strip().lower()
        if msg.get("type") == "zone_chat":
            channel_type = "region"

        if channel_type == "region":
            saved = self.db.save_chat_message("region", session.zone_id, session.char_id, session.name, body)
            session.chat_timestamps.append(now)
            session.last_chat_body = body
            await self.broadcast_zone(session.zone_id, {"type": "chat_message", "message": saved})
        elif channel_type == "party":
            party = self.db.get_party_for_character(session.char_id)
            if not party:
                await self._send_safe(
                    session.websocket,
                    {"type": "error", "error_code": "ERR_NOT_IN_PARTY", "message_fa": "برای چت گروهی باید عضو یک گروه باشید."},
                )
                return
            saved = self.db.save_chat_message("party", party["party_id"], session.char_id, session.name, body)
            session.chat_timestamps.append(now)
            session.last_chat_body = body
            for m in party["members"]:
                await self.send_to_char(m["char_id"], {"type": "chat_message", "message": saved})
        elif channel_type == "guild":
            guild = self.db.get_guild_for_character(session.char_id)
            if not guild:
                await self._send_safe(
                    session.websocket,
                    {"type": "error", "error_code": "ERR_NOT_IN_GUILD", "message_fa": "برای چت انجمن باید عضو یک انجمن باشید."},
                )
                return
            saved = self.db.save_chat_message("guild", guild["guild_id"], session.char_id, session.name, body)
            session.chat_timestamps.append(now)
            session.last_chat_body = body
            for m in guild["members"]:
                await self.send_to_char(m["char_id"], {"type": "chat_message", "message": saved})
        elif channel_type == "private":
            recipient_id = str(msg.get("recipient_char_id", "")).strip()
            if not recipient_id or recipient_id == session.char_id or not self.db.get_character(recipient_id):
                await self._send_safe(
                    session.websocket,
                    {"type": "error", "error_code": "ERR_RECIPIENT_NOT_FOUND", "message_fa": "گیرنده پیام خصوصی یافت نشد."},
                )
                return
            pm_key = canonical_pm_key(session.char_id, recipient_id)
            saved = self.db.save_chat_message(
                "private", pm_key, session.char_id, session.name, body, recipient_char_id=recipient_id
            )
            session.chat_timestamps.append(now)
            session.last_chat_body = body
            # Strictly deliver ONLY to sender and authorized recipient
            await self.send_to_char(session.char_id, {"type": "chat_message", "message": saved})
            await self.send_to_char(recipient_id, {"type": "chat_message", "message": saved})
        else:
            await self._send_safe(
                session.websocket,
                {"type": "error", "error_code": "ERR_INVALID_CHANNEL", "message_fa": "کانال گفتگو معتبر نیست."},
            )

    # ---------- Controlled PvP ----------

    async def _handle_pvp_opt_in(self, session: PlayerSession, msg: Dict[str, Any]) -> None:
        opted = bool(msg.get("opted_in", False))
        self.db.set_pvp_opt_in(session.char_id, opted)
        session.pvp_opted_in = opted
        await self.broadcast_zone(
            session.zone_id,
            {
                "type": "pvp_status_updated",
                "char_id": session.char_id,
                "name": session.name,
                "pvp_opted_in": opted,
                "zone_pvp_mode": BOOK1_ZONES[session.zone_id]["pvp_mode"],
            },
        )

    async def _handle_pvp_attack(self, session: PlayerSession, msg: Dict[str, Any]) -> None:
        z_cfg = BOOK1_ZONES[session.zone_id]
        if z_cfg["pvp_mode"] == "safe":
            await self._send_safe(
                session.websocket,
                {
                    "type": "error",
                    "error_code": "ERR_PVP_SAFE_ZONE",
                    "message_fa": "در مناطق امن (پارس، راه شاهی، دربار) نبرد بازیکن با بازیکن ممنوع است.",
                    "message_en": "Hostile PvP actions are prohibited in safe zones.",
                },
            )
            return

        now = time.time()
        if now - session.last_pvp_attack_ts < CONFIG.pvp_attack_cooldown_s:
            await self._send_safe(
                session.websocket,
                {"type": "error", "error_code": "ERR_PVP_COOLDOWN", "message_fa": "حمله PvP هنوز آماده نیست."},
            )
            return

        target_id = str(msg.get("target_char_id", "")).strip()
        target = self.sessions.get(target_id)
        if not target or target.char_id == session.char_id or target.zone_id != session.zone_id:
            await self._send_safe(
                session.websocket,
                {"type": "error", "error_code": "ERR_PVP_TARGET_UNAVAILABLE", "message_fa": "حریف در این منطقه حضور ندارد."},
            )
            return

        if not session.pvp_opted_in or not target.pvp_opted_in:
            await self._send_safe(
                session.websocket,
                {
                    "type": "error",
                    "error_code": "ERR_PVP_CONSENT_REQUIRED",
                    "message_fa": "هر دو بازیکن باید وضعیت PvP را در منطقه مرزی فعال کرده باشند.",
                    "message_en": "Both players must opt in to PvP.",
                },
            )
            return

        dist = math.hypot(target.x - session.x, target.y - session.y)
        if dist > CONFIG.pvp_attack_range_px:
            await self._send_safe(
                session.websocket,
                {"type": "error", "error_code": "ERR_OUT_OF_RANGE", "message_fa": "فاصله برای حمله PvP زیاد است."},
            )
            return

        session.last_pvp_attack_ts = now
        attacker_char = self.db.get_character(session.char_id)
        if not attacker_char:
            return
        strength = int(attacker_char["attributes"].get("strength", 5))
        damage = 22 + (strength * 2) + (int(attacker_char["level"]) * 3)
        target.hp = max(0, target.hp - damage)
        defeated = target.hp == 0

        reward_info: Dict[str, Any] = {}
        if defeated:
            # Respawn defeated player at zone spawn with full HP (non-destructive)
            sx, sy = z_cfg["spawn"]
            target.hp = target.max_hp
            target.x = sx
            target.y = sy
            self.db.set_character_hp(target.char_id, target.hp)
            self.db.update_character_position(target.char_id, target.zone_id, sx, sy)
            _, reward_info = self.db.record_pvp_victory(
                zone_id=session.zone_id,
                winner_char_id=session.char_id,
                loser_char_id=target.char_id,
                xp_gain=30,
                siglos_gain=12,
            )
        else:
            self.db.set_character_hp(target.char_id, target.hp)

        await self.broadcast_zone(
            session.zone_id,
            {
                "type": "pvp_combat_result",
                "attacker_char_id": session.char_id,
                "target_char_id": target.char_id,
                "damage": damage,
                "target_hp": target.hp,
                "target_max_hp": target.max_hp,
                "defeated": defeated,
                "reward": reward_info,
            },
        )

    # ---------- Atomic P2P Trading ----------

    async def _notify_trade_pair(self, trade: Dict[str, Any]) -> None:
        await self.send_to_char(trade["initiator_char_id"], {"type": "trade_update", "trade": trade})
        await self.send_to_char(trade["target_char_id"], {"type": "trade_update", "trade": trade})

    async def _handle_trade_invite(self, session: PlayerSession, msg: Dict[str, Any]) -> None:
        target_id = str(msg.get("target_char_id", "")).strip()
        target = self.sessions.get(target_id)
        if not target or target.zone_id != session.zone_id:
            await self._send_safe(
                session.websocket,
                {"type": "error", "error_code": "ERR_TRADE_PEER_OFFLINE", "message_fa": "بازیکن مقابل برای تجارت در این منطقه حضور ندارد."},
            )
            return
        ok, code, trade = self.db.create_trade(session.char_id, target_id)
        if not ok:
            await self._send_safe(
                session.websocket,
                {"type": "error", "error_code": code, "message_fa": "امکان شروع تجارت هم‌زمان وجود ندارد."},
            )
            return
        await self._notify_trade_pair(trade)

    async def _handle_trade_accept(self, session: PlayerSession, msg: Dict[str, Any]) -> None:
        ok, code, trade = self.db.accept_trade_invite(str(msg.get("trade_id", "")), session.char_id)
        if not ok:
            await self._send_safe(
                session.websocket,
                {"type": "error", "error_code": code, "message_fa": "پذیرش دعوت تجارت نامعتبر است."},
            )
            return
        await self._notify_trade_pair(trade)

    async def _handle_trade_set_offer(self, session: PlayerSession, msg: Dict[str, Any]) -> None:
        trade_id = str(msg.get("trade_id", ""))
        siglos = int(msg.get("siglos", 0))
        items = msg.get("items", {})
        if not isinstance(items, dict):
            items = {}
        ok, code, trade = self.db.update_trade_offer(trade_id, session.char_id, siglos, items)
        if not ok:
            await self._send_safe(
                session.websocket,
                {"type": "error", "error_code": code, "message_fa": "پیشنهاد تجارت نامعتبر یا موجودی ناکافی است."},
            )
            return
        await self._notify_trade_pair(trade)

    async def _handle_trade_confirm(self, session: PlayerSession, msg: Dict[str, Any]) -> None:
        trade_id = str(msg.get("trade_id", ""))
        ver = msg.get("version")
        ok, code, trade = self.db.confirm_trade(trade_id, session.char_id, expected_version=int(ver) if ver is not None else None)
        if not ok:
            await self._send_safe(
                session.websocket,
                {"type": "error", "error_code": code, "message_fa": "تأیید تجارت رد شد (احتمالاً پیشنهاد تغییر کرده یا موجودی کافی نیست)."},
            )
            return
        await self._notify_trade_pair(trade)

    async def _handle_trade_cancel(self, session: PlayerSession, msg: Dict[str, Any]) -> None:
        trade_id = str(msg.get("trade_id", ""))
        ok, code, trade = self.db.cancel_trade(trade_id, char_id=session.char_id)
        if not ok:
            await self._send_safe(
                session.websocket,
                {"type": "error", "error_code": code, "message_fa": "لغو تجارت ممکن نشد."},
            )
            return
        await self._notify_trade_pair(trade)

    # ---------- Shared Regional Events ----------

    async def _handle_event_start(self, session: PlayerSession, msg: Dict[str, Any]) -> None:
        event_id = str(msg.get("event_id", "")).strip()
        cfg = SHARED_WORLD_EVENTS.get(event_id)
        if not cfg or cfg["zone_id"] != session.zone_id:
            await self._send_safe(
                session.websocket,
                {"type": "error", "error_code": "ERR_EVENT_WRONG_ZONE", "message_fa": "این رویداد متعلق به منطقه فعلی شما نیست."},
            )
            return
        ev = self.db.get_or_start_active_event(event_id)
        await self.broadcast_zone(session.zone_id, {"type": "world_event_update", "event": ev})

    async def _handle_event_contribute(self, session: PlayerSession, msg: Dict[str, Any]) -> None:
        inst_id = str(msg.get("instance_id", "")).strip()
        amount = int(msg.get("amount", 25))
        ok, code, res = self.db.contribute_world_event(inst_id, session.char_id, amount)
        if not ok:
            await self._send_safe(
                session.websocket,
                {"type": "error", "error_code": code, "message_fa": "ثبت مشارکت در رویداد ممکن نشد."},
            )
            return
        await self.broadcast_zone(
            session.zone_id,
            {
                "type": "world_event_update",
                "event": res["event"],
                "completed_now": res["completed_now"],
                "region_state": res["region_state"],
            },
        )

    async def _handle_event_claim_reward(self, session: PlayerSession, msg: Dict[str, Any]) -> None:
        inst_id = str(msg.get("instance_id", "")).strip()
        ok, code, res = self.db.claim_world_event_reward(inst_id, session.char_id)
        if not ok:
            await self._send_safe(
                session.websocket,
                {"type": "error", "error_code": code, "message_fa": "پاداش این رویداد قبلاً دریافت شده یا واجد شرایط نیستید."},
            )
            return
        await self._send_safe(session.websocket, {"type": "world_event_reward", **res})

    def get_world_status(self) -> Dict[str, Any]:
        counts: Dict[str, int] = {z: 0 for z in BOOK1_ZONES}
        for s in self.sessions.values():
            if s.zone_id in counts:
                counts[s.zone_id] += 1
        region_states = {r["zone_id"]: r for r in self.db.list_region_states()}
        return {
            "online_players": len(self.sessions),
            "zones": [
                {
                    "zone_id": z_id,
                    "name_fa": cfg["name_fa"],
                    "pvp_mode": cfg["pvp_mode"],
                    "world_event": cfg["world_event"],
                    "price_mod": cfg["price_mod"],
                    "players": counts[z_id],
                    "region_state": region_states.get(z_id, {}),
                }
                for z_id, cfg in BOOK1_ZONES.items()
            ],
            "active_events": self.db.list_active_events(),
        }
