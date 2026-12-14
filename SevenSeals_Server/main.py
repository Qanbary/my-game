"""
Seven Seals Online MMORPG Server — FastAPI & WebSocket Entrypoint (M8)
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

from config import BOOK1_ZONES, CONFIG, SERVER_ITEM_CATALOG, SHARED_WORLD_EVENTS
from database import Database, canonical_pm_key, verify_password
from zone_manager import ZoneManager

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s | %(levelname)s | %(name)s | %(message)s",
)
logger = logging.getLogger("seven_seals_server")

if CONFIG.is_ephemeral_secret:
    logger.warning("SSNE_SECRET_KEY is not set; using an ephemeral per-process key.")

db = Database(CONFIG.db_path)
zone_manager = ZoneManager(db)

app = FastAPI(
    title="Seven Seals Online MMORPG Server (M8 Persistent World)",
    version=CONFIG.server_version,
)
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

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
                "message_en": "Too many requests.",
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


def _require_owned_char(char_id: str, account_id: str) -> Dict[str, Any]:
    char = db.get_character(char_id)
    if not char or char["account_id"] != account_id:
        raise _http_err(404, "ERR_CHARACTER_NOT_FOUND", "شخصیت یافت نشد یا متعلق به این حساب نیست.", "Character not found.")
    return char


# ---------- Schemas ----------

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


class GuildInviteRequest(BaseModel):
    char_id: str
    target_char_id: str


class GuildInviteRespondRequest(BaseModel):
    char_id: str
    accept: bool


class GuildRoleRequest(BaseModel):
    char_id: str
    target_char_id: str
    new_role: str = Field(..., pattern="^(officer|member)$")


class GuildMemberActionRequest(BaseModel):
    char_id: str
    target_char_id: str


class GuildDissolveRequest(BaseModel):
    char_id: str


class WorldEventStartRequest(BaseModel):
    char_id: str
    event_id: str


class WorldEventContributeRequest(BaseModel):
    char_id: str
    amount: int = Field(default=25, ge=1, le=60)


class WorldEventClaimRequest(BaseModel):
    char_id: str


# ---------- Health & World ----------

@app.get("/health")
def health() -> Dict[str, Any]:
    return {
        "status": "ok",
        "service": "seven-seals-online-server",
        "version": CONFIG.server_version,
        "schema_version": db.SCHEMA_VERSION,
        "db_integrity_ok": db.verify_integrity(),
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
        raise _http_err(400, "ERR_INVALID_USERNAME", "نام کاربری باید ۳ تا ۲۴ کاراکتر مجاز باشد.", "Invalid username.")
    try:
        acc = db.create_account(username, req.password)
    except sqlite3.IntegrityError:
        raise _http_err(409, "ERR_USERNAME_TAKEN", "این نام کاربری قبلاً ثبت شده است.", "Username taken.")
    token, exp = db.create_session(acc["account_id"])
    db.log_audit("AUTH_REGISTER", {"username": username}, account_id=acc["account_id"], ip_addr=ip)
    return {"account_id": acc["account_id"], "username": acc["username"], "token": token, "expires_at": exp}


@app.post("/api/v1/auth/login")
def login(req: AuthRequest, request: Request) -> Dict[str, Any]:
    ip = request.client.host if request.client else "unknown"
    _enforce_rate_limit(ip, "auth", CONFIG.rate_limit_auth_per_min)
    acc = db.get_account_by_username(req.username.strip())
    if not acc or not verify_password(req.password, acc["password_hash"], acc["password_salt"]):
        db.log_audit("AUTH_LOGIN_FAILED", {"username": req.username.strip()}, ip_addr=ip, severity="WARN")
        raise _http_err(401, "ERR_INVALID_CREDENTIALS", "نام کاربری یا رمز عبور اشتباه است.", "Invalid credentials.")
    if acc["is_banned"]:
        raise _http_err(403, "ERR_ACCOUNT_BANNED", "این حساب مسدود شده است.", "Account banned.")
    token, exp = db.create_session(acc["account_id"])
    db.log_audit("AUTH_LOGIN", {"username": acc["username"]}, account_id=acc["account_id"], ip_addr=ip)
    return {"account_id": acc["account_id"], "username": acc["username"], "token": token, "expires_at": exp}


@app.post("/api/v1/auth/logout")
def logout(auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    db.revoke_session(auth["raw_token"])
    return {"status": "logged_out"}


# ---------- Characters & Offline Import ----------

@app.get("/api/v1/characters")
def list_characters(auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    return {"characters": db.list_characters(auth["account_id"])}


@app.post("/api/v1/characters")
def create_character(req: CharacterCreateRequest, request: Request, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    ip = request.client.host if request.client else "unknown"
    _enforce_rate_limit(ip, "api", CONFIG.rate_limit_api_per_min)
    if len(db.list_characters(auth["account_id"])) >= CONFIG.max_characters_per_account:
        raise _http_err(400, "ERR_CHAR_LIMIT", "سقف تعداد شخصیت‌های این حساب تکمیل شده است.", "Character limit reached.")
    char = db.create_character(auth["account_id"], req.name, zone_id=req.zone_id)
    return {"character": char}


@app.post("/api/v1/characters/import-offline")
def import_offline_character(req: OfflineImportRequest, request: Request, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    ip = request.client.host if request.client else "unknown"
    _enforce_rate_limit(ip, "api", CONFIG.rate_limit_api_per_min)
    if len(db.list_characters(auth["account_id"])) >= CONFIG.max_characters_per_account:
        raise _http_err(400, "ERR_CHAR_LIMIT", "سقف تعداد شخصیت‌های این حساب تکمیل شده است.", "Character limit reached.")
    payload = req.save_payload
    save_ver = int(payload.get("save_version", payload.get("version", 0)))
    if save_ver not in (1, 2, 3):
        raise _http_err(400, "ERR_INVALID_OFFLINE_SAVE", "نسخه فایل ذخیره آفلاین معتبر نیست.", "Unsupported save_version.")
    canonical_blob = json.dumps(payload, sort_keys=True, ensure_ascii=False)
    import_hash = hashlib.sha256(f"{auth['account_id']}:{canonical_blob}".encode("utf-8")).hexdigest()
    scene_path = str(payload.get("current_scene_path", ""))
    zone_id = "persis"
    for z in BOOK1_ZONES:
        if z in scene_path:
            zone_id = z
            break
    raw_inv = payload.get("inventory") if isinstance(payload.get("inventory"), dict) else {}
    clean_inv: Dict[str, int] = {}
    for k, v in raw_inv.items():
        if isinstance(k, str) and len(k) <= 48:
            try:
                clean_inv[k] = max(1, min(50, int(v)))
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
        char = db.create_character(auth["account_id"], char_name, zone_id=zone_id, initial_data=sanitized, offline_import_hash=import_hash)
    except sqlite3.IntegrityError:
        raise _http_err(409, "ERR_DUPLICATE_OFFLINE_IMPORT", "این فایل ذخیره آفلاین قبلاً منتقل شده است.", "Duplicate offline import.")
    return {"character": char, "note_fa": "شخصیت با موفقیت منتقل شد و ذخیره آفلاین شما دست‌نخورده باقی ماند."}


# ---------- Economy ----------

@app.post("/api/v1/economy/transaction")
def economy_transaction(req: EconomyTransactionRequest, request: Request, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    ip = request.client.host if request.client else "unknown"
    _enforce_rate_limit(ip, "api", CONFIG.rate_limit_api_per_min)
    char = _require_owned_char(req.char_id, auth["account_id"])
    item = SERVER_ITEM_CATALOG.get(req.item_id)
    if not item:
        raise _http_err(400, "ERR_UNKNOWN_ITEM", "کالا در فهرست معتبر سرور نیست.", "Unknown item_id.")
    zone_mod = BOOK1_ZONES.get(char["zone_id"], BOOK1_ZONES["persis"])["price_mod"]
    if req.action == "buy":
        unit_price = max(1, int(round(item["buy"] * zone_mod)))
        delta_siglos, qty_delta, tx_type = -(unit_price * req.qty), req.qty, "MERCHANT_BUY"
    else:
        unit_price = max(1, int(round(item["sell"] * zone_mod)))
        delta_siglos, qty_delta, tx_type = unit_price * req.qty, -req.qty, "MERCHANT_SELL"
    ok, code, result = db.apply_economy_transaction(
        req.char_id, req.idempotency_key, tx_type, delta_siglos, req.item_id, qty_delta,
        {"zone_id": char["zone_id"], "unit_price": unit_price},
    )
    if not ok:
        raise _http_err(400, code, "خطا در تراکنش اقتصادی (موجودی یا ظرفیت ناکافی).", code)
    return {"status": code, **result}


@app.get("/api/v1/economy/ledger/{char_id}")
def economy_ledger(char_id: str, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    _require_owned_char(char_id, auth["account_id"])
    return {"char_id": char_id, "ledger": db.get_ledger(char_id)}


# ---------- Full M8 Guild API ----------

@app.post("/api/v1/guilds")
def create_guild(req: GuildCreateRequest, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    _require_owned_char(req.char_id, auth["account_id"])
    ok, code, guild = db.create_guild(req.name, req.tag, req.char_id)
    if not ok:
        status = 409 if code in ("ERR_GUILD_EXISTS", "ERR_ALREADY_IN_GUILD") else 400
        raise _http_err(status, code, "ساخت انجمن ممکن نشد (نام تکراری یا عضویت فعلی).", code)
    return {"guild": guild}


@app.get("/api/v1/guilds/me/{char_id}")
def get_my_guild(char_id: str, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    _require_owned_char(char_id, auth["account_id"])
    return {
        "guild": db.get_guild_for_character(char_id, online_char_ids=zone_manager.online_char_ids()),
        "pending_invites": db.list_pending_guild_invites(char_id),
    }


@app.post("/api/v1/guilds/{guild_id}/invite")
def invite_guild_member(guild_id: str, req: GuildInviteRequest, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    _require_owned_char(req.char_id, auth["account_id"])
    ok, code, res = db.invite_to_guild(guild_id, req.char_id, req.target_char_id)
    if not ok:
        status = 403 if code == "ERR_GUILD_PERMISSION_DENIED" else 400
        raise _http_err(status, code, "ارسال دعوت‌نامه انجمن ممکن نشد.", code)
    return {"invite": res}


@app.post("/api/v1/guilds/invites/{invite_id}/respond")
def respond_guild_invite(invite_id: str, req: GuildInviteRespondRequest, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    _require_owned_char(req.char_id, auth["account_id"])
    ok, code, res = db.respond_guild_invite(invite_id, req.char_id, req.accept)
    if not ok:
        raise _http_err(400, code, "پاسخ به دعوت‌نامه انجمن معتبر نیست.", code)
    return {"status": code, "result": res}


@app.post("/api/v1/guilds/{guild_id}/role")
def set_guild_role(guild_id: str, req: GuildRoleRequest, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    _require_owned_char(req.char_id, auth["account_id"])
    ok, code, guild = db.set_guild_member_role(guild_id, req.char_id, req.target_char_id, req.new_role)
    if not ok:
        status = 403 if code == "ERR_GUILD_LEADER_ONLY" else 400
        raise _http_err(status, code, "تغییر نقش عضو انجمن مجاز نیست.", code)
    return {"guild": guild}


@app.post("/api/v1/guilds/{guild_id}/remove")
def remove_guild_member(guild_id: str, req: GuildMemberActionRequest, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    _require_owned_char(req.char_id, auth["account_id"])
    ok, code, guild = db.remove_guild_member(guild_id, req.char_id, req.target_char_id)
    if not ok:
        status = 403 if "PERMISSION" in code or "LEADER" in code else 400
        raise _http_err(status, code, "حذف یا خروج عضو از انجمن مجاز نیست.", code)
    return {"guild": guild}


@app.post("/api/v1/guilds/{guild_id}/transfer-leadership")
def transfer_guild_leadership(guild_id: str, req: GuildMemberActionRequest, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    _require_owned_char(req.char_id, auth["account_id"])
    ok, code, guild = db.transfer_guild_leadership(guild_id, req.char_id, req.target_char_id)
    if not ok:
        status = 403 if code == "ERR_GUILD_LEADER_ONLY" else 400
        raise _http_err(status, code, "انتقال رهبری انجمن مجاز نیست.", code)
    return {"guild": guild}


@app.post("/api/v1/guilds/{guild_id}/dissolve")
def dissolve_guild(guild_id: str, req: GuildDissolveRequest, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    _require_owned_char(req.char_id, auth["account_id"])
    ok, code = db.dissolve_guild(guild_id, req.char_id)
    if not ok:
        raise _http_err(403, code, "فقط رهبر انجمن می‌تواند انجمن را منحل کند.", code)
    return {"status": "dissolved", "guild_id": guild_id}


# ---------- Chat History (Authorized) ----------

@app.get("/api/v1/chat/history")
def chat_history(
    char_id: str,
    channel_type: str,
    channel_key: str = "",
    peer_char_id: str = "",
    auth: Dict[str, Any] = Depends(_require_auth),
) -> Dict[str, Any]:
    char = _require_owned_char(char_id, auth["account_id"])
    ct = channel_type.strip().lower()
    if ct == "region":
        key = channel_key or char["zone_id"]
    elif ct == "party":
        party = db.get_party_for_character(char_id)
        if not party or (channel_key and party["party_id"] != channel_key):
            raise _http_err(403, "ERR_CHAT_UNAUTHORIZED", "دسترسی به تاریخچه چت این گروه مجاز نیست.", "Unauthorized party chat.")
        key = party["party_id"]
    elif ct == "guild":
        guild = db.get_guild_for_character(char_id)
        if not guild or (channel_key and guild["guild_id"] != channel_key):
            raise _http_err(403, "ERR_CHAT_UNAUTHORIZED", "دسترسی به تاریخچه چت این انجمن مجاز نیست.", "Unauthorized guild chat.")
        key = guild["guild_id"]
    elif ct == "private":
        if not peer_char_id:
            raise _http_err(400, "ERR_PEER_REQUIRED", "شناسه مخاطب خصوصی لازم است.", "peer_char_id required.")
        key = canonical_pm_key(char_id, peer_char_id)
    else:
        raise _http_err(400, "ERR_INVALID_CHANNEL", "کانال نامعتبر است.", "Invalid channel.")
    return {"channel_type": ct, "channel_key": key, "messages": db.get_chat_history(ct, key, limit=30)}


# ---------- Shared World Events REST ----------

@app.get("/api/v1/events")
def list_events(zone_id: Optional[str] = None) -> Dict[str, Any]:
    return {
        "catalog": list(SHARED_WORLD_EVENTS.values()),
        "active": db.list_active_events(zone_id),
        "region_states": db.list_region_states(),
    }


@app.post("/api/v1/events/start")
def start_event(req: WorldEventStartRequest, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    char = _require_owned_char(req.char_id, auth["account_id"])
    cfg = SHARED_WORLD_EVENTS.get(req.event_id)
    if not cfg or cfg["zone_id"] != char["zone_id"]:
        raise _http_err(400, "ERR_EVENT_WRONG_ZONE", "برای شروع رویداد باید در منطقه مربوطه باشید.", "Wrong zone for event.")
    return {"event": db.get_or_start_active_event(req.event_id)}


@app.post("/api/v1/events/{instance_id}/contribute")
def contribute_event(instance_id: str, req: WorldEventContributeRequest, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    _require_owned_char(req.char_id, auth["account_id"])
    ok, code, res = db.contribute_world_event(instance_id, req.char_id, req.amount)
    if not ok:
        raise _http_err(400, code, "ثبت مشارکت در رویداد ممکن نشد.", code)
    return {"status": code, **res}


@app.post("/api/v1/events/{instance_id}/claim")
def claim_event(instance_id: str, req: WorldEventClaimRequest, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    _require_owned_char(req.char_id, auth["account_id"])
    ok, code, res = db.claim_world_event_reward(instance_id, req.char_id)
    if not ok:
        status = 409 if code == "ERR_EVENT_REWARD_ALREADY_CLAIMED" else 400
        raise _http_err(status, code, "پاداش رویداد قبلاً دریافت شده یا قابل دریافت نیست.", code)
    return {"status": code, **res}


# ---------- Real-Time WebSocket ----------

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
    db.log_audit("WS_CONNECT", {"zone_id": player_session.zone_id}, account_id=sess["account_id"], char_id=char["char_id"])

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


# ---------- M13 Living World Intelligence & Authoritative Simulation ----------

class M13TickRequest(BaseModel):
    steps: int = Field(default=1, ge=1, le=12)


class M13ScenarioResolveRequest(BaseModel):
    char_id: str
    event_id: str
    idempotency_key: str = Field(min_length=4, max_length=120)


class M13OfflineSyncRequest(BaseModel):
    char_id: str
    client_snapshot_version: int = Field(default=1, ge=0)
    resolved_scenarios: List[str] = Field(default_factory=list)


@app.get("/api/v1/m13/world-snapshot")
def get_m13_world_snapshot() -> Dict[str, Any]:
    return {"status": "OK", "snapshot": db.get_m13_world_snapshot()}


@app.post("/api/v1/m13/tick")
def post_m13_world_tick(req: M13TickRequest, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    snap = db.advance_m13_world_tick(steps=req.steps)
    db.log_audit("M13_WORLD_TICK", {"steps": req.steps, "snapshot_version": snap["snapshot_version"]}, account_id=auth["account_id"])
    return {"status": "OK", "snapshot": snap}


@app.post("/api/v1/m13/scenarios/resolve")
def post_m13_resolve_scenario(req: M13ScenarioResolveRequest, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    _require_owned_char(req.char_id, auth["account_id"])
    ok, code, res = db.resolve_m13_scenario(req.char_id, req.event_id, req.idempotency_key)
    if not ok:
        status = 409 if code == "ERR_DUPLICATE_IDEMPOTENCY_KEY" else 400
        raise _http_err(status, code, "رویداد تکراری یا نامعتبر است.", code)
    return {"status": code, **res}


@app.post("/api/v1/m13/sync-offline")
def post_m13_sync_offline(req: M13OfflineSyncRequest, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    _require_owned_char(req.char_id, auth["account_id"])
    res = db.sync_m13_offline_snapshot(req.char_id, req.client_snapshot_version, req.resolved_scenarios)
    return {"status": "OK", **res}


# ---------- M14 Authoritative RPG Character, Improvement, Respec & Seven Seals ----------

class M14ImproveEquipmentRequest(BaseModel):
    char_id: str
    item_id: str
    idempotency_key: str = Field(min_length=4, max_length=120)


class M14RespecRequest(BaseModel):
    char_id: str
    idempotency_key: str = Field(min_length=4, max_length=120)


class M14UnlockSealRequest(BaseModel):
    char_id: str
    seal_id: str
    idempotency_key: str = Field(min_length=4, max_length=120)


@app.get("/api/v1/m14/character-sheet/{char_id}")
def get_m14_character_sheet(char_id: str, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    _require_owned_char(char_id, auth["account_id"])
    sheet = db.get_m14_character_sheet(char_id)
    if not sheet:
        raise _http_err(404, "ERR_CHARACTER_NOT_FOUND", "شخصیت یافت نشد.")
    return {"status": "OK", "sheet": sheet}


@app.post("/api/v1/m14/improve-equipment")
def post_m14_improve_equipment(req: M14ImproveEquipmentRequest, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    _require_owned_char(req.char_id, auth["account_id"])
    ok, code, res = db.improve_m14_equipment(req.char_id, req.item_id, req.idempotency_key)
    if not ok:
        raise _http_err(400, code, "تقویت تجهیز مجاز نیست یا منابع کافی نیست.", code)
    return {"status": code, **res}


@app.post("/api/v1/m14/respec")
def post_m14_respec(req: M14RespecRequest, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    _require_owned_char(req.char_id, auth["account_id"])
    ok, code, res = db.respec_m14_character(req.char_id, req.idempotency_key)
    if not ok:
        raise _http_err(400, code, "بازآرایی شخصیت ممکن نشد.", code)
    return {"status": code, **res}


@app.post("/api/v1/m14/seals/unlock")
def post_m14_unlock_seal(req: M14UnlockSealRequest, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    _require_owned_char(req.char_id, auth["account_id"])
    ok, code, res = db.unlock_m14_seal(req.char_id, req.seal_id, req.idempotency_key)
    if not ok:
        raise _http_err(400, code, "بیدارسازی مُهر مجاز نیست.", code)
    return {"status": code, **res}


# ---------- M15 Authoritative Narrative Intelligence, Decisions & Offline Sync ----------

class M15DecisionCommitRequest(BaseModel):
    char_id: str
    decision_id: str
    choice_id: str
    idempotency_key: str = Field(min_length=4, max_length=120)


class M15OfflineSyncRequest(BaseModel):
    char_id: str
    client_version: int = Field(default=1, ge=0)
    offline_decisions: Dict[str, str] = Field(default_factory=dict)


@app.get("/api/v1/m15/narrative-state/{char_id}")
def get_m15_narrative_state(char_id: str, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    _require_owned_char(char_id, auth["account_id"])
    st = db.get_m15_narrative_state(char_id)
    if not st:
        raise _http_err(404, "ERR_CHARACTER_NOT_FOUND", "شخصیت یافت نشد.")
    return {"status": "OK", "state": st}


@app.post("/api/v1/m15/decisions/commit")
def post_m15_commit_decision(req: M15DecisionCommitRequest, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    _require_owned_char(req.char_id, auth["account_id"])
    ok, code, res = db.commit_m15_decision(req.char_id, req.decision_id, req.choice_id, req.idempotency_key)
    if not ok:
        status = 409 if code == "ERR_DECISION_ALREADY_COMMITTED" else 400
        raise _http_err(status, code, "ثبت تصمیم ممکن نشد یا پیش‌تر ثبت شده است.", code)
    return {"status": code, **res}


@app.post("/api/v1/m15/sync-offline")
def post_m15_sync_offline(req: M15OfflineSyncRequest, auth: Dict[str, Any] = Depends(_require_auth)) -> Dict[str, Any]:
    _require_owned_char(req.char_id, auth["account_id"])
    res = db.sync_m15_offline_narrative(req.char_id, req.client_version, req.offline_decisions)
    return {"status": "OK", **res}



# ---------- M17 Authoritative Combat Validation & Encounter Reward Consistency ----------

_M17_ACTION_RULES: Dict[str, Dict[str, Any]] = {
    "melee": {"min_stamina": 15.0, "max_damage_cap": 180},
    "heavy": {"min_stamina": 26.0, "max_damage_cap": 320},
    "ranged": {"min_stamina": 14.0, "max_damage_cap": 170},
    "parry_riposte": {"min_stamina": 15.0, "max_damage_cap": 420},
    "seal": {"min_focus": 20.0, "max_damage_cap": 360},
}

class M17CombatActionRequest(BaseModel):
    char_id: str
    action_type: str = Field(..., pattern="^(melee|heavy|ranged|parry_riposte|seal)$")
    reported_damage: int = Field(..., ge=0, le=1000)
    stamina_available: float = Field(..., ge=0.0, le=500.0)
    focus_available: float = Field(default=100.0, ge=0.0, le=500.0)
    status_applied: Optional[str] = None
    seal_id: Optional[str] = None


class M17EncounterClaimRequest(BaseModel):
    char_id: str
    encounter_id: str = Field(..., min_length=3, max_length=64)
    idempotency_key: str = Field(..., min_length=4, max_length=120)
    xp_reward: int = Field(..., ge=0, le=1500)
    siglos_reward: int = Field(..., ge=0, le=1000)


@app.post("/api/v1/m17/combat/validate-action")
def post_m17_validate_combat_action(
    req: M17CombatActionRequest, auth: Dict[str, Any] = Depends(_require_auth)
) -> Dict[str, Any]:
    _require_owned_char(req.char_id, auth["account_id"])
    rule = _M17_ACTION_RULES[req.action_type]
    if "min_stamina" in rule and req.stamina_available < float(rule["min_stamina"]):
        raise _http_err(400, "ERR_INSUFFICIENT_STAMINA", "استقامت برای این کنش نبرد کافی نیست.", "Insufficient stamina.")
    if "min_focus" in rule and req.focus_available < float(rule["min_focus"]):
        raise _http_err(400, "ERR_INSUFFICIENT_FOCUS", "تمرکز برای اجرای این مُهر کافی نیست.", "Insufficient focus.")
    valid_statuses = {None, "", "BLEED", "POISON", "BURN", "STAGGERED", "STUN", "ARMOR_BREAK", "SLOW"}
    if req.status_applied not in valid_statuses:
        raise _http_err(400, "ERR_INVALID_STATUS", "وضعیت نبرد نامعتبر است.", "Invalid combat status.")
    cap = int(rule["max_damage_cap"])
    clamped = min(req.reported_damage, cap)
    return {
        "status": "OK",
        "accepted": True,
        "action_type": req.action_type,
        "authoritative_damage": clamped,
        "was_clamped": clamped != req.reported_damage,
        "status_applied": req.status_applied,
    }


@app.post("/api/v1/m17/combat/claim-encounter")
def post_m17_claim_encounter(
    req: M17EncounterClaimRequest, auth: Dict[str, Any] = Depends(_require_auth)
) -> Dict[str, Any]:
    _require_owned_char(req.char_id, auth["account_id"])
    return db.claim_m17_encounter_reward(
        char_id=req.char_id,
        encounter_id=req.encounter_id,
        idempotency_key=req.idempotency_key,
        xp_reward=req.xp_reward,
        siglos_reward=req.siglos_reward,
    )


# ---------- M18 Authoritative Exploration, Puzzle & Regional Activity Sync ----------

class M18ExplorationClaimRequest(BaseModel):
    char_id: str
    activity_id: str = Field(..., min_length=3, max_length=64)
    region_key: str = Field(..., min_length=2, max_length=32)
    kind: str = Field(..., pattern="^(discovery|puzzle|activity)$")
    idempotency_key: str = Field(..., min_length=4, max_length=120)
    xp_reward: int = Field(..., ge=0, le=500)
    siglos_reward: int = Field(..., ge=0, le=500)


@app.post("/api/v1/m18/exploration/claim")
def post_m18_claim_exploration(
    req: M18ExplorationClaimRequest, auth: Dict[str, Any] = Depends(_require_auth)
) -> Dict[str, Any]:
    _require_owned_char(req.char_id, auth["account_id"])
    return db.claim_m18_exploration_reward(
        char_id=req.char_id,
        activity_id=req.activity_id,
        region_key=req.region_key,
        kind=req.kind,
        idempotency_key=req.idempotency_key,
        xp_reward=req.xp_reward,
        siglos_reward=req.siglos_reward,
    )


# ---------- M19 Economy Market & Supply Contract Endpoints ----------

class M19ContractFulfillRequest(BaseModel):
    char_id: str
    contract_id: str = Field(..., min_length=3, max_length=64)
    region_key: str = Field(..., min_length=3, max_length=32)
    method: str = Field(..., pattern="^(DELIVERED|NEGOTIATED)$")
    idempotency_key: str = Field(..., min_length=4, max_length=80)
    req_item: str = ""
    req_qty: int = Field(0, ge=0, le=50)
    siglos_cost: int = Field(0, ge=0, le=500)
    siglos_reward: int = Field(50, ge=0, le=500)
    xp_reward: int = Field(100, ge=0, le=1000)


@app.get("/api/v1/m19/market/{zone_id}")
def get_m19_market(zone_id: str) -> Dict[str, Any]:
    zone = BOOK1_ZONES.get(zone_id)
    if not zone:
        raise _http_err(404, "ERR_UNKNOWN_ZONE", "منطقه مورد نظر یافت نشد.", "Unknown zone_id.")
    zmod = float(zone["price_mod"])
    prices: Dict[str, Dict[str, int]] = {}
    for iid, info in SERVER_ITEM_CATALOG.items():
        buy_p = max(2, int(round(info["buy"] * zmod)))
        raw_sell = max(1, int(round(info["sell"] * zmod)))
        sell_p = min(raw_sell, max(1, int(buy_p * 0.78)))
        prices[iid] = {"buy": buy_p, "sell": sell_p}
    return {
        "zone_id": zone_id,
        "zone_name_fa": zone["name_fa"],
        "price_mod": zmod,
        "anti_arbitrage_enforced": True,
        "prices": prices,
    }


@app.post("/api/v1/m19/contract/fulfill")
def post_m19_fulfill_contract(
    req: M19ContractFulfillRequest, auth: Dict[str, Any] = Depends(_require_auth)
) -> Dict[str, Any]:
    _require_owned_char(req.char_id, auth["account_id"])
    ok, code, result = db.fulfill_m19_contract(
        char_id=req.char_id,
        contract_id=req.contract_id,
        region_key=req.region_key,
        method=req.method,
        idempotency_key=req.idempotency_key,
        req_item=req.req_item,
        req_qty=req.req_qty,
        siglos_cost=req.siglos_cost,
        siglos_reward=req.siglos_reward,
        xp_reward=req.xp_reward,
    )
    if not ok:
        status = 409 if code == "ERR_CONTRACT_ALREADY_FULFILLED" else 400
        raise _http_err(status, code, "تکمیل قرارداد تأمین ممکن نشد.", code)
    return {"status": code, **result}
