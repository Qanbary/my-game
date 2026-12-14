"""
Seven Seals Online MMORPG Server — FastAPI & WebSocket Entrypoint
Provides:
- /health & /api/v1/world/status
- Account Auth (/api/v1/auth/register, login, logout)
- Character CRUD & Validated Offline-to-Online Import (/api/v1/characters/import-offline)
- Authoritative Economy Transactions & Auditable Ledger (/api/v1/economy/transaction)
- Guilds Foundation (/api/v1/guilds)
- Real-Time Authoritative World WebSocket (/ws/v1/world)
"""
from __future__ import annotations

import hashlib
import json
import logging
import re
import sqlite3
import time
from collections import defaultdict
from typing import Any, Dict, List, Optional

from fastapi import Depends, FastAPI, Header, HTTPException, Request, WebSocket, WebSocketDisconnect
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

from config import BOOK1_ZONES, CONFIG, SERVER_ITEM_CATALOG
from database import Database, verify_password
from zone_manager import ZoneManager

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s | %(levelname)s | %(name)s | %(message)s",
)
logger = logging.getLogger("seven_seals_server")

if CONFIG.is_ephemeral_secret:
    logger.warning(
        "SSNE_SECRET_KEY is not set; using an ephemeral per-process key (set SSNE_SECRET_KEY in production)."
    )

db = Database(CONFIG.db_path)
zone_manager = ZoneManager(db)

app = FastAPI(
    title="Seven Seals Online MMORPG Server (M7 Foundation)",
    version=CONFIG.server_version,
)
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Simple in-memory sliding-window rate limiter per IP + bucket
_rate_buckets: Dict[str, List[float]] = defaultdict(list)


def _enforce_rate_limit(ip: str, bucket: str, limit_per_min: int) -> None:
    key = f"{bucket}:{ip}"
    now = time.time()
    recent = [t for t in _rate_buckets[key] if now - t < 60.0]
    if len(recent) >= limit_per_min:
        raise HTTPException(
            status_code=429,
            detail={
                "error_code": "ERR_RATE_LIMITED",
                "message_fa": "تعداد درخواست‌ها بیش از حد مجاز است. کمی صبر کنید.",
                "message_en": "Too many requests. Please wait a moment.",
            },
        )
    recent.append(now)
    _rate_buckets[key] = recent


def _http_err(status_code: int, error_code: str, msg_fa: str, msg_en: str) -> HTTPException:
    return HTTPException(
        status_code=status_code,
        detail={"error_code": error_code, "message_fa": msg_fa, "message_en": msg_en},
    )


def _require_auth(authorization: Optional[str] = Header(default=None)) -> Dict[str, Any]:
    if not authorization or not authorization.startswith("Bearer "):
        raise _http_err(401, "ERR_AUTH_REQUIRED", "ابتدا وارد حساب کاربری شوید.", "Authentication required.")
    token = authorization[7:].strip()
    sess = db.verify_session(token)
    if not sess:
        raise _http_err(401, "ERR_SESSION_INVALID", "نشست کاربری منقضی یا نامعتبر است.", "Session expired or invalid.")
    sess["raw_token"] = token
    return sess


# ---------- Pydantic Schemas ----------

class AuthRequest(BaseModel):
    username: str = Field(..., min_length=3, max_length=24)
    password: str = Field(..., min_length=6, max_length=72)


class CharacterCreateRequest(BaseModel):
    name: str = Field(..., min_length=2, max_length=28)
    zone_id: str = Field(default="persis")


class OfflineImportRequest(BaseModel):
    save_payload: Dict[str, Any]
    character_name_override: Optional[str] = None


class EconomyTransactionRequest(BaseModel):
    char_id: str
    idempotency_key: str = Field(..., min_length=6, max_length=80)
    action: str = Field(..., pattern="^(buy|sell)$")
    item_id: str
    qty: int = Field(..., ge=1, le=20)


class GuildCreateRequest(BaseModel):
    char_id: str
    name: str = Field(..., min_length=3, max_length=32)
    tag: str = Field(..., min_length=2, max_length=5)


# ---------- Health & World Status ----------

@app.get("/health")
def health() -> Dict[str, Any]:
    return {
        "status": "ok",
        "service": "seven-seals-online-server",
        "version": CONFIG.server_version,
        "online_players": len(zone_manager.sessions),
        "zones_loaded": len(BOOK1_ZONES),
        "ephemeral_secret": CONFIG.is_ephemeral_secret,
        "server_time": round(time.time(), 3),
    }


@app.get("/api/v1/world/status")
def world_status() -> Dict[str, Any]:
    return zone_manager.get_world_status()


# ---------- Auth ----------

_USERNAME_RE = re.compile(r"^[A-Za-z0-9_\-\u0600-\u06FF]{3,24}$")


@app.post("/api/v1/auth/register")
def register(req: AuthRequest, request: Request) -> Dict[str, Any]:
    ip = request.client.host if request.client else "unknown"
    _enforce_rate_limit(ip, "auth", CONFIG.rate_limit_auth_per_min)

    username = req.username.strip()
    if not _USERNAME_RE.match(username):
        raise _http_err(
            400,
            "ERR_INVALID_USERNAME",
            "نام کاربری باید ۳ تا ۲۴ کاراکتر مجاز باشد.",
            "Username must be 3-24 valid characters.",
        )

    try:
        acc = db.create_account(username, req.password)
    except sqlite3.IntegrityError:
        raise _http_err(
            409,
            "ERR_USERNAME_TAKEN",
            "این نام کاربری قبلاً ثبت شده است.",
            "Username is already taken.",
        )

    token, exp = db.create_session(acc["account_id"])
    db.log_audit("AUTH_REGISTER", {"username": username}, account_id=acc["account_id"], ip_addr=ip)
    return {
        "account_id": acc["account_id"],
        "username": acc["username"],
        "token": token,
        "expires_at": exp,
    }


@app.post("/api/v1/auth/login")
def login(req: AuthRequest, request: Request) -> Dict[str, Any]:
    ip = request.client.host if request.client else "unknown"
    _enforce_rate_limit(ip, "auth", CONFIG.rate_limit_auth_per_min)

    acc = db.get_account_by_username(req.username.strip())
    if not acc or not verify_password(req.password, acc["password_hash"], acc["password_salt"]):
        db.log_audit("AUTH_LOGIN_FAILED", {"username": req.username.strip()}, ip_addr=ip, severity="WARN")
        raise _http_err(
            401,
            "ERR_INVALID_CREDENTIALS",
            "نام کاربری یا رمز عبور اشتباه است.",
            "Invalid username or password.",
        )
    if acc["is_banned"]:
        raise _http_err(403, "ERR_ACCOUNT_BANNED", "این حساب مسدود شده است.", "Account is suspended.")

    token, exp = db.create_session(acc["account_id"])
    db.log_audit("AUTH_LOGIN", {"username": acc["username"]}, account_id=acc["account_id"], ip_addr=ip)
    return {
        "account_id": acc["account_id"],
        "username": acc["username"],
        "token": token,
        "expires_at": exp,
    }


@app.post("/api/v1/auth/logout")
def logout(auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    db.revoke_session(auth["raw_token"])
    return {"status": "logged_out"}


# ---------- Characters & Offline-to-Online Import ----------

@app.get("/api/v1/characters")
def list_characters(auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    return {"characters": db.list_characters(auth["account_id"])}


@app.post("/api/v1/characters")
def create_character(
    req: CharacterCreateRequest,
    request: Request,
    auth: Dict[str, Any] = Depends(_require_auth),
) -> Dict[str, Any]:
    ip = request.client.host if request.client else "unknown"
    _enforce_rate_limit(ip, "api", CONFIG.rate_limit_api_per_min)

    existing = db.list_characters(auth["account_id"])
    if len(existing) >= CONFIG.max_characters_per_account:
        raise _http_err(
            400,
            "ERR_CHAR_LIMIT",
            "سقف تعداد شخصیت‌های این حساب تکمیل شده است.",
            "Character limit reached for this account.",
        )

    char = db.create_character(auth["account_id"], req.name, zone_id=req.zone_id)
    db.log_audit("CHAR_CREATE", {"name": char["name"]}, account_id=auth["account_id"], char_id=char["char_id"], ip_addr=ip)
    return {"character": char}


@app.post("/api/v1/characters/import-offline")
def import_offline_character(
    req: OfflineImportRequest,
    request: Request,
    auth: Dict[str, Any] = Depends(_require_auth),
) -> Dict[str, Any]:
    """
    Explicit, validated, duplicate-protected import of an offline M1-M6 save into an online character.
    Never overwrites local offline saves; sanitizes values against authoritative server bounds.
    """
    ip = request.client.host if request.client else "unknown"
    _enforce_rate_limit(ip, "api", CONFIG.rate_limit_api_per_min)

    existing = db.list_characters(auth["account_id"])
    if len(existing) >= CONFIG.max_characters_per_account:
        raise _http_err(
            400,
            "ERR_CHAR_LIMIT",
            "سقف تعداد شخصیت‌های این حساب تکمیل شده است.",
            "Character limit reached for this account.",
        )

    payload = req.save_payload
    save_ver = int(payload.get("save_version", payload.get("version", 0)))
    if save_ver not in (1, 2, 3):
        raise _http_err(
            400,
            "ERR_INVALID_OFFLINE_SAVE",
            "نسخه فایل ذخیره آفلاین معتبر نیست (نسخه‌های ۱ تا ۳ پشتیبانی می‌شوند).",
            "Unsupported offline save_version (expected 1, 2, or 3).",
        )

    # Compute deterministic fingerprint to prevent importing the exact same offline save twice
    canonical_blob = json.dumps(payload, sort_keys=True, ensure_ascii=False)
    import_hash = hashlib.sha256(f"{auth['account_id']}:{canonical_blob}".encode("utf-8")).hexdigest()

    # Map scene path to canonical Book I zone_id
    scene_path = str(payload.get("current_scene_path", ""))
    zone_id = "persis"
    for z in BOOK1_ZONES:
        if z in scene_path:
            zone_id = z
            break

    # Sanitize inventory to known items and reasonable quantities
    raw_inv = payload.get("inventory") if isinstance(payload.get("inventory"), dict) else {}
    clean_inv: Dict[str, int] = {}
    for k, v in raw_inv.items():
        if isinstance(k, str) and len(k) <= 48:
            try:
                q = max(1, min(50, int(v)))
                clean_inv[k] = q
            except (ValueError, TypeError):
                continue

    char_name = (req.character_name_override or str(payload.get("player_name", "مسافر پارس"))).strip()[:28]
    if len(char_name) < 2:
        char_name = "مسافر پارس"

    sanitized = {
        "level": max(1, min(15, int(payload.get("level", 1)))),
        "xp": max(0, min(10000, int(payload.get("xp", 0)))),
        "max_hp": max(100, min(350, int(payload.get("max_hp", 100)))),
        "hp": max(1, min(350, int(payload.get("hp", 100)))),
        "siglos": max(0, min(1500, int(payload.get("siglos", 25)))),
        "attribute_points": max(0, min(30, int(payload.get("attribute_points", 2)))),
        "skill_points": max(0, min(15, int(payload.get("skill_points", 1)))),
        "attributes": payload.get("attributes") if isinstance(payload.get("attributes"), dict) else None,
        "specialization": str(payload.get("specialization", ""))[:40],
        "inventory": clean_inv,
        "equipped": payload.get("equipped") if isinstance(payload.get("equipped"), dict) else {},
        "faction_rep": payload.get("faction_rep") if isinstance(payload.get("faction_rep"), dict) else {},
        "quests": payload.get("quests") if isinstance(payload.get("quests"), dict) else {},
        "world_state": payload.get("world_state") if isinstance(payload.get("world_state"), dict) else {},
    }

    try:
        char = db.create_character(
            auth["account_id"],
            char_name,
            zone_id=zone_id,
            initial_data=sanitized,
            offline_import_hash=import_hash,
        )
    except sqlite3.IntegrityError:
        raise _http_err(
            409,
            "ERR_DUPLICATE_OFFLINE_IMPORT",
            "این فایل ذخیره آفلاین قبلاً به نسخه آنلاین منتقل شده است.",
            "This offline save has already been imported.",
        )

    db.log_audit(
        "OFFLINE_CHARACTER_IMPORT",
        {"save_version": save_ver, "zone_id": zone_id, "level": char["level"]},
        account_id=auth["account_id"],
        char_id=char["char_id"],
        ip_addr=ip,
    )
    return {
        "character": char,
        "note_fa": "شخصیت با موفقیت به سرور منتقل شد و فایل ذخیره آفلاین شما دست‌نخورده باقی ماند.",
    }


# ---------- Authoritative Economy ----------

@app.post("/api/v1/economy/transaction")
def economy_transaction(
    req: EconomyTransactionRequest,
    request: Request,
    auth: Dict[str, Any] = Depends(_require_auth),
) -> Dict[str, Any]:
    ip = request.client.host if request.client else "unknown"
    _enforce_rate_limit(ip, "api", CONFIG.rate_limit_api_per_min)

    char = db.get_character(req.char_id)
    if not char or char["account_id"] != auth["account_id"]:
        raise _http_err(404, "ERR_CHARACTER_NOT_FOUND", "شخصیت یافت نشد.", "Character not found.")

    item = SERVER_ITEM_CATALOG.get(req.item_id)
    if not item:
        raise _http_err(400, "ERR_UNKNOWN_ITEM", "کالای انتخاب‌شده در فهرست معتبر سرور نیست.", "Unknown item_id.")

    zone_mod = BOOK1_ZONES.get(char["zone_id"], BOOK1_ZONES["persis"])["price_mod"]
    if req.action == "buy":
        unit_price = max(1, int(round(item["buy"] * zone_mod)))
        delta_siglos = -(unit_price * req.qty)
        qty_delta = req.qty
        tx_type = "MERCHANT_BUY"
    else:
        unit_price = max(1, int(round(item["sell"] * zone_mod)))
        delta_siglos = unit_price * req.qty
        qty_delta = -req.qty
        tx_type = "MERCHANT_SELL"

    ok, code, result = db.apply_economy_transaction(
        char_id=req.char_id,
        idempotency_key=req.idempotency_key,
        tx_type=tx_type,
        delta_siglos=delta_siglos,
        item_id=req.item_id,
        qty_delta=qty_delta,
        details={"zone_id": char["zone_id"], "unit_price": unit_price},
    )
    if not ok:
        msg_map = {
            "ERR_INSUFFICIENT_SIGLOS": ("سکه سیگلوس کافی نیست.", "Insufficient siglos."),
            "ERR_INSUFFICIENT_ITEM": ("تعداد این کالا در توشه کافی نیست.", "Insufficient item quantity."),
        }
        fa, en = msg_map.get(code, ("خطا در تراکنش اقتصادی.", "Economy transaction failed."))
        raise _http_err(400, code, fa, en)

    return {"status": code, **result}


@app.get("/api/v1/economy/ledger/{char_id}")
def economy_ledger(char_id: str, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    char = db.get_character(char_id)
    if not char or char["account_id"] != auth["account_id"]:
        raise _http_err(404, "ERR_CHARACTER_NOT_FOUND", "شخصیت یافت نشد.", "Character not found.")
    return {"char_id": char_id, "ledger": db.get_ledger(char_id)}


# ---------- Guilds Foundation ----------

@app.post("/api/v1/guilds")
def create_guild_foundation(
    req: GuildCreateRequest,
    auth: Dict[str, Any] = Depends(_require_auth),
) -> Dict[str, Any]:
    char = db.get_character(req.char_id)
    if not char or char["account_id"] != auth["account_id"]:
        raise _http_err(404, "ERR_CHARACTER_NOT_FOUND", "شخصیت یافت نشد.", "Character not found.")
    try:
        guild = db.create_guild_foundation(req.name, req.tag, req.char_id)
    except sqlite3.IntegrityError:
        raise _http_err(409, "ERR_GUILD_EXISTS", "نام یا برچسب انجمن تکراری است.", "Guild name or tag already exists.")
    return {"guild": guild}


# ---------- Real-Time Authoritative World WebSocket ----------

@app.websocket("/ws/v1/world")
async def world_websocket(websocket: WebSocket, token: str = "", character_id: str = "") -> None:
    sess = db.verify_session(token)
    if not sess:
        await websocket.close(code=4401, reason="Invalid or expired token")
        return

    char = db.get_character(character_id)
    if not char or char["account_id"] != sess["account_id"]:
        await websocket.close(code=4404, reason="Character not found or unauthorized")
        return

    await websocket.accept()
    player_session = await zone_manager.connect_player(char, websocket)
    db.log_audit(
        "WS_CONNECT",
        {"zone_id": player_session.zone_id},
        account_id=sess["account_id"],
        char_id=char["char_id"],
    )

    try:
        while True:
            raw = await websocket.receive_json()
            if isinstance(raw, dict):
                await zone_manager.handle_message(player_session, raw)
    except WebSocketDisconnect:
        pass
    except Exception as exc:
        logger.warning("WS session error for %s: %s", char["char_id"], exc)
    finally:
        await zone_manager.disconnect_player(char["char_id"])
        db.log_audit(
            "WS_DISCONNECT",
            {"zone_id": player_session.zone_id, "x": round(player_session.x, 1), "y": round(player_session.y, 1)},
            account_id=sess["account_id"],
            char_id=char["char_id"],
        )
