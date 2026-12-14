"""
Seven Seals Online MMORPG Server — Persistence Layer (SQLite WAL, PostgreSQL-ready schema)
Handles:
- Salted scrypt password hashing & HMAC session tokens
- Accounts, Sessions, Characters (with anti-duplicate offline import hash)
- Auditable Economy Transaction Ledger (with idempotency keys)
- Parties, Guilds (foundation), and Security Audit Logs
- Online SQLite backup utility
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

from config import BOOK1_ZONES, CONFIG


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


class Database:
    def __init__(self, db_path: str) -> None:
        self.db_path = db_path
        parent = os.path.dirname(os.path.abspath(db_path))
        if parent:
            os.makedirs(parent, exist_ok=True)
        self._lock = threading.RLock()
        self._conn = sqlite3.connect(db_path, check_same_thread=False)
        self._conn.row_factory = sqlite3.Row
        self._init_schema()

    def _init_schema(self) -> None:
        with self._lock:
            cur = self._conn.cursor()
            cur.execute("PRAGMA journal_mode=WAL;")
            cur.execute("PRAGMA synchronous=NORMAL;")
            cur.execute("PRAGMA foreign_keys=ON;")
            cur.executescript(
                """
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
                    FOREIGN KEY (guild_id) REFERENCES guilds(guild_id) ON DELETE CASCADE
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
                CREATE INDEX IF NOT EXISTS idx_audit_time ON audit_logs(created_at);
                """
            )
            self._conn.commit()

    def close(self) -> None:
        with self._lock:
            self._conn.close()

    def backup_to(self, dest_path: str) -> str:
        os.makedirs(os.path.dirname(os.path.abspath(dest_path)), exist_ok=True)
        with self._lock:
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
            self._conn.execute(
                "UPDATE accounts SET last_login_at = ? WHERE account_id = ?",
                (now, account_id),
            )
            self._conn.execute(
                """
                INSERT INTO sessions (token_hash, account_id, created_at, expires_at, revoked)
                VALUES (?, ?, ?, ?, 0)
                """,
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
            self._conn.execute(
                "UPDATE sessions SET revoked = 1 WHERE token_hash = ?", (t_hash,)
            )
            self._conn.commit()

    # ---------- Characters & Offline Import ----------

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
            row = self._conn.execute(
                "SELECT * FROM characters WHERE char_id = ?", (char_id,)
            ).fetchone()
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
        attributes = data.get("attributes") or {
            "strength": 5,
            "agility": 5,
            "endurance": 5,
            "insight": 5,
        }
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
                    world_state_json, zone_id, pos_x, pos_y, offline_import_hash,
                    created_at, updated_at
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    char_id,
                    account_id,
                    name.strip(),
                    level,
                    xp,
                    hp,
                    max_hp,
                    siglos,
                    attr_pts,
                    skill_pts,
                    json.dumps(attributes, ensure_ascii=False),
                    specialization,
                    json.dumps(inventory, ensure_ascii=False),
                    json.dumps(equipped, ensure_ascii=False),
                    json.dumps(faction_rep, ensure_ascii=False),
                    json.dumps(quests, ensure_ascii=False),
                    json.dumps(world_state, ensure_ascii=False),
                    zone_id,
                    pos_x,
                    pos_y,
                    offline_import_hash,
                    now,
                    now,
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

    def award_combat_reward(
        self,
        char_id: str,
        xp_gain: int,
        siglos_gain: int,
        enemy_id: str,
        idempotency_key: str,
    ) -> Optional[Dict[str, Any]]:
        with self._lock:
            existing = self._conn.execute(
                "SELECT tx_id FROM transaction_ledger WHERE idempotency_key = ?",
                (idempotency_key,),
            ).fetchone()
            if existing:
                return self.get_character(char_id)

            row = self._conn.execute(
                "SELECT level, xp, max_hp, hp, siglos, attribute_points, skill_points FROM characters WHERE char_id = ?",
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

            # Authoritative level-up check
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
                    attribute_points = ?, skill_points = ?, updated_at = ?
                WHERE char_id = ?
                """,
                (level, xp, max_hp, hp, siglos, attr_pts, skill_pts, now, char_id),
            )
            self._conn.execute(
                """
                INSERT INTO transaction_ledger (
                    tx_id, idempotency_key, char_id, tx_type, delta_siglos,
                    item_id, qty, balance_after, details_json, created_at
                )
                VALUES (?, ?, ?, 'COMBAT_REWARD', ?, NULL, 0, ?, ?, ?)
                """,
                (
                    f"TX-{uuid.uuid4().hex[:12].upper()}",
                    idempotency_key,
                    char_id,
                    siglos_gain,
                    siglos,
                    json.dumps({"enemy_id": enemy_id, "xp_gain": xp_gain, "leveled_up": leveled_up}),
                    now,
                ),
            )
            self._conn.commit()
            return self.get_character(char_id)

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
            # Idempotency check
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
                    tx_id,
                    idempotency_key,
                    char_id,
                    tx_type,
                    delta_siglos,
                    item_id,
                    qty_delta,
                    new_siglos,
                    json.dumps(details, ensure_ascii=False),
                    now,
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

    # ---------- Parties & Guilds (Foundation) ----------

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
            party = self._conn.execute(
                "SELECT * FROM parties WHERE party_id = ?", (party_id,)
            ).fetchone()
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
            row = self._conn.execute(
                "SELECT party_id FROM party_members WHERE char_id = ?", (char_id,)
            ).fetchone()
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
            p = self._conn.execute(
                "SELECT * FROM parties WHERE party_id = ?", (party_id,)
            ).fetchone()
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
            row = self._conn.execute(
                "SELECT party_id FROM party_members WHERE char_id = ?", (char_id,)
            ).fetchone()
            if not row:
                return None
            return self.get_party(row["party_id"])

    def create_guild_foundation(self, name: str, tag: str, leader_char_id: str) -> Dict[str, Any]:
        guild_id = f"GLD-{uuid.uuid4().hex[:8].upper()}"
        now = _now()
        with self._lock:
            self._conn.execute(
                "INSERT INTO guilds (guild_id, name, tag, leader_char_id, created_at) VALUES (?, ?, ?, ?, ?)",
                (guild_id, name.strip(), tag.strip().upper(), leader_char_id, now),
            )
            self._conn.execute(
                "INSERT INTO guild_members (guild_id, char_id, role, joined_at) VALUES (?, ?, 'leader', ?)",
                (guild_id, leader_char_id, now),
            )
            self._conn.commit()
        return {
            "guild_id": guild_id,
            "name": name.strip(),
            "tag": tag.strip().upper(),
            "leader_char_id": leader_char_id,
            "status": "foundation",
        }
