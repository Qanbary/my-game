"""
Seven Seals Online MMORPG Server — Persistence Layer (M8: SQLite WAL + Migrations, PostgreSQL-ready)
Handles:
- Schema migrations (v1 M7 -> v2 M8) with zero destructive resets
- Accounts, Sessions, Characters (with pvp_opted_in & offline_import_hash)
- Persistent Region States (security, faction influence, event outcomes)
- Full Guild System (invites, roles, leadership transfer, dissolution, history)
- Persistent Chat History (region, party, guild, private)
- Atomic Player-to-Player Trading with Transaction Ledger & anti-duplication
- Controlled PvP Match Records (anti-duplicate reward protection)
- Shared Regional World Events (contributions, one-time rewards, persistent consequences)
- WAL checkpointing, integrity verification, online backup & verified restore
"""
from __future__ import annotations

import hashlib
import hmac
import json
import os
import secrets
import sqlite3
import threading
import time
import uuid
from typing import Any, Dict, List, Optional, Tuple

from config import BOOK1_ZONES, CONFIG, SHARED_WORLD_EVENTS


def _now() -> float:
    return time.time()


def hash_password(password: str, salt_hex: Optional[str] = None) -> Tuple[str, str]:
    salt = bytes.fromhex(salt_hex) if salt_hex else secrets.token_bytes(16)
    dk = hashlib.scrypt(password.encode("utf-8"), salt=salt, n=2**14, r=8, p=1, dklen=32)
    return dk.hex(), salt.hex()


def verify_password(password: str, expected_hash_hex: str, salt_hex: str) -> bool:
    actual_hash, _ = hash_password(password, salt_hex)
    return hmac.compare_digest(actual_hash, expected_hash_hex)


def hash_token(raw_token: str) -> str:
    return hmac.new(
        CONFIG.secret_key.encode("utf-8"),
        raw_token.encode("utf-8"),
        hashlib.sha256,
    ).hexdigest()


def canonical_pm_key(char_a: str, char_b: str) -> str:
    pair = sorted([char_a, char_b])
    return f"pm:{pair[0]}:{pair[1]}"


class Database:
    SCHEMA_VERSION = 2

    def __init__(self, db_path: str) -> None:
        self.db_path = db_path
        parent = os.path.dirname(os.path.abspath(db_path))
        if parent:
            os.makedirs(parent, exist_ok=True)
        self._lock = threading.RLock()
        self._conn = sqlite3.connect(db_path, check_same_thread=False, timeout=15.0)
        self._conn.row_factory = sqlite3.Row
        self._init_schema_and_migrate()
        self._init_m13_schema()
        self._init_m14_schema()
        self._init_m15_schema()

    def _init_schema_and_migrate(self) -> None:
        with self._lock:
            cur = self._conn.cursor()
            cur.execute("PRAGMA journal_mode=WAL;")
            cur.execute("PRAGMA synchronous=NORMAL;")
            cur.execute("PRAGMA busy_timeout=10000;")
            cur.execute("PRAGMA foreign_keys=ON;")
            cur.executescript(
                """
                CREATE TABLE IF NOT EXISTS schema_migrations (
                    version INTEGER PRIMARY KEY,
                    applied_at REAL NOT NULL,
                    description TEXT NOT NULL
                );

                CREATE TABLE IF NOT EXISTS accounts (
                    account_id TEXT PRIMARY KEY,
                    username TEXT NOT NULL UNIQUE COLLATE NOCASE,
                    password_hash TEXT NOT NULL,
                    password_salt TEXT NOT NULL,
                    created_at REAL NOT NULL,
                    last_login_at REAL,
                    is_banned INTEGER NOT NULL DEFAULT 0
                );

                CREATE TABLE IF NOT EXISTS sessions (
                    token_hash TEXT PRIMARY KEY,
                    account_id TEXT NOT NULL,
                    created_at REAL NOT NULL,
                    expires_at REAL NOT NULL,
                    revoked INTEGER NOT NULL DEFAULT 0,
                    FOREIGN KEY (account_id) REFERENCES accounts(account_id) ON DELETE CASCADE
                );

                CREATE TABLE IF NOT EXISTS characters (
                    char_id TEXT PRIMARY KEY,
                    account_id TEXT NOT NULL,
                    name TEXT NOT NULL,
                    level INTEGER NOT NULL DEFAULT 1,
                    xp INTEGER NOT NULL DEFAULT 0,
                    hp INTEGER NOT NULL DEFAULT 100,
                    max_hp INTEGER NOT NULL DEFAULT 100,
                    siglos INTEGER NOT NULL DEFAULT 25,
                    attribute_points INTEGER NOT NULL DEFAULT 2,
                    skill_points INTEGER NOT NULL DEFAULT 1,
                    attributes_json TEXT NOT NULL,
                    specialization TEXT NOT NULL DEFAULT '',
                    inventory_json TEXT NOT NULL,
                    equipped_json TEXT NOT NULL,
                    faction_rep_json TEXT NOT NULL,
                    quests_json TEXT NOT NULL,
                    world_state_json TEXT NOT NULL,
                    zone_id TEXT NOT NULL DEFAULT 'persis',
                    pos_x REAL NOT NULL DEFAULT 960.0,
                    pos_y REAL NOT NULL DEFAULT 860.0,
                    pvp_opted_in INTEGER NOT NULL DEFAULT 0,
                    offline_import_hash TEXT UNIQUE,
                    created_at REAL NOT NULL,
                    updated_at REAL NOT NULL,
                    FOREIGN KEY (account_id) REFERENCES accounts(account_id) ON DELETE CASCADE
                );

                CREATE TABLE IF NOT EXISTS transaction_ledger (
                    tx_id TEXT PRIMARY KEY,
                    idempotency_key TEXT NOT NULL UNIQUE,
                    char_id TEXT NOT NULL,
                    tx_type TEXT NOT NULL,
                    delta_siglos INTEGER NOT NULL DEFAULT 0,
                    item_id TEXT,
                    qty INTEGER NOT NULL DEFAULT 0,
                    balance_after INTEGER NOT NULL,
                    details_json TEXT NOT NULL,
                    created_at REAL NOT NULL,
                    FOREIGN KEY (char_id) REFERENCES characters(char_id) ON DELETE CASCADE
                );

                CREATE TABLE IF NOT EXISTS parties (
                    party_id TEXT PRIMARY KEY,
                    leader_char_id TEXT NOT NULL,
                    zone_id TEXT NOT NULL,
                    created_at REAL NOT NULL
                );

                CREATE TABLE IF NOT EXISTS party_members (
                    party_id TEXT NOT NULL,
                    char_id TEXT NOT NULL UNIQUE,
                    joined_at REAL NOT NULL,
                    PRIMARY KEY (party_id, char_id),
                    FOREIGN KEY (party_id) REFERENCES parties(party_id) ON DELETE CASCADE,
                    FOREIGN KEY (char_id) REFERENCES characters(char_id) ON DELETE CASCADE
                );

                CREATE TABLE IF NOT EXISTS guilds (
                    guild_id TEXT PRIMARY KEY,
                    name TEXT NOT NULL UNIQUE COLLATE NOCASE,
                    tag TEXT NOT NULL UNIQUE COLLATE NOCASE,
                    leader_char_id TEXT NOT NULL,
                    created_at REAL NOT NULL
                );

                CREATE TABLE IF NOT EXISTS guild_members (
                    guild_id TEXT NOT NULL,
                    char_id TEXT NOT NULL UNIQUE,
                    role TEXT NOT NULL DEFAULT 'member',
                    joined_at REAL NOT NULL,
                    PRIMARY KEY (guild_id, char_id),
                    FOREIGN KEY (guild_id) REFERENCES guilds(guild_id) ON DELETE CASCADE,
                    FOREIGN KEY (char_id) REFERENCES characters(char_id) ON DELETE CASCADE
                );

                CREATE TABLE IF NOT EXISTS guild_invites (
                    invite_id TEXT PRIMARY KEY,
                    guild_id TEXT NOT NULL,
                    target_char_id TEXT NOT NULL,
                    inviter_char_id TEXT NOT NULL,
                    status TEXT NOT NULL DEFAULT 'pending',
                    created_at REAL NOT NULL,
                    FOREIGN KEY (guild_id) REFERENCES guilds(guild_id) ON DELETE CASCADE,
                    FOREIGN KEY (target_char_id) REFERENCES characters(char_id) ON DELETE CASCADE
                );

                CREATE TABLE IF NOT EXISTS guild_history (
                    entry_id TEXT PRIMARY KEY,
                    guild_id TEXT NOT NULL,
                    actor_char_id TEXT,
                    action TEXT NOT NULL,
                    details_json TEXT NOT NULL,
                    created_at REAL NOT NULL,
                    FOREIGN KEY (guild_id) REFERENCES guilds(guild_id) ON DELETE CASCADE
                );

                CREATE TABLE IF NOT EXISTS region_states (
                    zone_id TEXT PRIMARY KEY,
                    security_level INTEGER NOT NULL DEFAULT 50,
                    faction_influence_json TEXT NOT NULL,
                    last_event_outcome TEXT NOT NULL DEFAULT '',
                    updated_at REAL NOT NULL
                );

                CREATE TABLE IF NOT EXISTS chat_messages (
                    msg_id TEXT PRIMARY KEY,
                    channel_type TEXT NOT NULL,
                    channel_key TEXT NOT NULL,
                    sender_char_id TEXT NOT NULL,
                    sender_name TEXT NOT NULL,
                    recipient_char_id TEXT,
                    body TEXT NOT NULL,
                    created_at REAL NOT NULL
                );

                CREATE TABLE IF NOT EXISTS trades (
                    trade_id TEXT PRIMARY KEY,
                    initiator_char_id TEXT NOT NULL,
                    target_char_id TEXT NOT NULL,
                    status TEXT NOT NULL DEFAULT 'pending',
                    initiator_offer_json TEXT NOT NULL,
                    target_offer_json TEXT NOT NULL,
                    initiator_confirmed INTEGER NOT NULL DEFAULT 0,
                    target_confirmed INTEGER NOT NULL DEFAULT 0,
                    version INTEGER NOT NULL DEFAULT 1,
                    created_at REAL NOT NULL,
                    updated_at REAL NOT NULL
                );

                CREATE TABLE IF NOT EXISTS pvp_matches (
                    match_id TEXT PRIMARY KEY,
                    zone_id TEXT NOT NULL,
                    winner_char_id TEXT NOT NULL,
                    loser_char_id TEXT NOT NULL,
                    reward_key TEXT NOT NULL UNIQUE,
                    xp_awarded INTEGER NOT NULL DEFAULT 0,
                    siglos_awarded INTEGER NOT NULL DEFAULT 0,
                    created_at REAL NOT NULL
                );

                CREATE TABLE IF NOT EXISTS world_events (
                    instance_id TEXT PRIMARY KEY,
                    event_id TEXT NOT NULL,
                    zone_id TEXT NOT NULL,
                    status TEXT NOT NULL DEFAULT 'active',
                    progress INTEGER NOT NULL DEFAULT 0,
                    target_progress INTEGER NOT NULL,
                    started_at REAL NOT NULL,
                    completed_at REAL
                );

                CREATE TABLE IF NOT EXISTS world_event_contributions (
                    instance_id TEXT NOT NULL,
                    char_id TEXT NOT NULL,
                    contribution INTEGER NOT NULL DEFAULT 0,
                    updated_at REAL NOT NULL,
                    PRIMARY KEY (instance_id, char_id),
                    FOREIGN KEY (instance_id) REFERENCES world_events(instance_id) ON DELETE CASCADE,
                    FOREIGN KEY (char_id) REFERENCES characters(char_id) ON DELETE CASCADE
                );

                CREATE TABLE IF NOT EXISTS world_event_rewards (
                    instance_id TEXT NOT NULL,
                    char_id TEXT NOT NULL,
                    xp_awarded INTEGER NOT NULL,
                    siglos_awarded INTEGER NOT NULL,
                    item_id TEXT,
                    qty INTEGER NOT NULL DEFAULT 0,
                    claimed_at REAL NOT NULL,
                    PRIMARY KEY (instance_id, char_id),
                    FOREIGN KEY (instance_id) REFERENCES world_events(instance_id) ON DELETE CASCADE,
                    FOREIGN KEY (char_id) REFERENCES characters(char_id) ON DELETE CASCADE
                );

                CREATE TABLE IF NOT EXISTS audit_logs (
                    log_id TEXT PRIMARY KEY,
                    event_type TEXT NOT NULL,
                    account_id TEXT,
                    char_id TEXT,
                    ip_addr TEXT,
                    severity TEXT NOT NULL DEFAULT 'INFO',
                    payload_json TEXT NOT NULL,
                    created_at REAL NOT NULL
                );

                CREATE INDEX IF NOT EXISTS idx_chars_account ON characters(account_id);
                CREATE INDEX IF NOT EXISTS idx_ledger_char ON transaction_ledger(char_id, created_at);
                CREATE INDEX IF NOT EXISTS idx_chat_channel ON chat_messages(channel_type, channel_key, created_at);
                CREATE INDEX IF NOT EXISTS idx_trades_status ON trades(status, initiator_char_id, target_char_id);
                CREATE INDEX IF NOT EXISTS idx_audit_time ON audit_logs(created_at);
                """
            )

            # Safe non-destructive migration for existing M7 DBs lacking pvp_opted_in
            cols = {r["name"] for r in cur.execute("PRAGMA table_info(characters)").fetchall()}
            if "pvp_opted_in" not in cols:
                cur.execute("ALTER TABLE characters ADD COLUMN pvp_opted_in INTEGER NOT NULL DEFAULT 0")

            # Record migration v2 (M8)
            cur.execute(
                "INSERT OR IGNORE INTO schema_migrations (version, applied_at, description) VALUES (1, ?, 'M7 Online Foundation')",
                (_now(),),
            )
            cur.execute(
                "INSERT OR IGNORE INTO schema_migrations (version, applied_at, description) VALUES (2, ?, 'M8 Persistent World, Guilds, Chat, Atomic Trade, PvP & Shared Events')",
                (_now(),),
            )

            # Seed persistent region_states for all 7 Book I zones if missing
            now = _now()
            for z_id, z_cfg in BOOK1_ZONES.items():
                inf = {z_cfg["primary_faction"]: 50}
                cur.execute(
                    """
                    INSERT OR IGNORE INTO region_states (zone_id, security_level, faction_influence_json, last_event_outcome, updated_at)
                    VALUES (?, ?, ?, ?, ?)
                    """,
                    (z_id, int(z_cfg["base_security"]), json.dumps(inf), z_cfg["world_event"], now),
                )

            self._conn.commit()

    def close(self) -> None:
        with self._lock:
            self._conn.close()

    def checkpoint_wal(self) -> Dict[str, Any]:
        with self._lock:
            row = self._conn.execute("PRAGMA wal_checkpoint(TRUNCATE)").fetchone()
            return {"busy": row[0], "log_pages": row[1], "checkpointed_pages": row[2]} if row else {}

    def verify_integrity(self) -> bool:
        with self._lock:
            row = self._conn.execute("PRAGMA integrity_check").fetchone()
            return bool(row and str(row[0]).lower() == "ok")

    def backup_to(self, dest_path: str) -> str:
        os.makedirs(os.path.dirname(os.path.abspath(dest_path)), exist_ok=True)
        with self._lock:
            self.checkpoint_wal()
            dst = sqlite3.connect(dest_path)
            try:
                self._conn.backup(dst)
            finally:
                dst.close()
        return dest_path

    def log_audit(
        self,
        event_type: str,
        payload: Dict[str, Any],
        account_id: Optional[str] = None,
        char_id: Optional[str] = None,
        ip_addr: Optional[str] = None,
        severity: str = "INFO",
    ) -> None:
        with self._lock:
            self._conn.execute(
                """
                INSERT INTO audit_logs (log_id, event_type, account_id, char_id, ip_addr, severity, payload_json, created_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    f"AUD-{uuid.uuid4().hex[:12].upper()}",
                    event_type,
                    account_id,
                    char_id,
                    ip_addr,
                    severity,
                    json.dumps(payload, ensure_ascii=False),
                    _now(),
                ),
            )
            self._conn.commit()

    # ---------- Accounts & Sessions ----------

    def create_account(self, username: str, password: str) -> Dict[str, Any]:
        pw_hash, pw_salt = hash_password(password)
        account_id = f"ACC-{uuid.uuid4().hex[:12].upper()}"
        now = _now()
        with self._lock:
            self._conn.execute(
                """
                INSERT INTO accounts (account_id, username, password_hash, password_salt, created_at, last_login_at)
                VALUES (?, ?, ?, ?, ?, ?)
                """,
                (account_id, username, pw_hash, pw_salt, now, now),
            )
            self._conn.commit()
        return {"account_id": account_id, "username": username, "created_at": now}

    def get_account_by_username(self, username: str) -> Optional[Dict[str, Any]]:
        with self._lock:
            row = self._conn.execute(
                "SELECT * FROM accounts WHERE username = ?", (username,)
            ).fetchone()
            return dict(row) if row else None

    def create_session(self, account_id: str) -> Tuple[str, float]:
        raw_token = f"ssne_{secrets.token_urlsafe(32)}"
        t_hash = hash_token(raw_token)
        now = _now()
        exp = now + CONFIG.token_ttl_seconds
        with self._lock:
            self._conn.execute("UPDATE accounts SET last_login_at = ? WHERE account_id = ?", (now, account_id))
            self._conn.execute(
                "INSERT INTO sessions (token_hash, account_id, created_at, expires_at, revoked) VALUES (?, ?, ?, ?, 0)",
                (t_hash, account_id, now, exp),
            )
            self._conn.commit()
        return raw_token, exp

    def verify_session(self, raw_token: str) -> Optional[Dict[str, Any]]:
        if not raw_token:
            return None
        t_hash = hash_token(raw_token)
        now = _now()
        with self._lock:
            row = self._conn.execute(
                """
                SELECT s.account_id, s.expires_at, a.username, a.is_banned
                FROM sessions s
                JOIN accounts a ON a.account_id = s.account_id
                WHERE s.token_hash = ? AND s.revoked = 0 AND s.expires_at > ?
                """,
                (t_hash, now),
            ).fetchone()
            if not row or row["is_banned"]:
                return None
            return dict(row)

    def revoke_session(self, raw_token: str) -> None:
        t_hash = hash_token(raw_token)
        with self._lock:
            self._conn.execute("UPDATE sessions SET revoked = 1 WHERE token_hash = ?", (t_hash,))
            self._conn.commit()

    # ---------- Characters ----------

    def _row_to_character(self, row: sqlite3.Row) -> Dict[str, Any]:
        return {
            "char_id": row["char_id"],
            "account_id": row["account_id"],
            "name": row["name"],
            "level": row["level"],
            "xp": row["xp"],
            "hp": row["hp"],
            "max_hp": row["max_hp"],
            "siglos": row["siglos"],
            "attribute_points": row["attribute_points"],
            "skill_points": row["skill_points"],
            "attributes": json.loads(row["attributes_json"]),
            "specialization": row["specialization"],
            "inventory": json.loads(row["inventory_json"]),
            "equipped": json.loads(row["equipped_json"]),
            "faction_rep": json.loads(row["faction_rep_json"]),
            "quests": json.loads(row["quests_json"]),
            "world_state": json.loads(row["world_state_json"]),
            "zone_id": row["zone_id"],
            "pos_x": row["pos_x"],
            "pos_y": row["pos_y"],
            "pvp_opted_in": bool(row["pvp_opted_in"]),
            "imported_from_offline": bool(row["offline_import_hash"]),
            "created_at": row["created_at"],
            "updated_at": row["updated_at"],
        }

    def list_characters(self, account_id: str) -> List[Dict[str, Any]]:
        with self._lock:
            rows = self._conn.execute(
                "SELECT * FROM characters WHERE account_id = ? ORDER BY created_at ASC",
                (account_id,),
            ).fetchall()
            return [self._row_to_character(r) for r in rows]

    def get_character(self, char_id: str) -> Optional[Dict[str, Any]]:
        with self._lock:
            row = self._conn.execute("SELECT * FROM characters WHERE char_id = ?", (char_id,)).fetchone()
            return self._row_to_character(row) if row else None

    def create_character(
        self,
        account_id: str,
        name: str,
        zone_id: str = "persis",
        initial_data: Optional[Dict[str, Any]] = None,
        offline_import_hash: Optional[str] = None,
    ) -> Dict[str, Any]:
        if zone_id not in BOOK1_ZONES:
            zone_id = "persis"
        spawn_x, spawn_y = BOOK1_ZONES[zone_id]["spawn"]
        data = initial_data or {}
        char_id = f"CHR-{uuid.uuid4().hex[:12].upper()}"
        now = _now()

        level = max(1, min(20, int(data.get("level", 1))))
        xp = max(0, min(50000, int(data.get("xp", 0))))
        max_hp = max(80, min(500, int(data.get("max_hp", 100 + (level - 1) * 15))))
        hp = max(1, min(max_hp, int(data.get("hp", max_hp))))
        siglos = max(0, min(2500, int(data.get("siglos", 25))))
        attr_pts = max(0, min(40, int(data.get("attribute_points", 2))))
        skill_pts = max(0, min(20, int(data.get("skill_points", 1))))
        attributes = data.get("attributes") or {"strength": 5, "agility": 5, "endurance": 5, "insight": 5}
        specialization = str(data.get("specialization", ""))[:40]
        inventory = data.get("inventory") if isinstance(data.get("inventory"), dict) else {"ITM-B1-HERB-SALVE": 2}
        equipped = data.get("equipped") if isinstance(data.get("equipped"), dict) else {}
        faction_rep = data.get("faction_rep") if isinstance(data.get("faction_rep"), dict) else {}
        quests = data.get("quests") if isinstance(data.get("quests"), dict) else {"active": ["QST-B1-001"], "completed": []}
        world_state = data.get("world_state") if isinstance(data.get("world_state"), dict) else {}
        pos_x = float(data.get("pos_x", spawn_x))
        pos_y = float(data.get("pos_y", spawn_y))

        with self._lock:
            self._conn.execute(
                """
                INSERT INTO characters (
                    char_id, account_id, name, level, xp, hp, max_hp, siglos,
                    attribute_points, skill_points, attributes_json, specialization,
                    inventory_json, equipped_json, faction_rep_json, quests_json,
                    world_state_json, zone_id, pos_x, pos_y, pvp_opted_in, offline_import_hash,
                    created_at, updated_at
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0, ?, ?, ?)
                """,
                (
                    char_id, account_id, name.strip(), level, xp, hp, max_hp, siglos,
                    attr_pts, skill_pts, json.dumps(attributes, ensure_ascii=False), specialization,
                    json.dumps(inventory, ensure_ascii=False), json.dumps(equipped, ensure_ascii=False),
                    json.dumps(faction_rep, ensure_ascii=False), json.dumps(quests, ensure_ascii=False),
                    json.dumps(world_state, ensure_ascii=False), zone_id, pos_x, pos_y,
                    offline_import_hash, now, now,
                ),
            )
            self._conn.commit()
        return self.get_character(char_id)  # type: ignore[return-value]

    def update_character_position(self, char_id: str, zone_id: str, x: float, y: float) -> None:
        with self._lock:
            self._conn.execute(
                "UPDATE characters SET zone_id = ?, pos_x = ?, pos_y = ?, updated_at = ? WHERE char_id = ?",
                (zone_id, x, y, _now(), char_id),
            )
            self._conn.commit()

    def set_character_hp(self, char_id: str, hp: int) -> None:
        with self._lock:
            self._conn.execute(
                "UPDATE characters SET hp = ?, updated_at = ? WHERE char_id = ?",
                (max(0, hp), _now(), char_id),
            )
            self._conn.commit()

    def set_pvp_opt_in(self, char_id: str, opted_in: bool) -> Optional[Dict[str, Any]]:
        with self._lock:
            self._conn.execute(
                "UPDATE characters SET pvp_opted_in = ?, updated_at = ? WHERE char_id = ?",
                (1 if opted_in else 0, _now(), char_id),
            )
            self._conn.commit()
            return self.get_character(char_id)

    def award_combat_reward(
        self,
        char_id: str,
        xp_gain: int,
        siglos_gain: int,
        source_id: str,
        idempotency_key: str,
        tx_type: str = "COMBAT_REWARD",
        item_id: Optional[str] = None,
        item_qty: int = 0,
    ) -> Optional[Dict[str, Any]]:
        with self._lock:
            existing = self._conn.execute(
                "SELECT tx_id FROM transaction_ledger WHERE idempotency_key = ?",
                (idempotency_key,),
            ).fetchone()
            if existing:
                return self.get_character(char_id)

            row = self._conn.execute(
                "SELECT level, xp, max_hp, hp, siglos, attribute_points, skill_points, inventory_json FROM characters WHERE char_id = ?",
                (char_id,),
            ).fetchone()
            if not row:
                return None

            level = int(row["level"])
            xp = int(row["xp"]) + max(0, xp_gain)
            max_hp = int(row["max_hp"])
            hp = int(row["hp"])
            siglos = int(row["siglos"]) + max(0, siglos_gain)
            attr_pts = int(row["attribute_points"])
            skill_pts = int(row["skill_points"])
            inv = json.loads(row["inventory_json"])
            if item_id and item_qty > 0:
                inv[item_id] = int(inv.get(item_id, 0)) + item_qty

            xp_needed = 100 * level
            leveled_up = False
            while xp >= xp_needed and level < 20:
                xp -= xp_needed
                level += 1
                max_hp += 15
                hp = max_hp
                attr_pts += 2
                skill_pts += 1
                xp_needed = 100 * level
                leveled_up = True

            now = _now()
            self._conn.execute(
                """
                UPDATE characters
                SET level = ?, xp = ?, max_hp = ?, hp = ?, siglos = ?,
                    attribute_points = ?, skill_points = ?, inventory_json = ?, updated_at = ?
                WHERE char_id = ?
                """,
                (level, xp, max_hp, hp, siglos, attr_pts, skill_pts, json.dumps(inv, ensure_ascii=False), now, char_id),
            )
            self._conn.execute(
                """
                INSERT INTO transaction_ledger (
                    tx_id, idempotency_key, char_id, tx_type, delta_siglos,
                    item_id, qty, balance_after, details_json, created_at
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    f"TX-{uuid.uuid4().hex[:12].upper()}",
                    idempotency_key,
                    char_id,
                    tx_type,
                    siglos_gain,
                    item_id,
                    item_qty,
                    siglos,
                    json.dumps({"source_id": source_id, "xp_gain": xp_gain, "leveled_up": leveled_up}, ensure_ascii=False),
                    now,
                ),
            )
            self._conn.commit()
            return self.get_character(char_id)

    # ---------- Persistent Region States ----------

    def get_region_state(self, zone_id: str) -> Dict[str, Any]:
        with self._lock:
            row = self._conn.execute("SELECT * FROM region_states WHERE zone_id = ?", (zone_id,)).fetchone()
            if not row:
                return {"zone_id": zone_id, "security_level": 50, "faction_influence": {}, "last_event_outcome": ""}
            return {
                "zone_id": row["zone_id"],
                "security_level": row["security_level"],
                "faction_influence": json.loads(row["faction_influence_json"]),
                "last_event_outcome": row["last_event_outcome"],
                "updated_at": row["updated_at"],
            }

    def list_region_states(self) -> List[Dict[str, Any]]:
        with self._lock:
            rows = self._conn.execute("SELECT * FROM region_states ORDER BY zone_id ASC").fetchall()
            return [
                {
                    "zone_id": r["zone_id"],
                    "security_level": r["security_level"],
                    "faction_influence": json.loads(r["faction_influence_json"]),
                    "last_event_outcome": r["last_event_outcome"],
                    "updated_at": r["updated_at"],
                }
                for r in rows
            ]

    def apply_region_consequence(
        self, zone_id: str, security_delta: int, faction_id: str, influence_delta: int, outcome_fa: str
    ) -> Dict[str, Any]:
        with self._lock:
            st = self.get_region_state(zone_id)
            new_sec = max(0, min(100, int(st["security_level"]) + security_delta))
            inf = dict(st["faction_influence"])
            inf[faction_id] = max(0, min(100, int(inf.get(faction_id, 50)) + influence_delta))
            now = _now()
            self._conn.execute(
                """
                UPDATE region_states
                SET security_level = ?, faction_influence_json = ?, last_event_outcome = ?, updated_at = ?
                WHERE zone_id = ?
                """,
                (new_sec, json.dumps(inf, ensure_ascii=False), outcome_fa, now, zone_id),
            )
            self._conn.commit()
            return self.get_region_state(zone_id)

    # ---------- Authoritative Economy Ledger ----------

    def apply_economy_transaction(
        self,
        char_id: str,
        idempotency_key: str,
        tx_type: str,
        delta_siglos: int,
        item_id: Optional[str],
        qty_delta: int,
        details: Dict[str, Any],
    ) -> Tuple[bool, str, Dict[str, Any]]:
        with self._lock:
            dup = self._conn.execute(
                "SELECT * FROM transaction_ledger WHERE idempotency_key = ?",
                (idempotency_key,),
            ).fetchone()
            if dup:
                return True, "IDEMPOTENT_REPLAY", {
                    "tx_id": dup["tx_id"],
                    "idempotent_replay": True,
                    "balance_after": dup["balance_after"],
                    "tx_type": dup["tx_type"],
                    "item_id": dup["item_id"],
                    "qty": dup["qty"],
                }

            char = self.get_character(char_id)
            if not char:
                return False, "ERR_CHARACTER_NOT_FOUND", {}

            new_siglos = char["siglos"] + delta_siglos
            if new_siglos < 0:
                return False, "ERR_INSUFFICIENT_SIGLOS", {"current_siglos": char["siglos"]}

            inv = dict(char["inventory"])
            if item_id:
                cur_qty = int(inv.get(item_id, 0))
                new_qty = cur_qty + qty_delta
                if new_qty < 0:
                    return False, "ERR_INSUFFICIENT_ITEM", {"item_id": item_id, "current_qty": cur_qty}
                if new_qty == 0:
                    inv.pop(item_id, None)
                else:
                    if item_id not in inv and len(inv) >= CONFIG.max_inventory_slots:
                        return False, "ERR_INVENTORY_FULL", {}
                    inv[item_id] = new_qty

            tx_id = f"TX-{uuid.uuid4().hex[:12].upper()}"
            now = _now()
            self._conn.execute(
                "UPDATE characters SET siglos = ?, inventory_json = ?, updated_at = ? WHERE char_id = ?",
                (new_siglos, json.dumps(inv, ensure_ascii=False), now, char_id),
            )
            self._conn.execute(
                """
                INSERT INTO transaction_ledger (
                    tx_id, idempotency_key, char_id, tx_type, delta_siglos,
                    item_id, qty, balance_after, details_json, created_at
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    tx_id, idempotency_key, char_id, tx_type, delta_siglos,
                    item_id, qty_delta, new_siglos, json.dumps(details, ensure_ascii=False), now,
                ),
            )
            self._conn.commit()
            return True, "OK", {
                "tx_id": tx_id,
                "idempotent_replay": False,
                "balance_after": new_siglos,
                "inventory": inv,
                "tx_type": tx_type,
                "item_id": item_id,
                "qty": qty_delta,
            }

    def get_ledger(self, char_id: str, limit: int = 30) -> List[Dict[str, Any]]:
        with self._lock:
            rows = self._conn.execute(
                "SELECT * FROM transaction_ledger WHERE char_id = ? ORDER BY created_at DESC LIMIT ?",
                (char_id, limit),
            ).fetchall()
            return [dict(r) for r in rows]

    # ---------- Parties ----------

    def create_party(self, leader_char_id: str, zone_id: str) -> Dict[str, Any]:
        party_id = f"PTY-{uuid.uuid4().hex[:8].upper()}"
        now = _now()
        with self._lock:
            self._conn.execute("DELETE FROM party_members WHERE char_id = ?", (leader_char_id,))
            self._conn.execute(
                "INSERT INTO parties (party_id, leader_char_id, zone_id, created_at) VALUES (?, ?, ?, ?)",
                (party_id, leader_char_id, zone_id, now),
            )
            self._conn.execute(
                "INSERT INTO party_members (party_id, char_id, joined_at) VALUES (?, ?, ?)",
                (party_id, leader_char_id, now),
            )
            self._conn.commit()
        return self.get_party(party_id)  # type: ignore[return-value]

    def join_party(self, party_id: str, char_id: str) -> Optional[Dict[str, Any]]:
        with self._lock:
            party = self._conn.execute("SELECT * FROM parties WHERE party_id = ?", (party_id,)).fetchone()
            if not party:
                return None
            count = self._conn.execute(
                "SELECT COUNT(*) AS c FROM party_members WHERE party_id = ?", (party_id,)
            ).fetchone()["c"]
            if count >= 4:
                return None
            self._conn.execute("DELETE FROM party_members WHERE char_id = ?", (char_id,))
            self._conn.execute(
                "INSERT INTO party_members (party_id, char_id, joined_at) VALUES (?, ?, ?)",
                (party_id, char_id, _now()),
            )
            self._conn.commit()
        return self.get_party(party_id)

    def leave_party(self, char_id: str) -> Optional[str]:
        with self._lock:
            row = self._conn.execute("SELECT party_id FROM party_members WHERE char_id = ?", (char_id,)).fetchone()
            if not row:
                return None
            party_id = row["party_id"]
            self._conn.execute("DELETE FROM party_members WHERE char_id = ?", (char_id,))
            rem = self._conn.execute(
                "SELECT char_id FROM party_members WHERE party_id = ? ORDER BY joined_at ASC",
                (party_id,),
            ).fetchall()
            if not rem:
                self._conn.execute("DELETE FROM parties WHERE party_id = ?", (party_id,))
            else:
                self._conn.execute(
                    "UPDATE parties SET leader_char_id = ? WHERE party_id = ?",
                    (rem[0]["char_id"], party_id),
                )
            self._conn.commit()
            return party_id

    def get_party(self, party_id: str) -> Optional[Dict[str, Any]]:
        with self._lock:
            p = self._conn.execute("SELECT * FROM parties WHERE party_id = ?", (party_id,)).fetchone()
            if not p:
                return None
            members = self._conn.execute(
                """
                SELECT pm.char_id, c.name, c.level, c.zone_id
                FROM party_members pm
                JOIN characters c ON c.char_id = pm.char_id
                WHERE pm.party_id = ?
                """,
                (party_id,),
            ).fetchall()
            return {
                "party_id": p["party_id"],
                "leader_char_id": p["leader_char_id"],
                "zone_id": p["zone_id"],
                "members": [dict(m) for m in members],
            }

    def get_party_for_character(self, char_id: str) -> Optional[Dict[str, Any]]:
        with self._lock:
            row = self._conn.execute("SELECT party_id FROM party_members WHERE char_id = ?", (char_id,)).fetchone()
            if not row:
                return None
            return self.get_party(row["party_id"])

    # ---------- Full M8 Guild System ----------

    def _log_guild_history(self, guild_id: str, actor_char_id: Optional[str], action: str, details: Dict[str, Any]) -> None:
        self._conn.execute(
            """
            INSERT INTO guild_history (entry_id, guild_id, actor_char_id, action, details_json, created_at)
            VALUES (?, ?, ?, ?, ?, ?)
            """,
            (f"GH-{uuid.uuid4().hex[:10].upper()}", guild_id, actor_char_id, action, json.dumps(details, ensure_ascii=False), _now()),
        )

    def create_guild(self, name: str, tag: str, leader_char_id: str) -> Tuple[bool, str, Dict[str, Any]]:
        with self._lock:
            existing = self._conn.execute(
                "SELECT guild_id FROM guild_members WHERE char_id = ?", (leader_char_id,)
            ).fetchone()
            if existing:
                return False, "ERR_ALREADY_IN_GUILD", {}
            guild_id = f"GLD-{uuid.uuid4().hex[:8].upper()}"
            now = _now()
            try:
                self._conn.execute(
                    "INSERT INTO guilds (guild_id, name, tag, leader_char_id, created_at) VALUES (?, ?, ?, ?, ?)",
                    (guild_id, name.strip(), tag.strip().upper(), leader_char_id, now),
                )
            except sqlite3.IntegrityError:
                return False, "ERR_GUILD_EXISTS", {}
            self._conn.execute(
                "INSERT INTO guild_members (guild_id, char_id, role, joined_at) VALUES (?, ?, 'leader', ?)",
                (guild_id, leader_char_id, now),
            )
            self._log_guild_history(guild_id, leader_char_id, "GUILD_CREATED", {"name": name.strip(), "tag": tag.strip().upper()})
            self._conn.commit()
            return True, "OK", self.get_guild(guild_id) or {}

    def get_guild(self, guild_id: str, online_char_ids: Optional[set] = None) -> Optional[Dict[str, Any]]:
        online_set = online_char_ids or set()
        with self._lock:
            g = self._conn.execute("SELECT * FROM guilds WHERE guild_id = ?", (guild_id,)).fetchone()
            if not g:
                return None
            members = self._conn.execute(
                """
                SELECT gm.char_id, gm.role, gm.joined_at, c.name, c.level, c.zone_id
                FROM guild_members gm
                JOIN characters c ON c.char_id = gm.char_id
                WHERE gm.guild_id = ?
                ORDER BY CASE gm.role WHEN 'leader' THEN 0 WHEN 'officer' THEN 1 ELSE 2 END, gm.joined_at ASC
                """,
                (guild_id,),
            ).fetchall()
            history = self._conn.execute(
                "SELECT * FROM guild_history WHERE guild_id = ? ORDER BY created_at DESC LIMIT 20",
                (guild_id,),
            ).fetchall()
            return {
                "guild_id": g["guild_id"],
                "name": g["name"],
                "tag": g["tag"],
                "leader_char_id": g["leader_char_id"],
                "created_at": g["created_at"],
                "members": [{**dict(m), "online": m["char_id"] in online_set} for m in members],
                "history": [
                    {
                        "entry_id": h["entry_id"],
                        "actor_char_id": h["actor_char_id"],
                        "action": h["action"],
                        "details": json.loads(h["details_json"]),
                        "created_at": h["created_at"],
                    }
                    for h in history
                ],
            }

    def get_guild_for_character(self, char_id: str, online_char_ids: Optional[set] = None) -> Optional[Dict[str, Any]]:
        with self._lock:
            row = self._conn.execute("SELECT guild_id FROM guild_members WHERE char_id = ?", (char_id,)).fetchone()
            if not row:
                return None
            return self.get_guild(row["guild_id"], online_char_ids=online_char_ids)

    def _get_guild_member_role(self, guild_id: str, char_id: str) -> Optional[str]:
        row = self._conn.execute(
            "SELECT role FROM guild_members WHERE guild_id = ? AND char_id = ?", (guild_id, char_id)
        ).fetchone()
        return str(row["role"]) if row else None

    def invite_to_guild(self, guild_id: str, inviter_char_id: str, target_char_id: str) -> Tuple[bool, str, Dict[str, Any]]:
        with self._lock:
            role = self._get_guild_member_role(guild_id, inviter_char_id)
            if role not in ("leader", "officer"):
                return False, "ERR_GUILD_PERMISSION_DENIED", {}
            if not self.get_character(target_char_id):
                return False, "ERR_CHARACTER_NOT_FOUND", {}
            already = self._conn.execute("SELECT guild_id FROM guild_members WHERE char_id = ?", (target_char_id,)).fetchone()
            if already:
                return False, "ERR_TARGET_ALREADY_IN_GUILD", {}
            dup = self._conn.execute(
                "SELECT invite_id FROM guild_invites WHERE guild_id = ? AND target_char_id = ? AND status = 'pending'",
                (guild_id, target_char_id),
            ).fetchone()
            if dup:
                return False, "ERR_INVITE_ALREADY_PENDING", {"invite_id": dup["invite_id"]}
            inv_id = f"GINV-{uuid.uuid4().hex[:8].upper()}"
            now = _now()
            self._conn.execute(
                """
                INSERT INTO guild_invites (invite_id, guild_id, target_char_id, inviter_char_id, status, created_at)
                VALUES (?, ?, ?, ?, 'pending', ?)
                """,
                (inv_id, guild_id, target_char_id, inviter_char_id, now),
            )
            self._log_guild_history(guild_id, inviter_char_id, "MEMBER_INVITED", {"target_char_id": target_char_id})
            self._conn.commit()
            return True, "OK", {"invite_id": inv_id, "guild_id": guild_id, "target_char_id": target_char_id}

    def list_pending_guild_invites(self, char_id: str) -> List[Dict[str, Any]]:
        with self._lock:
            rows = self._conn.execute(
                """
                SELECT gi.invite_id, gi.guild_id, gi.inviter_char_id, gi.created_at, g.name AS guild_name, g.tag AS guild_tag
                FROM guild_invites gi
                JOIN guilds g ON g.guild_id = gi.guild_id
                WHERE gi.target_char_id = ? AND gi.status = 'pending'
                ORDER BY gi.created_at DESC
                """,
                (char_id,),
            ).fetchall()
            return [dict(r) for r in rows]

    def respond_guild_invite(self, invite_id: str, char_id: str, accept: bool) -> Tuple[bool, str, Dict[str, Any]]:
        with self._lock:
            inv = self._conn.execute(
                "SELECT * FROM guild_invites WHERE invite_id = ? AND target_char_id = ? AND status = 'pending'",
                (invite_id, char_id),
            ).fetchone()
            if not inv:
                return False, "ERR_INVITE_NOT_FOUND", {}
            guild_id = inv["guild_id"]
            if not accept:
                self._conn.execute("UPDATE guild_invites SET status = 'rejected' WHERE invite_id = ?", (invite_id,))
                self._log_guild_history(guild_id, char_id, "INVITE_REJECTED", {"invite_id": invite_id})
                self._conn.commit()
                return True, "REJECTED", {"invite_id": invite_id}

            already = self._conn.execute("SELECT guild_id FROM guild_members WHERE char_id = ?", (char_id,)).fetchone()
            if already:
                return False, "ERR_ALREADY_IN_GUILD", {}
            self._conn.execute("UPDATE guild_invites SET status = 'accepted' WHERE invite_id = ?", (invite_id,))
            self._conn.execute(
                "INSERT INTO guild_members (guild_id, char_id, role, joined_at) VALUES (?, ?, 'member', ?)",
                (guild_id, char_id, _now()),
            )
            self._log_guild_history(guild_id, char_id, "MEMBER_JOINED", {"invite_id": invite_id})
            self._conn.commit()
            return True, "OK", self.get_guild(guild_id) or {}

    def set_guild_member_role(
        self, guild_id: str, actor_char_id: str, target_char_id: str, new_role: str
    ) -> Tuple[bool, str, Dict[str, Any]]:
        if new_role not in ("officer", "member"):
            return False, "ERR_INVALID_ROLE", {}
        with self._lock:
            actor_role = self._get_guild_member_role(guild_id, actor_char_id)
            if actor_role != "leader":
                return False, "ERR_GUILD_LEADER_ONLY", {}
            target_role = self._get_guild_member_role(guild_id, target_char_id)
            if not target_role or target_role == "leader":
                return False, "ERR_INVALID_TARGET_MEMBER", {}
            self._conn.execute(
                "UPDATE guild_members SET role = ? WHERE guild_id = ? AND char_id = ?",
                (new_role, guild_id, target_char_id),
            )
            self._log_guild_history(guild_id, actor_char_id, "ROLE_CHANGED", {"target_char_id": target_char_id, "role": new_role})
            self._conn.commit()
            return True, "OK", self.get_guild(guild_id) or {}

    def remove_guild_member(self, guild_id: str, actor_char_id: str, target_char_id: str) -> Tuple[bool, str, Dict[str, Any]]:
        with self._lock:
            actor_role = self._get_guild_member_role(guild_id, actor_char_id)
            target_role = self._get_guild_member_role(guild_id, target_char_id)
            if not actor_role or not target_role:
                return False, "ERR_GUILD_MEMBER_NOT_FOUND", {}
            if actor_char_id == target_char_id:
                if target_role == "leader":
                    return False, "ERR_LEADER_MUST_TRANSFER_OR_DISSOLVE", {}
                action = "MEMBER_LEFT"
            else:
                if actor_role == "member":
                    return False, "ERR_GUILD_PERMISSION_DENIED", {}
                if actor_role == "officer" and target_role != "member":
                    return False, "ERR_GUILD_PERMISSION_DENIED", {}
                if target_role == "leader":
                    return False, "ERR_CANNOT_KICK_LEADER", {}
                action = "MEMBER_REMOVED"
            self._conn.execute(
                "DELETE FROM guild_members WHERE guild_id = ? AND char_id = ?", (guild_id, target_char_id)
            )
            self._log_guild_history(guild_id, actor_char_id, action, {"target_char_id": target_char_id})
            self._conn.commit()
            return True, "OK", self.get_guild(guild_id) or {}

    def transfer_guild_leadership(self, guild_id: str, leader_char_id: str, new_leader_char_id: str) -> Tuple[bool, str, Dict[str, Any]]:
        with self._lock:
            if self._get_guild_member_role(guild_id, leader_char_id) != "leader":
                return False, "ERR_GUILD_LEADER_ONLY", {}
            if not self._get_guild_member_role(guild_id, new_leader_char_id) or leader_char_id == new_leader_char_id:
                return False, "ERR_INVALID_TARGET_MEMBER", {}
            self._conn.execute("UPDATE guilds SET leader_char_id = ? WHERE guild_id = ?", (new_leader_char_id, guild_id))
            self._conn.execute(
                "UPDATE guild_members SET role = 'officer' WHERE guild_id = ? AND char_id = ?", (guild_id, leader_char_id)
            )
            self._conn.execute(
                "UPDATE guild_members SET role = 'leader' WHERE guild_id = ? AND char_id = ?", (guild_id, new_leader_char_id)
            )
            self._log_guild_history(guild_id, leader_char_id, "LEADERSHIP_TRANSFERRED", {"new_leader_char_id": new_leader_char_id})
            self._conn.commit()
            return True, "OK", self.get_guild(guild_id) or {}

    def dissolve_guild(self, guild_id: str, leader_char_id: str) -> Tuple[bool, str]:
        with self._lock:
            if self._get_guild_member_role(guild_id, leader_char_id) != "leader":
                return False, "ERR_GUILD_LEADER_ONLY"
            self._conn.execute("DELETE FROM guilds WHERE guild_id = ?", (guild_id,))
            self._conn.commit()
            return True, "OK"

    # ---------- Chat Persistence ----------

    def save_chat_message(
        self,
        channel_type: str,
        channel_key: str,
        sender_char_id: str,
        sender_name: str,
        body: str,
        recipient_char_id: Optional[str] = None,
    ) -> Dict[str, Any]:
        msg_id = f"MSG-{uuid.uuid4().hex[:10].upper()}"
        now = _now()
        with self._lock:
            self._conn.execute(
                """
                INSERT INTO chat_messages (msg_id, channel_type, channel_key, sender_char_id, sender_name, recipient_char_id, body, created_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (msg_id, channel_type, channel_key, sender_char_id, sender_name, recipient_char_id, body, now),
            )
            self._conn.commit()
        return {
            "msg_id": msg_id,
            "channel_type": channel_type,
            "channel_key": channel_key,
            "sender_char_id": sender_char_id,
            "sender_name": sender_name,
            "recipient_char_id": recipient_char_id,
            "body": body,
            "ts": round(now, 2),
        }

    def get_chat_history(self, channel_type: str, channel_key: str, limit: int = 25) -> List[Dict[str, Any]]:
        with self._lock:
            rows = self._conn.execute(
                """
                SELECT msg_id, channel_type, channel_key, sender_char_id, sender_name, recipient_char_id, body, created_at AS ts
                FROM chat_messages
                WHERE channel_type = ? AND channel_key = ?
                ORDER BY created_at DESC LIMIT ?
                """,
                (channel_type, channel_key, limit),
            ).fetchall()
            return [dict(r) for r in reversed(rows)]

    # ---------- Atomic Player-to-Player Trading ----------

    def _row_to_trade(self, row: sqlite3.Row) -> Dict[str, Any]:
        return {
            "trade_id": row["trade_id"],
            "initiator_char_id": row["initiator_char_id"],
            "target_char_id": row["target_char_id"],
            "status": row["status"],
            "initiator_offer": json.loads(row["initiator_offer_json"]),
            "target_offer": json.loads(row["target_offer_json"]),
            "initiator_confirmed": bool(row["initiator_confirmed"]),
            "target_confirmed": bool(row["target_confirmed"]),
            "version": row["version"],
            "created_at": row["created_at"],
            "updated_at": row["updated_at"],
        }

    def get_trade(self, trade_id: str) -> Optional[Dict[str, Any]]:
        with self._lock:
            row = self._conn.execute("SELECT * FROM trades WHERE trade_id = ?", (trade_id,)).fetchone()
            return self._row_to_trade(row) if row else None

    def get_active_trade_for_char(self, char_id: str) -> Optional[Dict[str, Any]]:
        with self._lock:
            row = self._conn.execute(
                """
                SELECT * FROM trades
                WHERE status IN ('pending', 'active') AND (initiator_char_id = ? OR target_char_id = ?)
                ORDER BY created_at DESC LIMIT 1
                """,
                (char_id, char_id),
            ).fetchone()
            return self._row_to_trade(row) if row else None

    def create_trade(self, initiator_char_id: str, target_char_id: str) -> Tuple[bool, str, Dict[str, Any]]:
        if initiator_char_id == target_char_id:
            return False, "ERR_CANNOT_TRADE_SELF", {}
        with self._lock:
            if self.get_active_trade_for_char(initiator_char_id) or self.get_active_trade_for_char(target_char_id):
                return False, "ERR_CONCURRENT_TRADE_ACTIVE", {}
            trade_id = f"TRD-{uuid.uuid4().hex[:10].upper()}"
            now = _now()
            empty_offer = json.dumps({"siglos": 0, "items": {}})
            self._conn.execute(
                """
                INSERT INTO trades (
                    trade_id, initiator_char_id, target_char_id, status,
                    initiator_offer_json, target_offer_json,
                    initiator_confirmed, target_confirmed, version, created_at, updated_at
                )
                VALUES (?, ?, ?, 'pending', ?, ?, 0, 0, 1, ?, ?)
                """,
                (trade_id, initiator_char_id, target_char_id, empty_offer, empty_offer, now, now),
            )
            self._conn.commit()
            return True, "OK", self.get_trade(trade_id) or {}

    def accept_trade_invite(self, trade_id: str, char_id: str) -> Tuple[bool, str, Dict[str, Any]]:
        with self._lock:
            t = self.get_trade(trade_id)
            if not t or t["status"] != "pending" or t["target_char_id"] != char_id:
                return False, "ERR_TRADE_INVALID_STATE", {}
            self._conn.execute(
                "UPDATE trades SET status = 'active', updated_at = ? WHERE trade_id = ?",
                (_now(), trade_id),
            )
            self._conn.commit()
            return True, "OK", self.get_trade(trade_id) or {}

    def update_trade_offer(
        self, trade_id: str, char_id: str, siglos: int, items: Dict[str, int]
    ) -> Tuple[bool, str, Dict[str, Any]]:
        if siglos < 0:
            return False, "ERR_INVALID_OFFER", {}
        clean_items: Dict[str, int] = {}
        for k, v in items.items():
            q = int(v)
            if q < 0:
                return False, "ERR_INVALID_OFFER", {}
            if q > 0:
                clean_items[str(k)] = q

        with self._lock:
            t = self.get_trade(trade_id)
            if not t or t["status"] != "active" or char_id not in (t["initiator_char_id"], t["target_char_id"]):
                return False, "ERR_TRADE_INVALID_STATE", {}
            char = self.get_character(char_id)
            if not char:
                return False, "ERR_CHARACTER_NOT_FOUND", {}
            if siglos > char["siglos"]:
                return False, "ERR_INSUFFICIENT_SIGLOS", {}
            for iid, qty in clean_items.items():
                if int(char["inventory"].get(iid, 0)) < qty:
                    return False, "ERR_INSUFFICIENT_ITEM", {"item_id": iid}

            offer_json = json.dumps({"siglos": siglos, "items": clean_items}, ensure_ascii=False)
            col = "initiator_offer_json" if char_id == t["initiator_char_id"] else "target_offer_json"
            # CRITICAL: Any offer modification invalidates BOTH players' confirmations!
            self._conn.execute(
                f"""
                UPDATE trades
                SET {col} = ?, initiator_confirmed = 0, target_confirmed = 0, version = version + 1, updated_at = ?
                WHERE trade_id = ?
                """,
                (offer_json, _now(), trade_id),
            )
            self._conn.commit()
            return True, "OK", self.get_trade(trade_id) or {}

    def confirm_trade(self, trade_id: str, char_id: str, expected_version: Optional[int] = None) -> Tuple[bool, str, Dict[str, Any]]:
        with self._lock:
            t = self.get_trade(trade_id)
            if not t or t["status"] != "active" or char_id not in (t["initiator_char_id"], t["target_char_id"]):
                return False, "ERR_TRADE_INVALID_STATE", {}
            if expected_version is not None and expected_version != t["version"]:
                return False, "ERR_TRADE_VERSION_CHANGED", {"current_version": t["version"]}

            col = "initiator_confirmed" if char_id == t["initiator_char_id"] else "target_confirmed"
            self._conn.execute(
                f"UPDATE trades SET {col} = 1, updated_at = ? WHERE trade_id = ?",
                (_now(), trade_id),
            )
            self._conn.commit()
            t = self.get_trade(trade_id)
            if t and t["initiator_confirmed"] and t["target_confirmed"]:
                return self._execute_atomic_trade_locked(trade_id)
            return True, "CONFIRMED_WAITING_PEER", t or {}

    def _execute_atomic_trade_locked(self, trade_id: str) -> Tuple[bool, str, Dict[str, Any]]:
        """Executes the two-party swap atomically inside one SQLite transaction."""
        cur = self._conn.cursor()
        try:
            cur.execute("BEGIN IMMEDIATE")
            row = cur.execute("SELECT * FROM trades WHERE trade_id = ?", (trade_id,)).fetchone()
            if not row or row["status"] != "active" or not (row["initiator_confirmed"] and row["target_confirmed"]):
                cur.execute("ROLLBACK")
                return False, "ERR_TRADE_NOT_READY", {}

            cid_a = row["initiator_char_id"]
            cid_b = row["target_char_id"]
            off_a = json.loads(row["initiator_offer_json"])
            off_b = json.loads(row["target_offer_json"])

            ra = cur.execute("SELECT siglos, inventory_json FROM characters WHERE char_id = ?", (cid_a,)).fetchone()
            rb = cur.execute("SELECT siglos, inventory_json FROM characters WHERE char_id = ?", (cid_b,)).fetchone()
            if not ra or not rb:
                cur.execute("ROLLBACK")
                return False, "ERR_CHARACTER_NOT_FOUND", {}

            sig_a, inv_a = int(ra["siglos"]), json.loads(ra["inventory_json"])
            sig_b, inv_b = int(rb["siglos"]), json.loads(rb["inventory_json"])

            give_sig_a, give_items_a = int(off_a.get("siglos", 0)), dict(off_a.get("items", {}))
            give_sig_b, give_items_b = int(off_b.get("siglos", 0)), dict(off_b.get("items", {}))

            # Re-verify balances & ownership atomically
            if give_sig_a > sig_a or give_sig_b > sig_b:
                cur.execute("ROLLBACK")
                return False, "ERR_INSUFFICIENT_SIGLOS", {}
            for iid, q in give_items_a.items():
                if int(inv_a.get(iid, 0)) < int(q):
                    cur.execute("ROLLBACK")
                    return False, "ERR_INSUFFICIENT_ITEM", {"char_id": cid_a, "item_id": iid}
            for iid, q in give_items_b.items():
                if int(inv_b.get(iid, 0)) < int(q):
                    cur.execute("ROLLBACK")
                    return False, "ERR_INSUFFICIENT_ITEM", {"char_id": cid_b, "item_id": iid}

            # Apply swaps on copies
            new_inv_a = dict(inv_a)
            new_inv_b = dict(inv_b)
            for iid, q in give_items_a.items():
                rem = int(new_inv_a[iid]) - int(q)
                if rem == 0:
                    new_inv_a.pop(iid, None)
                else:
                    new_inv_a[iid] = rem
                new_inv_b[iid] = int(new_inv_b.get(iid, 0)) + int(q)

            for iid, q in give_items_b.items():
                rem = int(new_inv_b[iid]) - int(q)
                if rem == 0:
                    new_inv_b.pop(iid, None)
                else:
                    new_inv_b[iid] = rem
                new_inv_a[iid] = int(new_inv_a.get(iid, 0)) + int(q)

            if len(new_inv_a) > CONFIG.max_inventory_slots or len(new_inv_b) > CONFIG.max_inventory_slots:
                cur.execute("ROLLBACK")
                return False, "ERR_INVENTORY_FULL", {}

            new_sig_a = sig_a - give_sig_a + give_sig_b
            new_sig_b = sig_b - give_sig_b + give_sig_a
            now = _now()

            cur.execute(
                "UPDATE characters SET siglos = ?, inventory_json = ?, updated_at = ? WHERE char_id = ?",
                (new_sig_a, json.dumps(new_inv_a, ensure_ascii=False), now, cid_a),
            )
            cur.execute(
                "UPDATE characters SET siglos = ?, inventory_json = ?, updated_at = ? WHERE char_id = ?",
                (new_sig_b, json.dumps(new_inv_b, ensure_ascii=False), now, cid_b),
            )
            cur.execute(
                "UPDATE trades SET status = 'completed', updated_at = ? WHERE trade_id = ?",
                (now, trade_id),
            )
            # Record both sides in transaction_ledger with unique idempotency keys
            cur.execute(
                """
                INSERT INTO transaction_ledger (tx_id, idempotency_key, char_id, tx_type, delta_siglos, item_id, qty, balance_after, details_json, created_at)
                VALUES (?, ?, ?, 'P2P_TRADE', ?, NULL, 0, ?, ?, ?)
                """,
                (
                    f"TX-{uuid.uuid4().hex[:12].upper()}",
                    f"TRADE-{trade_id}-{cid_a}",
                    cid_a,
                    give_sig_b - give_sig_a,
                    new_sig_a,
                    json.dumps({"trade_id": trade_id, "peer": cid_b, "gave": off_a, "received": off_b}, ensure_ascii=False),
                    now,
                ),
            )
            cur.execute(
                """
                INSERT INTO transaction_ledger (tx_id, idempotency_key, char_id, tx_type, delta_siglos, item_id, qty, balance_after, details_json, created_at)
                VALUES (?, ?, ?, 'P2P_TRADE', ?, NULL, 0, ?, ?, ?)
                """,
                (
                    f"TX-{uuid.uuid4().hex[:12].upper()}",
                    f"TRADE-{trade_id}-{cid_b}",
                    cid_b,
                    give_sig_a - give_sig_b,
                    new_sig_b,
                    json.dumps({"trade_id": trade_id, "peer": cid_a, "gave": off_b, "received": off_a}, ensure_ascii=False),
                    now,
                ),
            )
            cur.execute("COMMIT")
            return True, "COMPLETED", self.get_trade(trade_id) or {}
        except Exception:
            cur.execute("ROLLBACK")
            raise

    def cancel_trade(self, trade_id: str, char_id: Optional[str] = None, reason: str = "cancelled") -> Tuple[bool, str, Dict[str, Any]]:
        with self._lock:
            t = self.get_trade(trade_id)
            if not t or t["status"] not in ("pending", "active"):
                return False, "ERR_TRADE_INVALID_STATE", {}
            if char_id and char_id not in (t["initiator_char_id"], t["target_char_id"]):
                return False, "ERR_TRADE_UNAUTHORIZED", {}
            self._conn.execute(
                "UPDATE trades SET status = 'cancelled', updated_at = ? WHERE trade_id = ?",
                (_now(), trade_id),
            )
            self._conn.commit()
            res = self.get_trade(trade_id) or {}
            res["cancel_reason"] = reason
            return True, "CANCELLED", res

    def cancel_active_trades_for_char(self, char_id: str, reason: str = "disconnect") -> List[Dict[str, Any]]:
        cancelled: List[Dict[str, Any]] = []
        with self._lock:
            rows = self._conn.execute(
                "SELECT trade_id FROM trades WHERE status IN ('pending', 'active') AND (initiator_char_id = ? OR target_char_id = ?)",
                (char_id, char_id),
            ).fetchall()
            for r in rows:
                ok, _, tr = self.cancel_trade(r["trade_id"], reason=reason)
                if ok:
                    cancelled.append(tr)
        return cancelled

    # ---------- Controlled PvP Records ----------

    def record_pvp_victory(
        self, zone_id: str, winner_char_id: str, loser_char_id: str, xp_gain: int, siglos_gain: int
    ) -> Tuple[bool, Dict[str, Any]]:
        now = _now()
        # Time-bucketed reward key prevents duplicate farming/replay within cooldown window
        bucket = int(now // CONFIG.pvp_reward_cooldown_s)
        reward_key = f"PVP-{zone_id}-{winner_char_id}-{loser_char_id}-{bucket}"
        match_id = f"PVPM-{uuid.uuid4().hex[:10].upper()}"
        with self._lock:
            try:
                self._conn.execute(
                    """
                    INSERT INTO pvp_matches (match_id, zone_id, winner_char_id, loser_char_id, reward_key, xp_awarded, siglos_awarded, created_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    (match_id, zone_id, winner_char_id, loser_char_id, reward_key, xp_gain, siglos_gain, now),
                )
                self._conn.commit()
            except sqlite3.IntegrityError:
                return False, {"duplicate_reward_blocked": True, "reward_key": reward_key}

        updated = self.award_combat_reward(
            char_id=winner_char_id,
            xp_gain=xp_gain,
            siglos_gain=siglos_gain,
            source_id=match_id,
            idempotency_key=reward_key,
            tx_type="PVP_REWARD",
        )
        return True, {
            "match_id": match_id,
            "duplicate_reward_blocked": False,
            "xp_awarded": xp_gain,
            "siglos_awarded": siglos_gain,
            "winner": updated,
        }

    # ---------- Shared Online Regional Events ----------

    def get_or_start_active_event(self, event_id: str) -> Optional[Dict[str, Any]]:
        cfg = SHARED_WORLD_EVENTS.get(event_id)
        if not cfg:
            return None
        with self._lock:
            row = self._conn.execute(
                "SELECT * FROM world_events WHERE event_id = ? AND status = 'active' ORDER BY started_at DESC LIMIT 1",
                (event_id,),
            ).fetchone()
            if row:
                return self._event_to_dict(row)
            inst_id = f"EVTI-{uuid.uuid4().hex[:10].upper()}"
            self._conn.execute(
                """
                INSERT INTO world_events (instance_id, event_id, zone_id, status, progress, target_progress, started_at)
                VALUES (?, ?, ?, 'active', 0, ?, ?)
                """,
                (inst_id, event_id, cfg["zone_id"], int(cfg["target_progress"]), _now()),
            )
            self._conn.commit()
            row = self._conn.execute("SELECT * FROM world_events WHERE instance_id = ?", (inst_id,)).fetchone()
            return self._event_to_dict(row)

    def _event_to_dict(self, row: sqlite3.Row) -> Dict[str, Any]:
        cfg = SHARED_WORLD_EVENTS.get(row["event_id"], {})
        contribs = self._conn.execute(
            """
            SELECT c.char_id, ch.name, c.contribution
            FROM world_event_contributions c
            JOIN characters ch ON ch.char_id = c.char_id
            WHERE c.instance_id = ?
            ORDER BY c.contribution DESC
            """,
            (row["instance_id"],),
        ).fetchall()
        return {
            "instance_id": row["instance_id"],
            "event_id": row["event_id"],
            "zone_id": row["zone_id"],
            "title_fa": cfg.get("title_fa", row["event_id"]),
            "faction_id": cfg.get("faction_id", ""),
            "status": row["status"],
            "progress": row["progress"],
            "target_progress": row["target_progress"],
            "participants": [dict(c) for c in contribs],
            "started_at": row["started_at"],
            "completed_at": row["completed_at"],
        }

    def list_active_events(self, zone_id: Optional[str] = None) -> List[Dict[str, Any]]:
        with self._lock:
            if zone_id:
                rows = self._conn.execute(
                    "SELECT * FROM world_events WHERE zone_id = ? AND status = 'active' ORDER BY started_at DESC",
                    (zone_id,),
                ).fetchall()
            else:
                rows = self._conn.execute(
                    "SELECT * FROM world_events WHERE status = 'active' ORDER BY started_at DESC"
                ).fetchall()
            return [self._event_to_dict(r) for r in rows]

    def contribute_world_event(
        self, instance_id: str, char_id: str, amount: int
    ) -> Tuple[bool, str, Dict[str, Any]]:
        amount = max(1, min(60, int(amount)))
        with self._lock:
            row = self._conn.execute("SELECT * FROM world_events WHERE instance_id = ?", (instance_id,)).fetchone()
            if not row:
                return False, "ERR_EVENT_NOT_FOUND", {}
            if row["status"] != "active":
                return False, "ERR_EVENT_ALREADY_COMPLETED", self._event_to_dict(row)

            now = _now()
            self._conn.execute(
                """
                INSERT INTO world_event_contributions (instance_id, char_id, contribution, updated_at)
                VALUES (?, ?, ?, ?)
                ON CONFLICT(instance_id, char_id) DO UPDATE SET contribution = contribution + excluded.contribution, updated_at = excluded.updated_at
                """,
                (instance_id, char_id, amount, now),
            )
            new_prog = min(int(row["target_progress"]), int(row["progress"]) + amount)
            completed_now = new_prog >= int(row["target_progress"])
            if completed_now:
                self._conn.execute(
                    "UPDATE world_events SET progress = ?, status = 'completed', completed_at = ? WHERE instance_id = ?",
                    (new_prog, now, instance_id),
                )
            else:
                self._conn.execute(
                    "UPDATE world_events SET progress = ? WHERE instance_id = ?",
                    (new_prog, instance_id),
                )
            self._conn.commit()

            ev_dict = self._event_to_dict(
                self._conn.execute("SELECT * FROM world_events WHERE instance_id = ?", (instance_id,)).fetchone()
            )
            region_after = None
            if completed_now:
                cfg = SHARED_WORLD_EVENTS.get(row["event_id"], {})
                region_after = self.apply_region_consequence(
                    zone_id=row["zone_id"],
                    security_delta=int(cfg.get("security_delta", 10)),
                    faction_id=str(cfg.get("faction_id", "FACTION-LOCAL")),
                    influence_delta=int(cfg.get("influence_delta", 10)),
                    outcome_fa=str(cfg.get("outcome_fa", "")),
                )
            return True, ("COMPLETED" if completed_now else "PROGRESSED"), {
                "event": ev_dict,
                "completed_now": completed_now,
                "region_state": region_after,
            }

    def claim_world_event_reward(self, instance_id: str, char_id: str) -> Tuple[bool, str, Dict[str, Any]]:
        with self._lock:
            row = self._conn.execute("SELECT * FROM world_events WHERE instance_id = ?", (instance_id,)).fetchone()
            if not row or row["status"] != "completed":
                return False, "ERR_EVENT_NOT_COMPLETED", {}
            contrib = self._conn.execute(
                "SELECT contribution FROM world_event_contributions WHERE instance_id = ? AND char_id = ?",
                (instance_id, char_id),
            ).fetchone()
            if not contrib or int(contrib["contribution"]) <= 0:
                return False, "ERR_NO_EVENT_CONTRIBUTION", {}

            cfg = SHARED_WORLD_EVENTS.get(row["event_id"], {})
            xp_r = int(cfg.get("reward_xp", 50))
            sig_r = int(cfg.get("reward_siglos", 20))
            item_r = cfg.get("reward_item_id")
            qty_r = int(cfg.get("reward_item_qty", 1))
            try:
                self._conn.execute(
                    """
                    INSERT INTO world_event_rewards (instance_id, char_id, xp_awarded, siglos_awarded, item_id, qty, claimed_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?)
                    """,
                    (instance_id, char_id, xp_r, sig_r, item_r, qty_r, _now()),
                )
                self._conn.commit()
            except sqlite3.IntegrityError:
                return False, "ERR_EVENT_REWARD_ALREADY_CLAIMED", {}

        updated = self.award_combat_reward(
            char_id=char_id,
            xp_gain=xp_r,
            siglos_gain=sig_r,
            source_id=instance_id,
            idempotency_key=f"EVTREW-{instance_id}-{char_id}",
            tx_type="WORLD_EVENT_REWARD",
            item_id=item_r,
            item_qty=qty_r,
        )
        return True, "OK", {
            "instance_id": instance_id,
            "xp_awarded": xp_r,
            "siglos_awarded": sig_r,
            "item_id": item_r,
            "qty": qty_r,
            "character": updated,
        }


    # ==================== M13 LIVING WORLD AUTHORITATIVE STATE ====================

    def _init_m13_schema(self) -> None:
        with self._lock:
            self._conn.executescript(
                """
                CREATE TABLE IF NOT EXISTS m13_world_clock (
                    id INTEGER PRIMARY KEY CHECK (id = 1),
                    day_count INTEGER NOT NULL DEFAULT 1,
                    phase_index INTEGER NOT NULL DEFAULT 1,
                    snapshot_version INTEGER NOT NULL DEFAULT 1,
                    updated_at REAL NOT NULL
                );
                CREATE TABLE IF NOT EXISTS m13_settlements (
                    region_key TEXT PRIMARY KEY,
                    name_fa TEXT NOT NULL,
                    condition TEXT NOT NULL,
                    security INTEGER NOT NULL,
                    trade INTEGER NOT NULL,
                    population INTEGER NOT NULL,
                    storage_json TEXT NOT NULL,
                    updated_at REAL NOT NULL
                );
                CREATE TABLE IF NOT EXISTS m13_caravans (
                    caravan_id TEXT PRIMARY KEY,
                    name_fa TEXT NOT NULL,
                    origin TEXT NOT NULL,
                    destination TEXT NOT NULL,
                    faction TEXT NOT NULL,
                    state TEXT NOT NULL,
                    progress REAL NOT NULL DEFAULT 0.0,
                    escort_strength INTEGER NOT NULL DEFAULT 60,
                    cargo_json TEXT NOT NULL,
                    updated_at REAL NOT NULL
                );
                CREATE TABLE IF NOT EXISTS m13_world_chronicle (
                    entry_id TEXT PRIMARY KEY,
                    region_key TEXT NOT NULL,
                    world_time_fa TEXT NOT NULL,
                    title_fa TEXT NOT NULL,
                    summary_fa TEXT NOT NULL,
                    origin TEXT NOT NULL,
                    importance INTEGER NOT NULL DEFAULT 3,
                    created_at REAL NOT NULL
                );
                CREATE TABLE IF NOT EXISTS m13_scenario_resolutions (
                    idempotency_key TEXT PRIMARY KEY,
                    event_id TEXT NOT NULL,
                    char_id TEXT NOT NULL,
                    xp_awarded INTEGER NOT NULL,
                    siglos_awarded INTEGER NOT NULL,
                    resolved_at REAL NOT NULL
                );
                """
            )
            now = _now()
            self._conn.execute(
                "INSERT OR IGNORE INTO m13_world_clock (id, day_count, phase_index, snapshot_version, updated_at) VALUES (1, 1, 1, 1, ?)",
                (now,),
            )
            seed_settlements = [
                ("persis", "آبادی پارس", "THREATENED", 58, 64, 185, {"CON-DATE-BREAD": 12, "MAT-CLAY-TABLET": 10, "MAT-LINEN-CLOTH": 8}),
                ("royal_road", "ایستگاه راه شاهی", "THREATENED", 52, 76, 120, {"MAT-LEATHER-STRAP": 11, "MAT-POMEGRANATE-OIL": 9, "CON-HERB-INFUSION": 7}),
                ("nameless_ruin", "اردوگاه حاشیه ویرانه بی‌نام", "DISRUPTED", 24, 22, 18, {"MAT-ASH-RESIN": 8, "MAT-BRONZE-INGOT": 6}),
                ("royal_court", "دیوان اداری و بایگانی پارس", "STABLE", 84, 78, 260, {"MAT-CLAY-TABLET": 16, "MAT-BRONZE-INGOT": 12, "MAT-LINEN-CLOTH": 10}),
                ("red_pass", "دژ و پادگان گذرگاه سرخ", "DISRUPTED", 36, 40, 140, {"MAT-IRON-ORE": 12, "MAT-MOUNTAIN-HERB": 10, "CON-FRONTIER-SALVE": 4}),
                ("west_watchpost", "پاسگاه دیده‌بانی غرب", "THREATENED", 46, 50, 74, {"MAT-LEATHER-STRAP": 9, "MAT-IRON-ORE": 8}),
                ("crown_in_dust", "صفه پارسه (تخلیه ۳۳۰ ق.م)", "DAMAGED", 20, 18, 95, {"MAT-ASH-RESIN": 7, "MAT-BRONZE-INGOT": 5}),
            ]
            for rk, nfa, cond, sec, trd, pop, st in seed_settlements:
                self._conn.execute(
                    "INSERT OR IGNORE INTO m13_settlements (region_key, name_fa, condition, security, trade, population, storage_json, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
                    (rk, nfa, cond, sec, trd, pop, json.dumps(st, ensure_ascii=False), now),
                )
            seed_caravans = [
                ("CAR-01", "کاروان تدارکات پارس به شاهراه", "persis", "royal_road", "FACTION-TRADE", "DELAYED", 0.0, 62, {"CON-DATE-BREAD": 4, "MAT-LINEN-CLOTH": 3}),
                ("CAR-02", "کاروان لوح‌های دیوان شاهی", "royal_road", "royal_court", "FACTION-ROYAL", "TRAVELING", 0.25, 80, {"MAT-CLAY-TABLET": 4, "MAT-POMEGRANATE-OIL": 3}),
                ("CAR-03", "کاروان تدارکات دژ گذرگاه سرخ", "royal_road", "red_pass", "FACTION-ROYAL", "WAITING", 0.0, 55, {"CON-DATE-BREAD": 4, "CON-HERB-INFUSION": 3}),
                ("CAR-04", "کاروان چاپار و پوست دیده‌بانی غرب", "red_pass", "west_watchpost", "FACTION-NOMAD", "TRAVELING", 0.25, 68, {"MAT-IRON-ORE": 3, "MAT-LEATHER-STRAP": 4}),
            ]
            for cid, nfa, orig, dest, fac, st, prog, esc, cargo in seed_caravans:
                self._conn.execute(
                    "INSERT OR IGNORE INTO m13_caravans (caravan_id, name_fa, origin, destination, faction, state, progress, escort_strength, cargo_json, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
                    (cid, nfa, orig, dest, fac, st, prog, esc, json.dumps(cargo, ensure_ascii=False), now),
                )
            self._conn.execute(
                "INSERT OR IGNORE INTO m13_world_chronicle (entry_id, region_key, world_time_fa, title_fa, summary_fa, origin, importance, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
                ("CANON-330BCE-PERSEPOLIS", "crown_in_dust", "۳۳۰ ق.م [FACT]", "آتش‌سوزی و سقوط صفه پارسه", "لنگر تاریخی ثابت کتاب اول: سرنوشت پارسه تغییر نمی‌کند.", "HISTORICAL_CANON", 5, now),
            )
            self._conn.commit()

    def get_m13_world_snapshot(self) -> Dict[str, Any]:
        with self._lock:
            clk = self._conn.execute("SELECT * FROM m13_world_clock WHERE id = 1").fetchone()
            stls = {}
            for r in self._conn.execute("SELECT * FROM m13_settlements").fetchall():
                stls[r["region_key"]] = {
                    "name_fa": r["name_fa"],
                    "condition": r["condition"],
                    "security": int(r["security"]),
                    "trade": int(r["trade"]),
                    "population": int(r["population"]),
                    "storage": json.loads(r["storage_json"]),
                }
            cars = {}
            for r in self._conn.execute("SELECT * FROM m13_caravans").fetchall():
                cars[r["caravan_id"]] = {
                    "id": r["caravan_id"],
                    "name_fa": r["name_fa"],
                    "origin": r["origin"],
                    "destination": r["destination"],
                    "faction": r["faction"],
                    "state": r["state"],
                    "progress": float(r["progress"]),
                    "escort_strength": int(r["escort_strength"]),
                    "cargo": json.loads(r["cargo_json"]),
                }
            chron = [
                {
                    "id": r["entry_id"],
                    "region": r["region_key"],
                    "world_time_fa": r["world_time_fa"],
                    "title_fa": r["title_fa"],
                    "summary_fa": r["summary_fa"],
                    "origin": r["origin"],
                    "importance": int(r["importance"]),
                }
                for r in self._conn.execute("SELECT * FROM m13_world_chronicle ORDER BY created_at ASC").fetchall()
            ]
            resolved = [
                r["event_id"]
                for r in self._conn.execute("SELECT DISTINCT event_id FROM m13_scenario_resolutions").fetchall()
            ]
            return {
                "day_count": int(clk["day_count"]),
                "phase_index": int(clk["phase_index"]),
                "snapshot_version": int(clk["snapshot_version"]),
                "settlements": stls,
                "caravans": cars,
                "chronicle": chron,
                "resolved_scenarios": resolved,
            }

    def advance_m13_world_tick(self, steps: int = 1) -> Dict[str, Any]:
        bounded = max(1, min(int(steps), 12))
        now = _now()
        with self._lock:
            clk = self._conn.execute("SELECT * FROM m13_world_clock WHERE id = 1").fetchone()
            day_c = int(clk["day_count"])
            ph = int(clk["phase_index"])
            ver = int(clk["snapshot_version"])
            for _ in range(bounded):
                ph = (ph + 1) % 4
                if ph == 0:
                    day_c += 1
                ver += 1
                for c in self._conn.execute("SELECT * FROM m13_caravans WHERE state = 'TRAVELING'").fetchall():
                    prog = float(c["progress"]) + 0.35
                    if prog >= 1.0:
                        dest = c["destination"]
                        cargo = json.loads(c["cargo_json"])
                        srow = self._conn.execute("SELECT storage_json, trade FROM m13_settlements WHERE region_key = ?", (dest,)).fetchone()
                        if srow:
                            st = json.loads(srow["storage_json"])
                            for k, v in cargo.items():
                                st[k] = min(30, int(st.get(k, 0)) + int(v))
                            self._conn.execute(
                                "UPDATE m13_settlements SET storage_json = ?, trade = MIN(100, trade + 5), updated_at = ? WHERE region_key = ?",
                                (json.dumps(st, ensure_ascii=False), now, dest),
                            )
                        self._conn.execute(
                            "UPDATE m13_caravans SET state = 'ARRIVED', progress = 1.0, updated_at = ? WHERE caravan_id = ?",
                            (now, c["caravan_id"]),
                        )
                    else:
                        self._conn.execute(
                            "UPDATE m13_caravans SET progress = ?, updated_at = ? WHERE caravan_id = ?",
                            (round(prog, 3), now, c["caravan_id"]),
                        )
            self._conn.execute(
                "UPDATE m13_world_clock SET day_count = ?, phase_index = ?, snapshot_version = ?, updated_at = ? WHERE id = 1",
                (day_c, ph, ver, now),
            )
            self._conn.commit()
        return self.get_m13_world_snapshot()

    def resolve_m13_scenario(self, char_id: str, event_id: str, idempotency_key: str) -> Tuple[bool, str, Dict[str, Any]]:
        scenarios = {
            "EVT-M13-CARAVAN-01": ("royal_road", "کاروان متوقف‌شده شاهراه", "کاروان تدارکات پارس سالم به شاهراه رسید.", 18, 22, "RECOVERING", "CAR-01", "ARRIVED", 65, 30),
            "EVT-M13-WORKSHOP-01": ("persis", "احیای کارگاه سفال و کتان پارس", "کارگاه پارس احیا شد و تولید لوح از سر گرفته شد.", 8, 18, "GROWING", "", "", 60, 25),
            "EVT-M13-WILDLIFE-01": ("persis", "تهدید گرگ‌های زاگرس در حاشیه باغ", "تهدید گرگ‌های زاگرس از حاشیه قنات دور شد.", 16, 8, "STABLE", "", "", 55, 20),
            "EVT-M13-FRONTIER-01": ("red_pass", "یورش مرزی و گشایش گردنه سرخ", "دفاع از گذرگاه سرخ موفق بود و کاروان به حرکت درآمد.", 26, 20, "RECOVERING", "CAR-03", "TRAVELING", 80, 40),
            "EVT-M13-REP-01": ("royal_court", "ثبت اعتبار و دسترسی ویژه بایگانی پارس", "نام مسافر به عنوان معتمد در بایگانی دیوان پارس ثبت شد.", 10, 14, "GROWING", "", "", 75, 35),
        }
        if event_id not in scenarios:
            return False, "ERR_UNKNOWN_M13_SCENARIO", {}
        rk, title_fa, summary_fa, sec_d, trd_d, new_cond, cid, cst, xp_r, sig_r = scenarios[event_id]
        now = _now()
        with self._lock:
            try:
                self._conn.execute(
                    "INSERT INTO m13_scenario_resolutions (idempotency_key, event_id, char_id, xp_awarded, siglos_awarded, resolved_at) VALUES (?, ?, ?, ?, ?, ?)",
                    (idempotency_key, event_id, char_id, xp_r, sig_r, now),
                )
            except sqlite3.IntegrityError:
                return False, "ERR_DUPLICATE_IDEMPOTENCY_KEY", {}

            self._conn.execute(
                "UPDATE m13_settlements SET security = MIN(100, security + ?), trade = MIN(100, trade + ?), condition = ?, updated_at = ? WHERE region_key = ?",
                (sec_d, trd_d, new_cond, now, rk),
            )
            if cid and cst:
                self._conn.execute(
                    "UPDATE m13_caravans SET state = ?, updated_at = ? WHERE caravan_id = ?",
                    (cst, now, cid),
                )
            clk = self._conn.execute("SELECT day_count, snapshot_version FROM m13_world_clock WHERE id = 1").fetchone()
            self._conn.execute(
                "UPDATE m13_world_clock SET snapshot_version = snapshot_version + 1, updated_at = ? WHERE id = 1",
                (now,),
            )
            self._conn.execute(
                "INSERT OR IGNORE INTO m13_world_chronicle (entry_id, region_key, world_time_fa, title_fa, summary_fa, origin, importance, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
                (f"CHR-{event_id}", rk, f"روز {int(clk['day_count'])}", title_fa, summary_fa, "PLAYER_HISTORY", 4, now),
            )
            self._conn.commit()

        updated_char = self.award_combat_reward(
            char_id=char_id,
            xp_gain=xp_r,
            siglos_gain=sig_r,
            source_id=event_id,
            idempotency_key=f"M13REW-{idempotency_key}",
            tx_type="M13_SCENARIO_REWARD",
        )
        return True, "OK", {
            "event_id": event_id,
            "xp_awarded": xp_r,
            "siglos_awarded": sig_r,
            "character": updated_char,
            "snapshot": self.get_m13_world_snapshot(),
        }

    def sync_m13_offline_snapshot(self, char_id: str, client_snapshot_version: int, resolved_scenarios: List[str]) -> Dict[str, Any]:
        imported = []
        skipped = []
        for eid in resolved_scenarios:
            ikey = f"OFFLINE-SYNC-{char_id}-{eid}"
            ok, code, _ = self.resolve_m13_scenario(char_id, eid, ikey)
            if ok:
                imported.append(eid)
            else:
                skipped.append({"event_id": eid, "reason": code})
        snap = self.get_m13_world_snapshot()
        return {
            "server_authoritative": True,
            "client_version_was_stale": client_snapshot_version < int(snap["snapshot_version"]),
            "imported_scenarios": imported,
            "skipped_scenarios": skipped,
            "snapshot": snap,
        }


    # ---------- M14 Authoritative RPG Character, Improvement, Respec & Seven Seals ----------

    def _init_m14_schema(self) -> None:
        with self._lock:
            self._conn.executescript(
                """
                CREATE TABLE IF NOT EXISTS m14_character_rpg (
                    char_id TEXT PRIMARY KEY,
                    attributes_json TEXT NOT NULL,
                    specialization TEXT NOT NULL DEFAULT '',
                    active_build_preset TEXT NOT NULL DEFAULT 'BUILD-SEAL-TACTICIAN',
                    unlocked_seals_json TEXT NOT NULL DEFAULT '["SEAL-MEMORY"]',
                    active_seal_id TEXT NOT NULL DEFAULT 'SEAL-MEMORY',
                    item_improvements_json TEXT NOT NULL DEFAULT '{}',
                    ability_ranks_json TEXT NOT NULL DEFAULT '{"ABL-DUST-STEP":1,"ABL-STONE-FOCUS":1}',
                    focus REAL NOT NULL DEFAULT 100.0,
                    max_focus REAL NOT NULL DEFAULT 100.0,
                    respec_count INTEGER NOT NULL DEFAULT 0,
                    updated_at TEXT NOT NULL
                );
                CREATE TABLE IF NOT EXISTS m14_action_ledger (
                    idempotency_key TEXT PRIMARY KEY,
                    char_id TEXT NOT NULL,
                    action_type TEXT NOT NULL,
                    payload_json TEXT NOT NULL,
                    created_at TEXT NOT NULL
                );
                """
            )
            self._conn.commit()

    def _ensure_m14_row(self, char_id: str) -> Dict[str, Any]:
        row = self._conn.execute("SELECT * FROM m14_character_rpg WHERE char_id = ?", (char_id,)).fetchone()
        if row is None:
            now = _now()
            default_attrs = json.dumps({"might": 5, "agility": 5, "endurance": 5, "insight": 5})
            self._conn.execute(
                """
                INSERT INTO m14_character_rpg (char_id, attributes_json, updated_at)
                VALUES (?, ?, ?)
                """,
                (char_id, default_attrs, now),
            )
            self._conn.commit()
            row = self._conn.execute("SELECT * FROM m14_character_rpg WHERE char_id = ?", (char_id,)).fetchone()
        return dict(row)

    def get_m14_character_sheet(self, char_id: str) -> Optional[Dict[str, Any]]:
        char = self.get_character(char_id)
        if not char:
            return None
        with self._lock:
            row = self._ensure_m14_row(char_id)
        attrs = json.loads(row["attributes_json"])
        imps = json.loads(row["item_improvements_json"])
        seals = json.loads(row["unlocked_seals_json"])
        ranks = json.loads(row["ability_ranks_json"])
        lvl = int(char["level"])
        end_val = int(attrs.get("endurance", 5))
        ins_val = int(attrs.get("insight", 5))
        agi_val = int(attrs.get("agility", 5))
        might_val = int(attrs.get("might", 5))
        w_bonus_map = {0: 0, 1: 4, 2: 8, 3: 13}
        a_bonus_map = {0: 0, 1: 3, 2: 6, 3: 10}
        total_w_imp = sum(w_bonus_map.get(min(3, max(0, int(v))), 0) for k, v in imps.items() if k.startswith("EQP-WPN"))
        total_a_imp = sum(a_bonus_map.get(min(3, max(0, int(v))), 0) for k, v in imps.items() if k.startswith("EQP-ARM") or k.startswith("EQP-SHD"))
        max_hp = max(70, 100 + (lvl - 1) * 14 + (end_val - 5) * 10)
        max_focus = 100.0 + (lvl - 1) * 6.0 + (ins_val - 5) * 5.0
        total_def = max(0, int(round((end_val - 5) * 0.8)) + total_a_imp)
        dmg_red = min(0.52, total_def / (total_def + 38.0))
        melee_dmg = max(8, int(round((24 + (lvl - 1) * 3 + total_w_imp) * (1.0 + (might_val - 5) * 0.025))))
        crit_pct = int(round(min(0.45, max(0.05, 0.08 + (agi_val - 5) * 0.015)) * 100))
        return {
            "char_id": char_id,
            "name": char["name"],
            "level": lvl,
            "siglos": int(char["siglos"]),
            "attributes": attrs,
            "specialization": row["specialization"],
            "active_build_preset": row["active_build_preset"],
            "unlocked_seals": seals,
            "active_seal_id": row["active_seal_id"],
            "item_improvements": imps,
            "ability_ranks": ranks,
            "respec_count": int(row["respec_count"]),
            "derived_breakdown": {
                "max_hp": {"base": 100 + (lvl - 1) * 14, "attributes": (end_val - 5) * 10, "final": max_hp},
                "max_focus": {"base": 100.0 + (lvl - 1) * 6.0, "attributes": (ins_val - 5) * 5.0, "final": max_focus},
                "defense": {"attributes": int(round((end_val - 5) * 0.8)), "improvement": total_a_imp, "final": total_def},
                "damage_reduction_pct": int(round(dmg_red * 100)),
                "melee_damage": {"base": 24 + (lvl - 1) * 3, "improvement": total_w_imp, "final": melee_dmg},
                "crit_chance_pct": crit_pct,
            },
        }

    def improve_m14_equipment(self, char_id: str, item_id: str, idempotency_key: str) -> Tuple[bool, str, Dict[str, Any]]:
        tier_costs = {1: 15, 2: 35, 3: 65}
        now = _now()
        with self._lock:
            dup = self._conn.execute("SELECT payload_json FROM m14_action_ledger WHERE idempotency_key = ?", (idempotency_key,)).fetchone()
            if dup:
                return True, "IDEMPOTENT_REPLAY", json.loads(dup["payload_json"])
            char = self.get_character(char_id)
            if not char:
                return False, "ERR_CHARACTER_NOT_FOUND", {}
            if not (item_id.startswith("EQP-WPN") or item_id.startswith("EQP-ARM") or item_id.startswith("EQP-SHD")):
                return False, "ERR_ITEM_NOT_IMPROVABLE", {}
            row = self._ensure_m14_row(char_id)
            imps = json.loads(row["item_improvements_json"])
            cur_tier = int(imps.get(item_id, 0))
            if cur_tier >= 3:
                return False, "ERR_MAX_IMPROVEMENT_TIER", {"max_tier": 3}
            next_tier = cur_tier + 1
            cost = tier_costs[next_tier]
            if int(char["siglos"]) < cost:
                return False, "ERR_INSUFFICIENT_SIGLOS", {"required": cost, "current": int(char["siglos"])}
            new_sig = int(char["siglos"]) - cost
            imps[item_id] = next_tier
            self._conn.execute("UPDATE characters SET siglos = ?, updated_at = ? WHERE char_id = ?", (new_sig, now, char_id))
            self._conn.execute(
                "UPDATE m14_character_rpg SET item_improvements_json = ?, updated_at = ? WHERE char_id = ?",
                (json.dumps(imps, ensure_ascii=False), now, char_id),
            )
            res = {"item_id": item_id, "new_tier": next_tier, "cost_siglos": cost, "siglos_after": new_sig}
            self._conn.execute(
                "INSERT INTO m14_action_ledger (idempotency_key, char_id, action_type, payload_json, created_at) VALUES (?, ?, 'IMPROVE_EQUIPMENT', ?, ?)",
                (idempotency_key, char_id, json.dumps(res, ensure_ascii=False), now),
            )
            self._conn.commit()
        res["sheet"] = self.get_m14_character_sheet(char_id)
        return True, "OK", res

    def respec_m14_character(self, char_id: str, idempotency_key: str) -> Tuple[bool, str, Dict[str, Any]]:
        now = _now()
        with self._lock:
            dup = self._conn.execute("SELECT payload_json FROM m14_action_ledger WHERE idempotency_key = ?", (idempotency_key,)).fetchone()
            if dup:
                return True, "IDEMPOTENT_REPLAY", json.loads(dup["payload_json"])
            char = self.get_character(char_id)
            if not char:
                return False, "ERR_CHARACTER_NOT_FOUND", {}
            cost = 25 + int(char["level"]) * 10
            if int(char["siglos"]) < cost:
                return False, "ERR_INSUFFICIENT_SIGLOS", {"required": cost, "current": int(char["siglos"])}
            row = self._ensure_m14_row(char_id)
            new_sig = int(char["siglos"]) - cost
            reset_attrs = json.dumps({"might": 5, "agility": 5, "endurance": 5, "insight": 5})
            new_cnt = int(row["respec_count"]) + 1
            self._conn.execute("UPDATE characters SET siglos = ?, updated_at = ? WHERE char_id = ?", (new_sig, now, char_id))
            self._conn.execute(
                "UPDATE m14_character_rpg SET attributes_json = ?, specialization = '', respec_count = ?, updated_at = ? WHERE char_id = ?",
                (reset_attrs, new_cnt, now, char_id),
            )
            res = {"cost_siglos": cost, "siglos_after": new_sig, "respec_count": new_cnt}
            self._conn.execute(
                "INSERT INTO m14_action_ledger (idempotency_key, char_id, action_type, payload_json, created_at) VALUES (?, ?, 'RESPEC', ?, ?)",
                (idempotency_key, char_id, json.dumps(res, ensure_ascii=False), now),
            )
            self._conn.commit()
        res["sheet"] = self.get_m14_character_sheet(char_id)
        return True, "OK", res

    def unlock_m14_seal(self, char_id: str, seal_id: str, idempotency_key: str) -> Tuple[bool, str, Dict[str, Any]]:
        seal_gates = {
            "SEAL-MEMORY": 1,
            "SEAL-OATH": 2,
            "SEAL-FIRE": 2,
            "SEAL-BLOOD": 3,
            "SEAL-WISDOM": 3,
            "SEAL-SHADOW": 4,
            "SEAL-FATE": 5,
        }
        if seal_id not in seal_gates:
            return False, "ERR_UNKNOWN_SEAL", {}
        now = _now()
        with self._lock:
            dup = self._conn.execute("SELECT payload_json FROM m14_action_ledger WHERE idempotency_key = ?", (idempotency_key,)).fetchone()
            if dup:
                return True, "IDEMPOTENT_REPLAY", json.loads(dup["payload_json"])
            char = self.get_character(char_id)
            if not char:
                return False, "ERR_CHARACTER_NOT_FOUND", {}
            req_lvl = seal_gates[seal_id]
            if int(char["level"]) < req_lvl:
                return False, "ERR_SEAL_LEVEL_REQUIRED", {"required_level": req_lvl, "current_level": int(char["level"])}
            row = self._ensure_m14_row(char_id)
            seals = json.loads(row["unlocked_seals_json"])
            if seal_id not in seals:
                seals.append(seal_id)
            self._conn.execute(
                "UPDATE m14_character_rpg SET unlocked_seals_json = ?, active_seal_id = ?, updated_at = ? WHERE char_id = ?",
                (json.dumps(seals, ensure_ascii=False), seal_id, now, char_id),
            )
            res = {"seal_id": seal_id, "unlocked_seals": seals, "active_seal_id": seal_id}
            self._conn.execute(
                "INSERT INTO m14_action_ledger (idempotency_key, char_id, action_type, payload_json, created_at) VALUES (?, ?, 'UNLOCK_SEAL', ?, ?)",
                (idempotency_key, char_id, json.dumps(res, ensure_ascii=False), now),
            )
            self._conn.commit()
        res["sheet"] = self.get_m14_character_sheet(char_id)
        return True, "OK", res


    # ---------- M15 Authoritative Narrative State, Branching Decisions & Offline Sync ----------

    def _init_m15_schema(self) -> None:
        with self._lock:
            self._conn.executescript(
                """
                CREATE TABLE IF NOT EXISTS m15_narrative_state (
                    char_id TEXT PRIMARY KEY,
                    decisions_json TEXT NOT NULL DEFAULT '{}',
                    relationships_json TEXT NOT NULL DEFAULT '{}',
                    codex_json TEXT NOT NULL DEFAULT '["CDX-M15-ROYAL-ROAD-FACT","CDX-M15-NAMELESS-MYSTERY"]',
                    delayed_json TEXT NOT NULL DEFAULT '{}',
                    events_json TEXT NOT NULL DEFAULT '[]',
                    version INTEGER NOT NULL DEFAULT 1,
                    updated_at TEXT NOT NULL
                );
                CREATE TABLE IF NOT EXISTS m15_decision_ledger (
                    idempotency_key TEXT PRIMARY KEY,
                    char_id TEXT NOT NULL,
                    decision_id TEXT NOT NULL,
                    choice_id TEXT NOT NULL,
                    payload_json TEXT NOT NULL,
                    created_at TEXT NOT NULL
                );
                """
            )
            self._conn.commit()

    def _ensure_m15_row(self, char_id: str) -> Dict[str, Any]:
        row = self._conn.execute("SELECT * FROM m15_narrative_state WHERE char_id = ?", (char_id,)).fetchone()
        if row is None:
            now = _now()
            init_rels = {
                "CHR-FIC-001": {"trust": 15, "respect": 10, "suspicion": 5, "fear": 0, "obligation": 0},
                "CHR-FIC-002": {"trust": 20, "respect": 15, "suspicion": 0, "fear": 0, "obligation": 5},
                "CHR-FIC-003": {"trust": 0, "respect": 10, "suspicion": 25, "fear": 0, "obligation": 0},
                "CHR-MEM-001": {"trust": 5, "respect": 20, "suspicion": 10, "fear": 0, "obligation": 0},
                "CHR-FIC-004": {"trust": 10, "respect": 25, "suspicion": 5, "fear": 0, "obligation": 0},
            }
            self._conn.execute(
                "INSERT INTO m15_narrative_state (char_id, relationships_json, updated_at) VALUES (?, ?, ?)",
                (char_id, json.dumps(init_rels, ensure_ascii=False), now),
            )
            self._conn.commit()
            row = self._conn.execute("SELECT * FROM m15_narrative_state WHERE char_id = ?", (char_id,)).fetchone()
        return dict(row)

    def get_m15_narrative_state(self, char_id: str) -> Optional[Dict[str, Any]]:
        if not self.get_character(char_id):
            return None
        with self._lock:
            row = self._ensure_m15_row(char_id)
        return {
            "char_id": char_id,
            "version": int(row["version"]),
            "decisions": json.loads(row["decisions_json"]),
            "relationships": json.loads(row["relationships_json"]),
            "codex_unlocked": json.loads(row["codex_json"]),
            "delayed_consequences": json.loads(row["delayed_json"]),
            "narrative_events": json.loads(row["events_json"]),
        }

    def commit_m15_decision(self, char_id: str, decision_id: str, choice_id: str, idempotency_key: str) -> Tuple[bool, str, Dict[str, Any]]:
        valid_choices = {
            "DEC-PERSIS-TABLET": {
                "CH-ARCHIVE-PRESERVE": {
                    "rels": {"CHR-FIC-001": {"trust": 20, "respect": 15, "suspicion": -5}, "CHR-FIC-002": {"trust": -10, "suspicion": 15}},
                    "codex": "CDX-M15-ARCHIVE-RECORD",
                    "delayed": "DELAYED-COURT-AUDIT-PERSIS",
                    "xp": 80, "siglos": 25, "req_seal": ""
                },
                "CH-PROTECT-FAMILY": {
                    "rels": {"CHR-FIC-002": {"trust": 22, "respect": 18, "obligation": 15}, "CHR-FIC-001": {"trust": -8, "suspicion": 15}},
                    "codex": "CDX-M15-FAMILY-TESTIMONY",
                    "delayed": "DELAYED-LOCAL-SHELTER-ALLY",
                    "xp": 80, "siglos": 20, "req_seal": ""
                },
                "CH-INVOKE-SEAL-MEMORY": {
                    "rels": {"CHR-FIC-001": {"trust": 14, "respect": 22, "suspicion": 8}, "CHR-FIC-002": {"trust": 14, "respect": 20, "fear": 5}},
                    "codex": "CDX-M15-SEAL-ECHO-FRAGMENT",
                    "delayed": "DELAYED-SEAL-ECHO-NAMELESS",
                    "xp": 105, "siglos": 30, "req_seal": "SEAL-MEMORY"
                },
            }
        }
        if decision_id not in valid_choices or choice_id not in valid_choices[decision_id]:
            return False, "ERR_UNKNOWN_DECISION_OR_CHOICE", {}

        spec = valid_choices[decision_id][choice_id]
        now = _now()
        with self._lock:
            dup = self._conn.execute("SELECT payload_json FROM m15_decision_ledger WHERE idempotency_key = ?", (idempotency_key,)).fetchone()
            if dup:
                return True, "IDEMPOTENT_REPLAY", json.loads(dup["payload_json"])
            char = self.get_character(char_id)
            if not char:
                return False, "ERR_CHARACTER_NOT_FOUND", {}
            row = self._ensure_m15_row(char_id)
            decisions = json.loads(row["decisions_json"])
            if decision_id in decisions:
                return False, "ERR_DECISION_ALREADY_COMMITTED", {"existing_choice": decisions[decision_id]}

            if spec["req_seal"]:
                m14_sheet = self.get_m14_character_sheet(char_id)
                if not m14_sheet or spec["req_seal"] not in m14_sheet["unlocked_seals"]:
                    return False, "ERR_REQUIRED_SEAL_LOCKED", {"required_seal": spec["req_seal"]}

            decisions[decision_id] = choice_id
            rels = json.loads(row["relationships_json"])
            for cid, deltas in spec["rels"].items():
                cur = rels.get(cid, {"trust": 0, "respect": 0, "suspicion": 0, "fear": 0, "obligation": 0})
                for ax, dv in deltas.items():
                    cur[ax] = max(-100, min(100, int(cur.get(ax, 0)) + int(dv)))
                rels[cid] = cur
            codex = json.loads(row["codex_json"])
            if spec["codex"] not in codex:
                codex.append(spec["codex"])
            delayed = json.loads(row["delayed_json"])
            delayed[spec["delayed"]] = {"status": "PENDING", "trigger_region": "persis"}
            events = json.loads(row["events_json"])
            events.append({"event_id": f"NEV-{decision_id}-{choice_id}", "type": "MAJOR_DECISION", "timestamp": now})
            new_ver = int(row["version"]) + 1

            self._conn.execute(
                """
                UPDATE m15_narrative_state
                SET decisions_json = ?, relationships_json = ?, codex_json = ?, delayed_json = ?, events_json = ?, version = ?, updated_at = ?
                WHERE char_id = ?
                """,
                (
                    json.dumps(decisions, ensure_ascii=False),
                    json.dumps(rels, ensure_ascii=False),
                    json.dumps(codex, ensure_ascii=False),
                    json.dumps(delayed, ensure_ascii=False),
                    json.dumps(events, ensure_ascii=False),
                    new_ver,
                    now,
                    char_id,
                ),
            )
            res = {"decision_id": decision_id, "choice_id": choice_id, "xp_awarded": spec["xp"], "siglos_awarded": spec["siglos"], "version": new_ver}
            self._conn.execute(
                "INSERT INTO m15_decision_ledger (idempotency_key, char_id, decision_id, choice_id, payload_json, created_at) VALUES (?, ?, ?, ?, ?, ?)",
                (idempotency_key, char_id, decision_id, choice_id, json.dumps(res, ensure_ascii=False), now),
            )
            self._conn.commit()

        self.award_combat_reward(char_id, xp_gain=spec["xp"], siglos_gain=spec["siglos"], source_id=decision_id, idempotency_key=f"M15REW-{idempotency_key}", tx_type="M15_DECISION_REWARD")
        res["state"] = self.get_m15_narrative_state(char_id)
        return True, "OK", res

    def sync_m15_offline_narrative(self, char_id: str, client_version: int, offline_decisions: Dict[str, str]) -> Dict[str, Any]:
        imported = []
        conflicts = []
        for dec_id, ch_id in offline_decisions.items():
            ok, code, _ = self.commit_m15_decision(char_id, dec_id, ch_id, f"OFFLINE-M15-{char_id}-{dec_id}")
            if ok and code == "OK":
                imported.append({"decision_id": dec_id, "choice_id": ch_id})
            elif code == "ERR_DECISION_ALREADY_COMMITTED":
                conflicts.append({"decision_id": dec_id, "reason": code})
        st = self.get_m15_narrative_state(char_id)
        return {
            "server_authoritative": True,
            "client_was_stale": client_version < int(st["version"]) if st else False,
            "imported_decisions": imported,
            "conflicts": conflicts,
            "state": st,
        }

    # ---------- M17 Persistent Combat Encounter Claim (SQLite WAL Idempotent) ----------

    def _ensure_m17_table(self) -> None:
        self._conn.execute(
            """
            CREATE TABLE IF NOT EXISTS m17_combat_encounter_claims (
                claim_key TEXT PRIMARY KEY,
                char_id TEXT NOT NULL,
                encounter_id TEXT NOT NULL,
                xp_granted INTEGER NOT NULL,
                siglos_granted INTEGER NOT NULL,
                created_at REAL NOT NULL
            )
            """
        )

    def claim_m17_encounter_reward(
        self,
        char_id: str,
        encounter_id: str,
        idempotency_key: str,
        xp_reward: int,
        siglos_reward: int,
    ) -> Dict[str, Any]:
        claim_key = f"{char_id}:{idempotency_key}"
        now = time.time()
        with self._lock:
            self._ensure_m17_table()
            row = self._conn.execute(
                "SELECT char_id, encounter_id, xp_granted, siglos_granted FROM m17_combat_encounter_claims WHERE claim_key = ?",
                (claim_key,),
            ).fetchone()
            if row:
                return {
                    "status": "IDEMPOTENT_REPLAY",
                    "duplicate_prevented": True,
                    "char_id": row["char_id"],
                    "encounter_id": row["encounter_id"],
                    "xp_granted": int(row["xp_granted"]),
                    "siglos_granted": int(row["siglos_granted"]),
                }
            self._conn.execute(
                "INSERT INTO m17_combat_encounter_claims (claim_key, char_id, encounter_id, xp_granted, siglos_granted, created_at) VALUES (?, ?, ?, ?, ?, ?)",
                (claim_key, char_id, encounter_id, int(xp_reward), int(siglos_reward), now),
            )
            self._conn.commit()

        self.award_combat_reward(
            char_id,
            xp_gain=int(xp_reward),
            siglos_gain=int(siglos_reward),
            source_id=encounter_id,
            idempotency_key=f"M17ENC-{idempotency_key}",
            tx_type="M17_ENCOUNTER_REWARD",
        )
        return {
            "status": "CLAIMED",
            "duplicate_prevented": False,
            "char_id": char_id,
            "encounter_id": encounter_id,
            "xp_granted": int(xp_reward),
            "siglos_granted": int(siglos_reward),
        }

    # ---------- M18 Persistent Exploration, Puzzle & Regional Activity Claims ----------

    def _ensure_m18_table(self) -> None:
        self._conn.execute(
            """
            CREATE TABLE IF NOT EXISTS m18_exploration_claims (
                claim_key TEXT PRIMARY KEY,
                char_id TEXT NOT NULL,
                activity_id TEXT NOT NULL,
                region_key TEXT NOT NULL,
                kind TEXT NOT NULL,
                xp_granted INTEGER NOT NULL,
                siglos_granted INTEGER NOT NULL,
                created_at REAL NOT NULL
            )
            """
        )

    def claim_m18_exploration_reward(
        self,
        char_id: str,
        activity_id: str,
        region_key: str,
        kind: str,
        idempotency_key: str,
        xp_reward: int,
        siglos_reward: int,
    ) -> Dict[str, Any]:
        claim_key = f"{char_id}:{idempotency_key}"
        now = time.time()
        with self._lock:
            self._ensure_m18_table()
            row = self._conn.execute(
                "SELECT char_id, activity_id, region_key, kind, xp_granted, siglos_granted FROM m18_exploration_claims WHERE claim_key = ?",
                (claim_key,),
            ).fetchone()
            if row:
                return {
                    "status": "IDEMPOTENT_REPLAY",
                    "duplicate_prevented": True,
                    "char_id": row["char_id"],
                    "activity_id": row["activity_id"],
                    "region_key": row["region_key"],
                    "kind": row["kind"],
                    "xp_granted": int(row["xp_granted"]),
                    "siglos_granted": int(row["siglos_granted"]),
                }
            self._conn.execute(
                "INSERT INTO m18_exploration_claims (claim_key, char_id, activity_id, region_key, kind, xp_granted, siglos_granted, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
                (claim_key, char_id, activity_id, region_key, kind, int(xp_reward), int(siglos_reward), now),
            )
            self._conn.commit()

        self.award_combat_reward(
            char_id,
            xp_gain=int(xp_reward),
            siglos_gain=int(siglos_reward),
            source_id=activity_id,
            idempotency_key=f"M18EXP-{idempotency_key}",
            tx_type="M18_EXPLORATION_REWARD",
        )
        return {
            "status": "CLAIMED",
            "duplicate_prevented": False,
            "char_id": char_id,
            "activity_id": activity_id,
            "region_key": region_key,
            "kind": kind,
            "xp_granted": int(xp_reward),
            "siglos_granted": int(siglos_reward),
        }

    # ---------- M19 Economy & Supply Contract Integrity ----------

    def _ensure_m19_table(self) -> None:
        self._conn.execute(
            """
            CREATE TABLE IF NOT EXISTS m19_contract_claims (
                claim_id TEXT PRIMARY KEY,
                char_id TEXT NOT NULL,
                contract_id TEXT NOT NULL,
                region_key TEXT NOT NULL,
                method TEXT NOT NULL,
                idempotency_key TEXT UNIQUE NOT NULL,
                siglos_delta INTEGER NOT NULL DEFAULT 0,
                xp_reward INTEGER NOT NULL DEFAULT 0,
                created_at REAL NOT NULL,
                UNIQUE(char_id, contract_id)
            )
            """
        )
        self._conn.commit()

    def fulfill_m19_contract(
        self,
        char_id: str,
        contract_id: str,
        region_key: str,
        method: str,
        idempotency_key: str,
        req_item: str = "",
        req_qty: int = 0,
        siglos_cost: int = 0,
        siglos_reward: int = 0,
        xp_reward: int = 0,
    ) -> Tuple[bool, str, Dict[str, Any]]:
        now = time.time()
        with self._lock:
            self._ensure_m19_table()
            existing_idem = self._conn.execute(
                "SELECT * FROM m19_contract_claims WHERE idempotency_key = ?",
                (idempotency_key,),
            ).fetchone()
            if existing_idem:
                row_char = self._conn.execute("SELECT siglos, xp, inventory_json FROM characters WHERE char_id = ?", (char_id,)).fetchone()
                return True, "IDEMPOTENT_REPLAY", {
                    "contract_id": contract_id,
                    "method": existing_idem["method"],
                    "siglos": int(row_char["siglos"]) if row_char else 0,
                    "xp": int(row_char["xp"]) if row_char else 0,
                    "inventory": json.loads(row_char["inventory_json"]) if row_char else {},
                }

            already = self._conn.execute(
                "SELECT claim_id FROM m19_contract_claims WHERE char_id = ? AND contract_id = ?",
                (char_id, contract_id),
            ).fetchone()
            if already:
                return False, "ERR_CONTRACT_ALREADY_FULFILLED", {}

            char_row = self._conn.execute(
                "SELECT siglos, xp, inventory_json FROM characters WHERE char_id = ?",
                (char_id,),
            ).fetchone()
            if not char_row:
                return False, "ERR_CHAR_NOT_FOUND", {}

            cur_siglos = int(char_row["siglos"])
            cur_xp = int(char_row["xp"])
            inv = json.loads(char_row["inventory_json"] or "{}")

            if method == "DELIVERED" and req_item and req_qty > 0:
                have = int(inv.get(req_item, 0))
                if have < req_qty:
                    return False, "ERR_INSUFFICIENT_ITEMS", {}
                new_q = have - req_qty
                if new_q <= 0:
                    inv.pop(req_item, None)
                else:
                    inv[req_item] = new_q
            elif method == "NEGOTIATED" and siglos_cost > 0:
                if cur_siglos < siglos_cost:
                    return False, "ERR_INSUFFICIENT_SIGLOS", {}
                cur_siglos -= siglos_cost

            bounded_rew = max(0, min(500, int(siglos_reward)))
            bounded_xp = max(0, min(1000, int(xp_reward)))
            new_siglos = min(999999, cur_siglos + bounded_rew)
            new_xp = cur_xp + bounded_xp
            siglos_delta = new_siglos - int(char_row["siglos"])

            claim_id = f"m19c_{secrets.token_hex(6)}"
            self._conn.execute(
                """
                INSERT INTO m19_contract_claims
                (claim_id, char_id, contract_id, region_key, method, idempotency_key, siglos_delta, xp_reward, created_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (claim_id, char_id, contract_id, region_key, method, idempotency_key, siglos_delta, bounded_xp, now),
            )
            self._conn.execute(
                "UPDATE characters SET siglos = ?, xp = ?, inventory_json = ?, updated_at = ? WHERE char_id = ?",
                (new_siglos, new_xp, json.dumps(inv, ensure_ascii=False), now, char_id),
            )
            self._conn.commit()
            return True, "FULFILLED", {
                "claim_id": claim_id,
                "contract_id": contract_id,
                "region_key": region_key,
                "method": method,
                "siglos": new_siglos,
                "xp": new_xp,
                "inventory": inv,
            }
