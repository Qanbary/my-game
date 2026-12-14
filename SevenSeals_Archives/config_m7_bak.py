"""
Seven Seals Online MMORPG Server — Configuration & Authoritative Rules
Runtime: Python 3.10+ / FastAPI / Uvicorn / WebSockets / SQLite WAL (PostgreSQL-ready)
"""
from __future__ import annotations

import os
import secrets
from dataclasses import dataclass, field
from typing import Dict, List, Tuple


def _load_secret_key() -> Tuple[str, bool]:
    env_key = os.environ.get("SSNE_SECRET_KEY", "").strip()
    if env_key and len(env_key) >= 16:
        return env_key, False
    # Ephemeral per-process fallback for local dev/testing; never hardcoded.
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
    rate_limit_auth_per_min: int = int(os.environ.get("SSNE_RATE_LIMIT_AUTH", "20"))
    rate_limit_api_per_min: int = int(os.environ.get("SSNE_RATE_LIMIT_API", "120"))
    rate_limit_ws_per_sec: int = int(os.environ.get("SSNE_RATE_LIMIT_WS", "25"))
    max_characters_per_account: int = 4
    server_version: str = "0.7.0-m7-foundation"


CONFIG = ServerConfig()

# Canonical Book I Zones (matching Godot Client M1-M6 region keys)
BOOK1_ZONES: Dict[str, Dict] = {
    "persis": {
        "name_fa": "پارس — روستای کهن",
        "name_en": "Persis — Old Settlement",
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

# Authoritative server-side item catalog (subset of M6 canonical IDs — server is sole source of prices)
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
}
