"""
Seven Seals Online MMORPG Server — Configuration & Authoritative Rules (M8)
Runtime: Python 3.10+ / FastAPI / Uvicorn / WebSockets / SQLite WAL (PostgreSQL-ready)
"""
from __future__ import annotations

import os
import secrets
from dataclasses import dataclass
from typing import Dict, Tuple


def _load_secret_key() -> Tuple[str, bool]:
    env_key = os.environ.get("SSNE_SECRET_KEY", "").strip()
    if env_key and len(env_key) >= 16:
        return env_key, False
    return secrets.token_hex(32), True


_SECRET_KEY, _IS_EPHEMERAL_SECRET = _load_secret_key()


@dataclass(frozen=True)
class ServerConfig:
    host: str = os.environ.get("SSNE_HOST", "0.0.0.0")
    port: int = int(os.environ.get("SSNE_PORT", "8765"))
    db_path: str = os.environ.get("SSNE_DB_PATH", "data/seven_seals_online.db")
    secret_key: str = _SECRET_KEY
    is_ephemeral_secret: bool = _IS_EPHEMERAL_SECRET
    token_ttl_seconds: int = int(os.environ.get("SSNE_TOKEN_TTL_SECONDS", str(60 * 60 * 24 * 7)))
    max_move_speed_px_s: float = float(os.environ.get("SSNE_MAX_MOVE_SPEED", "340.0"))
    move_jitter_allowance_px: float = 95.0
    attack_cooldown_s: float = 0.45
    attack_range_px: float = 210.0
    pvp_attack_cooldown_s: float = 0.65
    pvp_attack_range_px: float = 190.0
    pvp_reward_cooldown_s: float = 120.0
    chat_max_len: int = 220
    chat_rate_limit_per_10s: int = 6
    max_inventory_slots: int = 40
    trade_timeout_seconds: float = 180.0
    rate_limit_auth_per_min: int = int(os.environ.get("SSNE_RATE_LIMIT_AUTH", "20"))
    rate_limit_api_per_min: int = int(os.environ.get("SSNE_RATE_LIMIT_API", "160"))
    rate_limit_ws_per_sec: int = int(os.environ.get("SSNE_RATE_LIMIT_WS", "30"))
    max_characters_per_account: int = 4
    server_version: str = "0.8.0-m8-persistent-world"


CONFIG = ServerConfig()

# Canonical Book I Zones (matching Godot Client M1-M7 region keys)
# pvp_mode: "safe" prohibits all hostile PvP; "frontier_consent" allows PvP ONLY when both players opted in.
BOOK1_ZONES: Dict[str, Dict] = {
    "persis": {
        "name_fa": "پارس — روستای کهن",
        "name_en": "Persis — Old Settlement",
        "pvp_mode": "safe",
        "base_security": 80,
        "primary_faction": "FACTION-LOCAL",
        "bounds": (60.0, 2140.0, 60.0, 1340.0),
        "spawn": (960.0, 860.0),
        "price_mod": 1.0,
        "world_event": "صلح شکننده پارس",
        "enemies": [
            {"id": "ENM-PERSIS-01", "template": "BANDIT_SCOUT", "name_fa": "راهزن دیده‌بان", "x": 1460.0, "y": 920.0, "max_hp": 60, "xp": 25, "siglos": 8},
            {"id": "ENM-PERSIS-02", "template": "WILD_HYENA", "name_fa": "کفتار بیابانی", "x": 520.0, "y": 980.0, "max_hp": 45, "xp": 18, "siglos": 5},
        ],
    },
    "royal_road": {
        "name_fa": "راه شاهی — ایستگاه کاروان",
        "name_en": "Royal Road — Caravan Post",
        "pvp_mode": "safe",
        "base_security": 65,
        "primary_faction": "FACTION-TRADE",
        "bounds": (60.0, 2140.0, 60.0, 1340.0),
        "spawn": (960.0, 840.0),
        "price_mod": 1.05,
        "world_event": "تردد کاروان‌های بازرگانی",
        "enemies": [
            {"id": "ENM-ROAD-01", "template": "ROAD_RAIDER", "name_fa": "غارتگر راه شاهی", "x": 1340.0, "y": 640.0, "max_hp": 75, "xp": 32, "siglos": 11},
            {"id": "ENM-ROAD-02", "template": "ROAD_RAIDER", "name_fa": "کماندار راهزن", "x": 620.0, "y": 680.0, "max_hp": 65, "xp": 28, "siglos": 9},
        ],
    },
    "nameless_ruin": {
        "name_fa": "ویرانه بی‌نام",
        "name_en": "The Nameless Ruin",
        "pvp_mode": "frontier_consent",
        "base_security": 35,
        "primary_faction": "FACTION-ARCHIVE",
        "bounds": (60.0, 2140.0, 60.0, 1340.0),
        "spawn": (960.0, 960.0),
        "price_mod": 1.15,
        "world_event": "پژواک مُهر نخست",
        "enemies": [
            {"id": "ENM-RUIN-01", "template": "RUIN_LEAPER", "name_fa": "جهنده ویرانه", "x": 1240.0, "y": 540.0, "max_hp": 90, "xp": 42, "siglos": 14},
            {"id": "ENM-RUIN-02", "template": "ASH_STALKER", "name_fa": "سایه‌رو خاکستر", "x": 680.0, "y": 520.0, "max_hp": 95, "xp": 45, "siglos": 16},
        ],
    },
    "royal_court": {
        "name_fa": "دربار شاهی و آرشیو",
        "name_en": "Royal Court & Archive",
        "pvp_mode": "safe",
        "base_security": 90,
        "primary_faction": "FACTION-ROYAL",
        "bounds": (60.0, 2140.0, 60.0, 1340.0),
        "spawn": (960.0, 880.0),
        "price_mod": 0.95,
        "world_event": "پچ‌پچ‌های دیوان‌سالاران",
        "enemies": [
            {"id": "ENM-COURT-01", "template": "SHADOW_SPY", "name_fa": "جاسوس سه‌سایه", "x": 1380.0, "y": 720.0, "max_hp": 85, "xp": 38, "siglos": 15},
        ],
    },
    "red_pass": {
        "name_fa": "گذرگاه سرخ",
        "name_en": "Red Pass",
        "pvp_mode": "frontier_consent",
        "base_security": 30,
        "primary_faction": "FACTION-GUARD",
        "bounds": (60.0, 2140.0, 60.0, 1340.0),
        "spawn": (960.0, 900.0),
        "price_mod": 1.12,
        "world_event": "آتش‌به‌اختیار در تنگه",
        "enemies": [
            {"id": "ENM-PASS-01", "template": "PASS_MERCENARY", "name_fa": "مزدور گذرگاه سرخ", "x": 1180.0, "y": 580.0, "max_hp": 110, "xp": 52, "siglos": 18},
            {"id": "ENM-PASS-02", "template": "PASS_SPEARMAN", "name_fa": "نیزه‌دار کمین‌گاه", "x": 740.0, "y": 600.0, "max_hp": 105, "xp": 48, "siglos": 17},
        ],
    },
    "west_watchpost": {
        "name_fa": "پاسگاه غربی",
        "name_en": "Western Watchpost",
        "pvp_mode": "frontier_consent",
        "base_security": 40,
        "primary_faction": "FACTION-GUARD",
        "bounds": (60.0, 2140.0, 60.0, 1340.0),
        "spawn": (960.0, 860.0),
        "price_mod": 1.18,
        "world_event": "گزارش‌های سپاه غرب",
        "enemies": [
            {"id": "ENM-WEST-01", "template": "WEST_SCOUT", "name_fa": "پیشاهنگ غربی", "x": 1320.0, "y": 540.0, "max_hp": 120, "xp": 58, "siglos": 20},
        ],
    },
    "crown_in_dust": {
        "name_fa": "تاج در خاک — تخت‌جمشید ۳۳۰ ق.م",
        "name_en": "A Crown in the Dust — Persepolis 330 BCE",
        "pvp_mode": "frontier_consent",
        "base_security": 20,
        "primary_faction": "FACTION-ARCHIVE",
        "bounds": (60.0, 2140.0, 60.0, 1340.0),
        "spawn": (960.0, 920.0),
        "price_mod": 1.30,
        "world_event": "تخلیه آرشیو و نجات غیرنظامیان (۳۳۰ ق.م)",
        "enemies": [
            {"id": "ENM-FINALE-01", "template": "VANGUARD_SOLDIER", "name_fa": "سرباز پیشتاز", "x": 1220.0, "y": 560.0, "max_hp": 140, "xp": 70, "siglos": 24},
            {"id": "ENM-FINALE-02", "template": "LOOTER_CAPTAIN", "name_fa": "سردسته غارتگران", "x": 720.0, "y": 580.0, "max_hp": 130, "xp": 65, "siglos": 22},
        ],
    },
}

# Canonical Book I Shared Online Events (M8)
# Anchored to Book I factions & regions; preserves fixed 330 BCE historical outcome & protected mysteries.
SHARED_WORLD_EVENTS: Dict[str, Dict] = {
    "EVT-M8-CARAVAN-DEFENSE": {
        "event_id": "EVT-M8-CARAVAN-DEFENSE",
        "zone_id": "royal_road",
        "title_fa": "دفاع از کاروان راه شاهی",
        "title_en": "Royal Road Caravan Defense",
        "faction_id": "FACTION-TRADE",
        "target_progress": 100,
        "reward_xp": 65,
        "reward_siglos": 28,
        "reward_item_id": "MAT-BRONZE-INGOT",
        "reward_item_qty": 2,
        "security_delta": 12,
        "influence_delta": 10,
        "outcome_fa": "کاروان بازرگانان سالم به ایستگاه رسید و امنیت راه شاهی تقویت شد.",
    },
    "EVT-M8-REDPASS-BEACON": {
        "event_id": "EVT-M8-REDPASS-BEACON",
        "zone_id": "red_pass",
        "title_fa": "افروختن مشعل‌های گذرگاه سرخ",
        "title_en": "Red Pass Watchfire Relief",
        "faction_id": "FACTION-GUARD",
        "target_progress": 120,
        "reward_xp": 80,
        "reward_siglos": 34,
        "reward_item_id": "MAT-IRON-ORE",
        "reward_item_qty": 2,
        "security_delta": 15,
        "influence_delta": 12,
        "outcome_fa": "دیده‌بان‌های گذرگاه سرخ تقویت شدند و تسلط دژبانان تثبیت شد.",
    },
    "EVT-M9-ROAD-CAPTAIN-RAID": {
        "zone_id": "royal_road",
        "title_fa": "نبرد با سرکرده راهزنان راه شاهی (M9)",
        "faction_id": "FACTION-TRADE",
        "target_progress": 120,
        "security_delta": 14,
        "faction_delta": 10,
        "reward_xp": 85,
        "reward_siglos": 42,
        "reward_item": "MAT-BRONZE-INGOT",
    },
    "EVT-M9-RUIN-SENTINEL-SEAL": {
        "zone_id": "nameless_ruin",
        "title_fa": "آزمون نگهبان سنگی ویرانه بی‌نام (M9)",
        "faction_id": "FACTION-ARCHIVE",
        "target_progress": 140,
        "security_delta": 10,
        "faction_delta": 12,
        "reward_xp": 110,
        "reward_siglos": 52,
        "reward_item": "MAT-ASH-RESIN",
    },
    "EVT-M8-ARCHIVE-EVAC": {
        "event_id": "EVT-M8-ARCHIVE-EVAC",
        "zone_id": "crown_in_dust",
        "title_fa": "تخلیه مشترک لوح‌های آرشیو (۳۳۰ ق.م)",
        "title_en": "Shared Archive Tablet Evacuation (330 BCE)",
        "faction_id": "FACTION-ARCHIVE",
        "target_progress": 140,
        "reward_xp": 100,
        "reward_siglos": 42,
        "reward_item_id": "MAT-CLAY-TABLET",
        "reward_item_qty": 2,
        "security_delta": 10,
        "influence_delta": 18,
        "outcome_fa": "بخشی از لوح‌های گِلی و حافظه محلی پیش از فروریزی نجات یافت (واقعه تاریخی ۳۳۰ ق.م پابرجاست).",
    },
}

# Authoritative server-side item catalog
SERVER_ITEM_CATALOG: Dict[str, Dict] = {
    "ITM-B1-HERB-SALVE": {"name_fa": "مرهم گیاهی", "buy": 12, "sell": 5, "max_stack": 20},
    "ITM-B1-WATER-SKIN": {"name_fa": "مشک آب خنک", "buy": 8, "sell": 3, "max_stack": 20},
    "ITM-B1-IRON-AKINAKES": {"name_fa": "آکیناکس آهنی", "buy": 45, "sell": 18, "max_stack": 1},
    "ITM-B1-BRONZE-SHIELD": {"name_fa": "سپر برنزی", "buy": 38, "sell": 15, "max_stack": 1},
    "ITM-B1-TRAVELER-CLOAK": {"name_fa": "شنل مسافر پارس", "buy": 30, "sell": 12, "max_stack": 1},
    "ITM-B1-REPAIR-KIT": {"name_fa": "بسته تعمیر ابزار", "buy": 18, "sell": 7, "max_stack": 10},
    "MAT-CLAY-TABLET": {"name_fa": "لوح گِلی", "buy": 10, "sell": 4, "max_stack": 50},
    "MAT-LINEN-CLOTH": {"name_fa": "پارچه کتان", "buy": 9, "sell": 4, "max_stack": 50},
    "MAT-IRON-ORE": {"name_fa": "سنگ‌آهن", "buy": 14, "sell": 6, "max_stack": 50},
    "MAT-BRONZE-INGOT": {"name_fa": "شمش برنز", "buy": 16, "sell": 7, "max_stack": 50},
    "MAT-MOUNTAIN-HERB": {"name_fa": "گیاه کوهی", "buy": 8, "sell": 3, "max_stack": 50},
    "MAT-ASH-RESIN": {"name_fa": "صمغ خاکستر", "buy": 20, "sell": 8, "max_stack": 50},
    "CON-HERB-POULTICE": {"name_fa": "ضماد گیاهی صحرایی", "buy": 18, "sell": 10},
    "MAT-REFINED-BRONZE": {"name_fa": "برنز تصفیه‌شده", "buy": 24, "sell": 14},
    "MAT-RAW-CLAY": {"name_fa": "خاک رس خام پارس", "buy": 6, "sell": 3},
    "MAT-RAW-HIDE": {"name_fa": "پوست خام دامی", "buy": 7, "sell": 4},
    "MAT-PREPARED-TIMBER": {"name_fa": "چوب تراش‌خورده زاگرس", "buy": 11, "sell": 6},
    "TRD-PERSIS-CERAMIC": {"name_fa": "ظرف سفالی لعاب‌دار پارس", "buy": 28, "sell": 19},
    "TRD-CARAVAN-PROVISIONS": {"name_fa": "بسته توشه و جیره کاروانی", "buy": 30, "sell": 21},
    "TRD-ZAGROS-COPPER-WARE": {"name_fa": "ظرف و یراق برنزی زاگرس", "buy": 42, "sell": 29},
    "TRD-ROYAL-SILK-SCROLL": {"name_fa": "طومار ممهور دیوانی", "buy": 38, "sell": 26},

}
